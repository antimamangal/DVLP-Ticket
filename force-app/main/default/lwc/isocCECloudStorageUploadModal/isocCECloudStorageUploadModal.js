import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import initUpload from '@salesforce/apex/ISOC_CECloudStorageController.initUpload';
import uploadChunk from '@salesforce/apex/ISOC_CECloudStorageController.uploadChunk';
import checkBatchUpload from '@salesforce/apex/ISOC_CECloudStorageController.checkBatchUpload';
export default class IsocCECloudStorageUploadModal extends LightningElement {
    // Public properties
    @api recordId;
    @api objectApiName;
    @api mappingConfig = {};

    // Tracked properties
    @track selectedFiles = [];
    @track validationErrors = [];
    @track isUploading = false;
    @track dragCounter = 0;

    // Private properties
    fileIdCounter = 0;
    uploadQueue = [];
    activeUploads = new Map();

    // Computed properties
    get hasSelectedFiles() {
        return this.selectedFiles && this.selectedFiles.length > 0;
    }

    get hasValidationErrors() {
        return this.validationErrors && this.validationErrors.length > 0;
    }

    get showConstraints() {
        return this.maxFileSize || this.allowedMimeTypes;
    }

    get maxFileSize() {
        return this.mappingConfig?.Max_File_Size_MB__c;
    }

    get maxFileSizeDisplay() {
        return this.maxFileSize ? `${this.maxFileSize} MB` : '';
    }

    get allowedMimeTypes() {
        return this.mappingConfig?.Allowed_Mime_Types__c;
    }

    get allowedFileTypesDisplay() {
        if (!this.allowedMimeTypes) return '';

        // Convert MIME types to file extensions for display
        const mimeToExt = {
            'application/pdf': '.pdf',
            'image/png': '.png',
            'image/jpeg': '.jpg',
            'image/gif': '.gif',
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document': '.docx',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': '.xlsx',
            'text/plain': '.txt'
        };

        const extensions = this.allowedMimeTypes.split(',')
            .map(mime => mimeToExt[mime.trim()] || mime.trim())
            .join(', ');

        return extensions;
    }

    get acceptedFileTypes() {
        return this.allowedMimeTypes || '*';
    }

    get allUploadsComplete() {
        return this.hasSelectedFiles && this.selectedFiles.every(f => f.isComplete || f.hasError);
    }

    get showUploadSummary() {
        return this.hasSelectedFiles && (this.isUploading || this.allUploadsComplete);
    }

    get uploadSummaryText() {
        if (!this.hasSelectedFiles) return '';

        const total = this.selectedFiles.length;
        const completed = this.selectedFiles.filter(f => f.isComplete).length;
        const failed = this.selectedFiles.filter(f => f.hasError).length;

        if (this.allUploadsComplete) {
            if (failed > 0) {
                return `${completed} of ${total} files uploaded`;
            }
            return `${total} of ${total} files uploaded`;
        }

        return `Uploading ${completed}/${total} files...`;
    }

    handleChooseFiles() {
        const fileInput = this.refs.fileInput;
        if (fileInput) {
            fileInput.click();
        }
    }

    handleFileSelect(event) {
        const files = Array.from(event.target.files);
        this.processFiles(files);
        event.target.value = '';
    }

    handleDragOver(event) {
        event.preventDefault();
        event.dataTransfer.dropEffect = 'copy';

        if (this.dragCounter === 0) {
            event.currentTarget.classList.add('drag-over');
        }
        this.dragCounter++;
    }

    handleDragLeave(event) {
        event.preventDefault();
        this.dragCounter--;

        if (this.dragCounter === 0) {
            event.currentTarget.classList.remove('drag-over');
        }
    }

    handleDrop(event) {
        debugger;
        event.preventDefault();
        this.dragCounter = 0;
        event.currentTarget.classList.remove('drag-over');

        const files = Array.from(event.dataTransfer.files);
        this.processFiles(files);
    }

    handleRemoveFile(event) {
        const fileId = event.target.dataset.fileId;
        this.selectedFiles = this.selectedFiles.filter(file => file.id !== fileId);
        this.clearValidationErrors();
    }

    // async handleStartUpload() {
    //     debugger;
    //     if (this.uploadButtonDisabled) return;

    //     this.isUploading = true;
    //     this.clearValidationErrors();

    //     try {
    //         // Process uploads sequentially to avoid overwhelming the server
    //         for (const file of this.selectedFiles) {
    //             if (!file.isComplete && !file.hasError) {
    //                 await this.uploadFile(file);
    //             }
    //         }

