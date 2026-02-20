import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getFiles from '@salesforce/apex/ISOC_CECloudStorageController.getFiles';
import getMappingConfig from '@salesforce/apex/ISOC_CECloudStorageController.getMappingConfig';
import deleteFile from '@salesforce/apex/ISOC_CECloudStorageController.deleteFile';
import getDownloadUrl from '@salesforce/apex/ISOC_CECloudStorageController.getDownloadUrl';
import LightningConfirm from 'lightning/confirm';

export default class IsocCECloudStorageRelatedList extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api configOverrideId;
    @api maxPreviewFiles = 6;

    @track ondriveFolderId;
    
    @track files = [];
    @track allFiles = [];
    @track mappingConfig = {};
    @track isLoading = false;
    @track isLoadingAll = false;
    @track errorMessage = '';
    @track selectedFile = null;

    @track showFileListModal = false;
    @track showUploadModal = false;
    @track showPreviewModal = false;

    wiredFilesResult;
    wiredConfigResult;

    @track showMetadataModal = false;
    @track filesForMetadata = [];
    @track attachmentTypeOptions = [];
    @track cacheBuster = Date.now();
    
    @wire(getFiles, {
        objectApiName: '$objectApiName',
        recordId: '$recordId',
        pageSize: '$maxPreviewFiles',
        nextToken: null,
        searchFilter: null,
        cacheBuster: '$cacheBuster'
    })
    wiredFiles(result) {
        this.wiredFilesResult = result;
        if (result.data) {
            this.files = this.processFiles(result.data.files || []);
            this.errorMessage = '';
            
            // Dispatch event to parent with loaded files
            console.log('☁️ Files loaded from wire service:', this.files.length);
            console.log('☁️ Dispatching filesloaded event to parent with', this.files.length, 'files');
            this.dispatchEvent(new CustomEvent('filesloaded', {
                detail: {
                    files: this.files,
                    count: this.files.length
                },
                bubbles: true,
                composed: true
            }));
        } else if (result.error) {
            this.errorMessage = this.getErrorMessage(result.error);
            this.files = [];
        }
        this.isLoading = false;
    }

    @wire(getMappingConfig, { objectApiName: '$objectApiName' })
    wiredConfig(result) {
        this.wiredConfigResult = result;
        if (result.data) {
            this.mappingConfig = result.data;
            this.errorMessage = '';
        } else if (result.error) {
            console.error('Error loading mapping config:', result.error);
        }
    }

    get filesCount() {
        return this.files ? this.files.length : 0;
    }

    get displayFiles() {
        if (!this.files) return [];
        return this.files.slice(0, this.maxPreviewFiles);
    }

    get hasFiles() {
        return this.files && this.files.length > 0;
    }

    get hasError() {
        return !this.isLoading && this.errorMessage;
    }

    get showNoFilesState() {
        return !this.isLoading && !this.hasError && !this.hasFiles;
    }

    get showFilesList() {
        return !this.isLoading && !this.hasError && this.hasFiles;
    }

    get hasMoreFiles() {
        return this.files && this.files.length > this.maxPreviewFiles;
    }

    get canUpload() {
        return this.mappingConfig && this.mappingConfig.Allow_Upload__c;
    }

    get canDelete() {
        return this.mappingConfig && this.mappingConfig.Allow_Upload__c; 
    }

    connectedCallback() {
        this.isLoading = true;
    }

    handleUploadClick() {
        this.showUploadModal = true;
    }

    handleViewAllClick() {
        this.showFileListModal = true;
        this.loadAllFiles();
    }

    handleFileListClose() {
        this.showFileListModal = false;
    }

    handleFileClick(event) {
        const fileId = event.target.dataset.fileId;
        const file = this.files.find(f => f.id === fileId);
        if (file) {
            this.selectedFile = file;
            this.showPreviewModal = true;
        }
    }

    handleUploadComplete(event) {
        console.log('☁️ Cloud Storage: handleUploadComplete called');
        console.log('☁️ Event detail:', event.detail);
        
        // STOP PROPAGATION to prevent duplicate events
        event.stopPropagation();
        console.log('☁️ Event propagation stopped');
        
        debugger;
        this.showUploadModal = false;
        const successfulFiles = event.detail.uploadedFiles || [];
        console.log('☁️ Successful files:', successfulFiles);
        console.log('☁️ Number of files:', successfulFiles.length);
        
        this.refreshFiles();
        
        if (successfulFiles.length > 0) {
            this.filesForMetadata = successfulFiles.map(file => ({
                id: file.id,
                name: file.name,
                webUrl: file.webUrl
            }));
            this.showMetadataModal = true;
            this.loadAllFiles();
            
            // Dispatch NEW custom event to parent component
            console.log('☁️ Dispatching NEW uploadcomplete event to parent (email screen flow)');
            this.dispatchEvent(new CustomEvent('uploadcomplete', {
                detail: {
                    uploadedFiles: successfulFiles
                },
                bubbles: true,
                composed: true
            }));
            console.log('☁️ Event dispatched successfully');
        } 
    }

    handleUploadCancel() {
        this.showUploadModal = false;
    }

    handlePreviewClose() {
        this.showPreviewModal = false;
        this.selectedFile = null;
    }

    handleFileAction(event) {
        const { action, fileId } = event.detail;
        const file = this.files.find(f => f.id === fileId);

        switch (action) {
            case 'preview':
                if (file) {
                    this.selectedFile = file;
                    this.showPreviewModal = true;
                }
                break;
            case 'download':
                this.downloadFile(fileId);
                break;
            case 'open':
                this.openInOneDrive(file?.webUrl);
                break;
            case 'delete':
            const fileToDelete = this.findFileById(fileId);
                this.deleteFile(fileId, fileToDelete?.name);
                break;
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        event.dataTransfer.dropEffect = 'copy';
    }

    handleDragLeave(event) {
        event.preventDefault();
    }

    handleDrop(event) {
        event.preventDefault();
        const files = Array.from(event.dataTransfer.files);
        if (files.length > 0) {
            this.showUploadModal = true;
        }
    }

    async downloadFile(fileId) {
        try {
            const result = await getDownloadUrl({ itemId: fileId });
            if (result.success && result.downloadUrl) {
                const link = document.createElement('a');
                link.href = result.downloadUrl;
                link.download = '';
                link.style.display = 'none';
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);

                this.showToast('Success', 'File download started', 'success');
            } else {
                this.showToast('Error', result.errorMessage || 'Failed to download file', 'error');
            }
        } catch (error) {
            this.showToast('Error', 'Failed to download file: ' + error.message, 'error');
        }
    }

    openInOneDrive(webUrl) {
        if (webUrl) {
            window.open(webUrl, '_blank');
        } else {
            this.showToast('Error', 'OneDrive URL not available', 'error');
        }
    }

    async deleteFile(fileId, fileName) {
        if (!fileId) return;

        const result = await this.showConfirmDialog(
            'Remove File',
            `Are you sure you want to Remove "${fileName}"? This action cannot be undone.`
        );

        if (result) {
            this.isLoadingAll = true; 
            this.isLoading = true; 
            try {
                const deleteResult = await deleteFile({ itemId: fileId });
                if (deleteResult.success) {
                    this.showToast('Success', `File "${fileName}" removed successfully`, 'success');
                    await this.refreshFiles();
                    await this.loadAllFiles();
                } else {
                    this.showToast('Error', deleteResult.errorMessage || 'Failed to remove file', 'error');
                }
            } catch (error) {
                this.showToast('Error', 'Failed to remove file: ' + error.message, 'error');
            } finally {
            this.isLoadingAll = false; 
        }
        }
    }

    async loadAllFiles() {
        this.isLoadingAll = true;
        this.allFiles = []; 
        try {
            const result = await getFiles({
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                pageSize: 100, 
                nextToken: null,
                searchFilter: null, 
                cacheBuster: this.cacheBuster
            });

            this.allFiles = this.processFiles(result.files || []);

        } catch (error) {
            this.showToast('Error', 'Failed to load files: ' + this.getErrorMessage(error), 'error');
        } finally {
            this.isLoadingAll = false;
        }
    }


    processFiles(files) {
        const filtered = (files || []).filter(file => !this.isInlineImageFile(file));
        const processed = filtered.map(file => {
            const metadata = `${this.formatDate(file.modifiedDate)} • ${file.sizeDisplay} • ${file.fileExtension}`;
            return {
                ...file,
                iconName: this.getFileIcon(file.fileExtension),
                modifiedDateFormatted: this.formatDate(file.modifiedDate),
                metadata: metadata
            };
        });

        return processed.sort((a, b) => new Date(b.modifiedDate) - new Date(a.modifiedDate));
    }

    isInlineImageFile(file) {
        if (!file) {
            return true;
        }
        if (file.isFolder) {
            return true;
        }
        const name = (file.name || '').trim();
        if (!name) {
            return true;
        }
        const inlineImageName = /^[A-Za-z0-9]{15,18}\.(png|jpe?g|gif)$/i;
        return inlineImageName.test(name);
    }

    getFileIcon(extension) {
        if (!extension) return 'doctype:unknown';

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
            'gif': 'doctype:image',
            'bmp': 'doctype:image',
            'svg': 'doctype:image'
        };

        return iconMap[extension.toLowerCase()] || 'doctype:unknown';
    }

    formatDate(dateString) {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            const options = { day: '2-digit', month: 'short', year: 'numeric' };
            return new Intl.DateTimeFormat('en-GB', options).format(date).replace(/ /g, '-');
        } catch (error) {
            return dateString;
        }
    }

    findFileById(fileId) {
        return this.files.find(file => file.id === fileId) ||
            this.allFiles.find(file => file.id === fileId);
    }

    refreshFiles() {
        this.cacheBuster = Date.now();
        return refreshApex(this.wiredFilesResult);
    }

    debounceSearch() {
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }

        this.searchTimeout = setTimeout(() => {
            this.loadAllFiles();
        }, 300);
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }

    async showConfirmDialog(title, message) {
        const result = await LightningConfirm.open({
            message: message,
            variant: 'headerless',
            label: title,
        });
            return result;
    }

    getErrorMessage(error) {
        if (error.body) {
            if (error.body.message) {
                return error.body.message;
            }
            if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                return error.body.pageErrors[0].message;
            }
        }
        return error.message || 'An unknown error occurred';
    }

    handleMetadataSave() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
        this.showToast('Success', 'Attachment records created successfully.', 'success');
        this.refreshFiles();
    }

    handleMetadataClose() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
    }

    async deleteFile(fileId, fileName) {
        if (!fileId) return;

        const confirm = await this.showConfirmDialog(
            'Remove File',
            `Are you sure you want to Remove "${fileName || 'this file'}"? This action cannot be undone.`
        );

        if (confirm) {
            this.isLoadingAll = true; 
            try {
                const result = await deleteFile({
                    itemId: fileId,
                    objectApiName: this.objectApiName,
                    recordId: this.recordId
                });

                if (result) {
                    console.log('☁️ File deleted successfully:', fileId, fileName);
                    this.showToast('Success', `File "${fileName}" is removed.`, 'success');
                    await this.refreshFiles();
                    await this.loadAllFiles();
                    
                    // Dispatch delete event to parent
                    console.log('☁️ Dispatching filedeleted event to parent');
                    this.dispatchEvent(new CustomEvent('filedeleted', {
                        detail: {
                            fileId: fileId,
                            fileName: fileName
                        },
                        bubbles: true,
                        composed: true
                    }));
                } else {
                    this.showToast('Error', 'Failed to delete file. The file may have already been removed.', 'error');
                }
            } catch (error) {
                this.showToast('Error', 'An error occurred while deleting the file: ' + this.getErrorMessage(error), 'error');
            } finally {
                this.isLoadingAll = false; 
            }
        }
    }

    handleDeleteFromPreview(event) {
        const { fileId, fileName } = event.detail;

        this.showPreviewModal = false;
        this.selectedFile = null;

        this.deleteFile(fileId, fileName);
    }
}