import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getFiles from '@salesforce/apex/ISOC_CloudStorageController.getFiles';
import getMappingConfig from '@salesforce/apex/ISOC_CloudStorageController.getMappingConfig';
import deleteFile from '@salesforce/apex/ISOC_CloudStorageController.deleteFile';
import getDownloadUrl from '@salesforce/apex/ISOC_CloudStorageController.getDownloadUrl';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import LightningConfirm from 'lightning/confirm';
import ATTACHMENT_OBJECT from '@salesforce/schema/ISOC_Attachments__c';
import ATTACHMENT_TYPE_FIELD from '@salesforce/schema/ISOC_Attachments__c.ISOC_Attachment_Type__c';

export default class IsocCloudStorageRelatedList extends LightningElement {
    // Public properties
    @api recordId;
    @api objectApiName;
    @api configOverrideId;
    @api maxPreviewFiles = 6;

    // Tracked properties
    @track files = [];
    @track allFiles = [];
    @track mappingConfig = {};
    @track isLoading = false;
    @track isLoadingAll = false;
    @track errorMessage = '';
    @track selectedFile = null;

    // Modal states
    @track showFileListModal = false;
    @track showUploadModal = false;
    @track showPreviewModal = false;

    // Wired data
    wiredFilesResult;
    wiredConfigResult;

    // Add these tracked properties
    @track showMetadataModal = false;
    @track filesForMetadata = [];
    @track attachmentTypeOptions = [];

    // Wire to get the object info
    @wire(getObjectInfo, { objectApiName: ATTACHMENT_OBJECT })
    attachmentObjectInfo;

    // Wire to get the picklist values
    @wire(getPicklistValues, {
        recordTypeId: '$attachmentObjectInfo.data.defaultRecordTypeId',
        fieldApiName: ATTACHMENT_TYPE_FIELD
    })
    wiredAttachmentTypes({ error, data }) {
        if (data) {
            this.attachmentTypeOptions = data.values;
        } else if (error) {
            console.error('Error loading attachment type picklist:', error);
        }
    }

    // Wire methods
    @wire(getFiles, {
        objectApiName: '$objectApiName',
        recordId: '$recordId',
        pageSize: '$maxPreviewFiles',
        nextToken: null,
        searchFilter: null,
        cacheBuster: Date.now()
    })
    wiredFiles(result) {
        this.wiredFilesResult = result;
        if (result.data) {
            this.files = this.processFiles(result.data.files || []);
            this.errorMessage = '';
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

    // Computed properties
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
        return this.mappingConfig && this.mappingConfig.ISOC_Allow_Upload__c;
    }

    get canDelete() {
        return this.mappingConfig && this.mappingConfig.ISOC_Allow_Upload__c; // Assuming same permission for delete
    }

    // Lifecycle methods
    connectedCallback() {
        this.isLoading = true;
    }

    // Event handlers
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
        debugger;
        this.showUploadModal = false;
        const successfulFiles = event.detail.uploadedFiles || [];

        if (successfulFiles.length > 0) {
            // Prepare data for the new modal and open it
            this.filesForMetadata = successfulFiles.map(file => ({
                id: file.id,
                name: file.name,
                webUrl: file.webUrl
            }));
            this.showMetadataModal = true;
        } else {
            // If no files were successful, just refresh
            this.refreshFiles();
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
            // case 'delete':
            //     this.deleteFile(fileId, file?.name);
            //     break;
            case 'delete':
            const fileToDelete = this.findFileById(fileId);
                this.deleteFile(fileId, fileToDelete?.name);
                break;
        }
    }