    //         // Check if all uploads completed successfully
    //         const allComplete = this.selectedFiles.every(f => f.isComplete);
    //         if (allComplete) {
    //             this.showToast('Success', 'All files uploaded successfully', 'success');
    //             this.dispatchUploadComplete();
    //         }
    //     } catch (error) {
    //         this.showToast('Error', 'Upload failed: ' + error.message, 'error');
    //     } finally {
    //         this.isUploading = false;
    //     }
    // }

    async handleStartUpload(filesToUpload = null) {
        debugger;
        // Use filesToUpload if passed (from processFiles), otherwise get all pending files
        const pendingFiles = filesToUpload || this.selectedFiles.filter(f => !f.isComplete && !f.hasError && !f.isUploading);

        if (pendingFiles.length === 0) {
            return;
        }

        this.isUploading = true;
        this.clearValidationErrors();

        // --- NEW: BATCH SIZE PRE-CHECK ---
        // Calculate the total size of *only the files in this batch*
        const totalBatchSize = pendingFiles.reduce((acc, file) => acc + file.size, 0);

        try {
            // Call Apex to check if this batch is allowed
            const batchError = await checkBatchUpload({
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                totalBatchSize: totalBatchSize
            });

            if (batchError) {
                // Batch check failed. Fail ALL files in this batch.
                this.showToast('Error', batchError, 'error');
                const updatedFiles = [...this.selectedFiles];
                
                pendingFiles.forEach(fileToFail => {
                    const fileIndex = updatedFiles.findIndex(f => f.id === fileToFail.id);
                    if (fileIndex > -1) {
                        updatedFiles[fileIndex] = {
                            ...updatedFiles[fileIndex],
                            hasError: true,
                            errorMessage: 'Batch failed 15 MB folder limit.',
                            isUploading: false
                        };
                    }
                });
                this.selectedFiles = updatedFiles;
                return; // Stop the upload process
            }
            // --- END OF BATCH CHECK ---

            // Batch check passed, proceed with sequential upload for this batch
            for (const file of pendingFiles) {
                // Find the file in the *current* state to ensure we don't re-upload
                const currentFileState = this.selectedFiles.find(f => f.id === file.id);
                if (currentFileState && !currentFileState.isComplete && !currentFileState.hasError && !currentFileState.isUploading) {
                    await this.uploadFile(currentFileState);
                }
            }

            // --- MODIFIED: Show summary toast after all uploads are attempted ---
            if (this.allUploadsComplete) {
                const failed = this.selectedFiles.filter(f => f.hasError).length;
                if (failed === 0) {
                    this.showToast('Success', 'All files uploaded successfully', 'success');
                } else {
                    const total = this.selectedFiles.length;
                    const completed = this.selectedFiles.filter(f => f.isComplete).length;
                    this.showToast('Warning', `${completed} of ${total} files uploaded. See details below.`, 'warning');
                }
                // We DO NOT dispatch complete here. The user clicks "Done"
                // which calls handleDone() -> dispatchUploadComplete()
            }

        } catch (error) {
            this.showToast('Error', 'Upload failed: ' + error.message, 'error');
            // Mark all pending files as failed on a catastrophic error
            const updatedFiles = [...this.selectedFiles];
            pendingFiles.forEach(fileToFail => {
                const fileIndex = updatedFiles.findIndex(f => f.id === fileToFail.id);
                if (fileIndex > -1 && !updatedFiles[fileIndex].isComplete) {
                    updatedFiles[fileIndex] = {
                        ...updatedFiles[fileIndex],
                        hasError: true,
                        errorMessage: error.message,
                        isUploading: false
                    };
                }
            });
            this.selectedFiles = updatedFiles;
        } finally {
            this.isUploading = false;
            // --- MODIFIED: Dispatch complete event if batch check failed ---
            // This ensures the parent component (related list) can refresh
            if (this.allUploadsComplete) {
                this.dispatchUploadComplete();
            }
        }
    }

    handleCancel() {
        // Cancel any active uploads
        this.activeUploads.clear();
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleDone() {
        // Dispatch upload complete event with successful files
        const successfulFiles = this.selectedFiles.filter(f => f.isComplete);
        this.dispatchUploadComplete(successfulFiles);
        this.dispatchEvent(new CustomEvent('cancel')); // Close modal
    }

    // Helper methods
    // processFiles(files) {
    //     const newFiles = [];

    //     for (const file of files) {
    //         const extension = file.name.split('.').pop()?.toLowerCase() || '';
    //         console.log('file.webUrl' + file.name);
    //         const processedFile = {
    //             id: `file-${++this.fileIdCounter}`,
    //             name: file.name,
    //             nameToDisplay: file.name,
    //             size: file.size,
    //             sizeDisplay: this.formatFileSize(file.size),
    //             type: file.type,
    //             file: file,
    //             iconName: this.getFileIcon(file.name),
    //             extensionDisplay: extension.toUpperCase(),
    //             progress: 0,
    //             isUploading: false,
    //             isComplete: false,
    //             hasError: false,
    //             errorMessage: ''
    //         };

    //         // Validate file
    //         const validation = this.validateFile(processedFile);
    //         if (validation.isValid) {
    //             newFiles.push(processedFile);
    //         } else {
    //             this.addValidationError(validation.error);
    //         }
    //     }

    //     this.selectedFiles = [...this.selectedFiles, ...newFiles];
    //     console.log(JSON.stringify(this.selectedFiles));
    //     // Auto-start upload
    //     if (newFiles.length > 0) {
    //         this.handleStartUpload();
    //     }
    // }

    processFiles(files) {
        const newFiles = [];

        for (const file of files) {
            const extension = file.name.split('.').pop()?.toLowerCase() || '';
            console.log('file.webUrl' + file.name);
            const processedFile = {
                id: `file-${++this.fileIdCounter}`,
                name: file.name,
                nameToDisplay: file.name,
                size: file.size,
                sizeDisplay: this.formatFileSize(file.size),
                type: file.type,
                file: file,
                iconName: this.getFileIcon(file.name),
                extensionDisplay: extension.toUpperCase(),
                progress: 0,
                isUploading: false,
                isComplete: false,
                hasError: false,
                errorMessage: ''
            };

            // Validate file
            const validation = this.validateFile(processedFile);
            if (validation.isValid) {
                newFiles.push(processedFile);
            } else {
                this.addValidationError(validation.error);
            }
        }

        this.selectedFiles = [...this.selectedFiles, ...newFiles];
        console.log(JSON.stringify(this.selectedFiles));
        
        // Auto-start upload *only for the new files*
        if (newFiles.length > 0) {
            this.handleStartUpload(newFiles);
        }
    }

    validateFile(file) {
        // Check file size
        if (this.maxFileSize) {
            const maxSizeBytes = this.maxFileSize * 1024 * 1024;
            if (file.size > maxSizeBytes) {
                return {
                    isValid: false,
                    error: `File "${file.name}" exceeds maximum size of ${this.maxFileSizeDisplay}`
                };
            }
        }

        // Check MIME type
        if (this.allowedMimeTypes) {
            const allowedTypes = this.allowedMimeTypes.split(',').map(t => t.trim());
            if (!allowedTypes.includes(file.type)) {
                return {
                    isValid: false,
                    error: `File "${file.name}" type not allowed. Allowed types: ${this.allowedFileTypesDisplay}`
                };
            }
        }

        return { isValid: true };
    }


    async uploadFile(file) {
        debugger;
        file.isUploading = true;
        file.progress = 0;

        // We must find the index of the file at the start to update it later.
        const fileIndex = this.selectedFiles.findIndex(f => f.id === file.id);
        if (fileIndex === -1) {
            console.error('Could not find the file to update its state.');
            return;
        }

        try {
            console.log('objectapiname'+this.objectApiName);
            console.log('recordId'+this.recordId);
            const initResponse = await initUpload({
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                fileName: file.name,
                fileSize: file.size,
                mimeType: file.type
            });

            if (!initResponse.success) {
                throw new Error(initResponse.errorMessage);
            }

            let completedFile;
            if (initResponse.useChunkedUpload) {
                completedFile = await this.uploadFileChunked(file, initResponse);
            } else {
                completedFile = await this.uploadFileSimple(file);
            }

            if (completedFile) {
                // CORRECTED: Create a new state object that merges the old state with the new.
                // This guarantees the 'name' and other properties are preserved.
                const updatedFileState = {
                    ...this.selectedFiles[fileIndex], // Start with the original file object
                    // Use the final name from the server
                    id: completedFile.id, 
                    name: completedFile.name,
                    webUrl: completedFile.webUrl,     // And the final URL
                    isComplete: true,
                    progress: 100,
                    isUploading: false,
                    hasError: false,
                    errorMessage: ''
                };

                const updatedFiles = [...this.selectedFiles];
                updatedFiles[fileIndex] = updatedFileState;
                this.selectedFiles = updatedFiles;

            } else {
                throw new Error('Upload finished, but no file metadata was returned.');
            }

        } catch (error) {
            // CORRECTED: When an error occurs, update the file state correctly.
            const updatedFiles = [...this.selectedFiles];
            const currentFileState = updatedFiles[fileIndex];

            // Create a new object for the error state, preserving the name.
            updatedFiles[fileIndex] = {
                ...currentFileState,
                hasError: true,
                errorMessage: error.message,
                isUploading: false,
                isComplete: false // Ensure it's not marked as complete on error
            };
            this.selectedFiles = updatedFiles;

            console.error(`Upload error for ${file.name}:`, error);
        }
    }

    // oneDriveUploadModal.js

    async uploadFileChunked(file, initResponse) {
        const chunkSize = 320 * 1024 * 10; // 3.2MB chunk size (multiple of 320 KiB)
        const totalSize = file.size;
        let start = 0;

        while (start < totalSize) {
            const end = Math.min(start + chunkSize, totalSize);
            const chunk = file.file.slice(start, end);

            try {
                const response = await fetch(initResponse.uploadUrl, {
                    method: 'PUT',
                    headers: {
                        'Content-Range': `bytes ${start}-${end - 1}/${totalSize}`,
                        'Content-Length': chunk.size
                    },
                    body: chunk
                });

                if (!response.ok) {
                    const errorResponse = await response.json().catch(() => ({}));
                    const errorMessage = errorResponse?.error?.message || `Chunk upload failed with status ${response.status}`;
                    throw new Error(errorMessage);
                }

                // --- CORRECTED PROGRESS UPDATE ---
                // This new block safely updates the progress bar without causing UI bugs.
                const fileIndex = this.selectedFiles.findIndex(f => f.id === file.id);
                if (fileIndex > -1) {
                    const updatedFiles = [...this.selectedFiles];
                    const updatedFileState = {
                        ...updatedFiles[fileIndex], // Copies all existing file info (like the name)
                        progress: Math.round((end / totalSize) * 100) // Only changes the progress
                    };
                    updatedFiles[fileIndex] = updatedFileState;
                    this.selectedFiles = updatedFiles; // This assignment triggers a safe UI refresh.
                }
                // --- END OF CORRECTION ---

                // **CRITICAL:** If this is the last chunk, parse and return the final file object
                if (end === totalSize) {
                    const finalFileMetadata = await response.json();
                    return finalFileMetadata;
                }

            } catch (error) {
                throw new Error(`Failed to upload chunk: ${error.message}`);
            }
            start = end; // Move to the next chunk
        }
        return null; // Should not be reached in a successful upload
    }


    // oneDriveUploadModal.js

    async uploadFileSimple(file) {
        debugger;
        console.log('uploadsimple file start');
        // Helper function to read the file as a Base64 string
        const getBase64Data = () => new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result.split(',')[1]);
            reader.onerror = () => reject(new Error('Failed to read file for simple upload'));
            reader.readAsDataURL(file.file);
        });
        console.log('uploadsimple file start2' + getBase64Data);

        try {
            const base64Data = await getBase64Data();
            console.log('calling uploadchunk');
            const response = await uploadChunk({
                uploadUrl: null,
                base64Data: base64Data,
                startByte: null,
                endByte: null,
                totalSize: file.size,
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                fileName: file.name
            });
            console.log('resonse' + JSON.stringify(response));
            if (response.success && response.completedFile) {
                // Return only the completed file object on success
                return response.completedFile;
            } else {
                throw new Error(response.errorMessage || 'Simple upload failed and returned no error message.');
            }
        } catch (error) {
            // Ensure the error is propagated
            throw new Error(`Simple upload failed: ${error.message}`);
        }
    }

    formatFileSize(bytes) {
        if (bytes === 0) return '0 B';

        const k = 1024;
        const sizes = ['B', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));

        return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + ' ' + sizes[i];
    }

    getFileIcon(fileName) {
        const extension = fileName.split('.').pop()?.toLowerCase();

        const iconMap = {
            'pdf': 'doctype:pdf',
            'doc': 'doctype:word',
            'docx': 'doctype:word',
            'xls': 'doctype:excel',
            'xlsx': 'doctype:excel',
            'ppt': 'doctype:ppt',
            'pptx': 'doctype:ppt',
            'txt': 'doctype:txt',
            'zip': 'doctype:zip',
            'png': 'doctype:image',
            'jpg': 'doctype:image',
            'jpeg': 'doctype:image',
            'gif': 'doctype:image'
        };

        return iconMap[extension] || 'doctype:unknown';
    }

    addValidationError(message) {
        this.validationErrors = [...this.validationErrors, {
            id: `error-${Date.now()}`,
            message: message
        }];
    }

    clearValidationErrors() {
        this.validationErrors = [];
    }

    dispatchUploadComplete() {
        const completedFiles = this.selectedFiles.filter(f => f.isComplete);
        console.log('📤 UPLOAD MODAL: dispatchUploadComplete called');
        console.log('📤 Completed files:', completedFiles);
        console.log('📤 Number of completed files:', completedFiles.length);
        
        // Dispatch to direct parent only (File List) - NO BUBBLING
        this.dispatchEvent(new CustomEvent('uploadcomplete', {
            detail: {
                uploadedFiles: completedFiles
            }
            // bubbles and composed removed - event only goes to direct parent
        }));
        
        console.log('📤 uploadcomplete event dispatched from modal (no bubbling)');
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }
}