    // Drag and drop handlers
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
            // Trigger upload modal with files
            this.showUploadModal = true;
            // Pass files to upload modal (would need to be implemented)
        }
    }

    async downloadFile(fileId) {
        try {
            const result = await getDownloadUrl({ itemId: fileId });
            if (result.success && result.downloadUrl) {
                // Create temporary link to trigger download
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

        // Show confirmation dialog
        const result = await this.showConfirmDialog(
            'Archive File',
            `Are you sure you want to Archive "${fileName}"? This action cannot be undone.`
        );

        if (result) {
            try {
                const deleteResult = await deleteFile({ itemId: fileId });
                if (deleteResult.success) {
                    this.showToast('Success', `File "${fileName}" archived successfully`, 'success');
                    this.refreshFiles(); // Refresh the list
                } else {
                    this.showToast('Error', deleteResult.errorMessage || 'Failed to archive file', 'error');
                }
            } catch (error) {
                this.showToast('Error', 'Failed to archive file: ' + error.message, 'error');
            }
        }
    }

    async loadAllFiles() {
        this.isLoadingAll = true;
        this.allFiles = []; // Clear previous files to ensure the loading state is clean
        try {
            const result = await getFiles({
                objectApiName: this.objectApiName,
                recordId: this.recordId,
                pageSize: 100, // Load more for "View All"
                nextToken: null,
                searchFilter: null, // Assuming searchTerm is not implemented yet based on provided code
                cacheBuster: Date.now()
            });

            // The imperative call returns the data directly, similar to the wired method's .data property
            this.allFiles = this.processFiles(result.files || []);

        } catch (error) {
            this.showToast('Error', 'Failed to load files: ' + this.getErrorMessage(error), 'error');
        } finally {
            this.isLoadingAll = false;
        }
    }


    processFiles(files) {
        // First, map the files to add UI-specific properties
        const processed = files.map(file => {
            const metadata = `${this.formatDate(file.modifiedDate)} • ${file.sizeDisplay} • ${file.fileExtension}`;
            return {
                ...file,
                iconName: this.getFileIcon(file.fileExtension),
                modifiedDateFormatted: this.formatDate(file.modifiedDate),
                metadata: metadata
            };
        });

        // Next, sort the processed files by date in descending order (newest first)
        return processed.sort((a, b) => new Date(b.modifiedDate) - new Date(a.modifiedDate));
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
            // Formats date to "DD-Mon-YYYY", e.g., "11-Sep-2025"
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
        return refreshApex(this.wiredFilesResult);
    }

    debounceSearch() {
        // Clear existing timeout
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }

        // Set new timeout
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
        // Simple confirm for now - could be enhanced with a custom modal
        const result = await LightningConfirm.open({
            message: message,
            variant: 'headerless',
            label: title,
            // setting theme would have no effect
        });
            return result;
        //return confirm(`${title}\n\n${message}`);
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

    // Add these two new methods
    handleMetadataSave() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
        console.log('showToast calling');
        this.showToast('Success', 'Attachment records created successfully.', 'success');
        // Refresh the main related list to show new data
        this.refreshFiles();
    }

    handleMetadataClose() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
    }

    // Add this entire method to oneDriveRelatedList.js
    async deleteFile(fileId, fileName) {
        if (!fileId) return;

        // Use the existing confirmation dialog helper [cite: 1639]
        const confirm = await this.showConfirmDialog(
            'Archive File',
            `Are you sure you want to Archive "${fileName || 'this file'}"? This action cannot be undone.`
        );

        if (confirm) {
            this.isLoadingAll = true; // Show spinner in the modal
            try {
                // Call the existing Apex method [cite: 1310]
                const result = await deleteFile({
                    itemId: fileId,
                    objectApiName: this.objectApiName,
                    recordId: this.recordId
                });

                if (result) {
                    this.showToast('Success', `File "${fileName}" is archived.`, 'success');
                    // Refresh both the main and modal file lists
                    this.refreshFiles(); // Refreshes the main related list view
                    this.loadAllFiles(); // Refreshes the list inside the modal
                } else {
                    // This 'else' block handles cases where Apex returns false without an exception
                    this.showToast('Error', 'Failed to delete file. The file may have already been removed.', 'error');
                }
            } catch (error) {
                this.showToast('Error', 'An error occurred while deleting the file: ' + this.getErrorMessage(error), 'error');
            } finally {
                this.isLoadingAll = false; // Hide spinner
            }
        }
    }

    handleDeleteFromPreview(event) {
        const { fileId, fileName } = event.detail;

        // First, close the preview modal so the UI feels responsive
        this.showPreviewModal = false;
        this.selectedFile = null;

        // Now, call the powerful delete logic we already built
        this.deleteFile(fileId, fileName);
    }
}