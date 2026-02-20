import { LightningElement, api, track, wire } from 'lwc';
import isCurrentUserPortal from '@salesforce/apex/ISOC_CECloudStorageController.isCurrentUserPortal';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getFiles from '@salesforce/apex/ISOC_CECloudStorageController.getFiles';
import getMappingConfig from '@salesforce/apex/ISOC_CECloudStorageController.getMappingConfig';
import deleteFile from '@salesforce/apex/ISOC_CECloudStorageController.deleteFile';
import getDownloadUrl from '@salesforce/apex/ISOC_CECloudStorageController.getDownloadUrl';
import LightningConfirm from 'lightning/confirm';


export default class isocCECloudStorageFileList extends LightningElement {
    // Public properties
    @api files = [];
    @api isLoading = false;
    @api errorMessage = '';
    @api canDelete = false;
    @api pageSize = '10';
    @track showUploadModal = false;
    // Tracked properties
    @track currentPage = 1;
    @track sortField = 'modifiedDate';
    @track sortDirection = 'desc';
    @track canUpload = true; // Controls whether upload button is visible
    @track filesForMetadata = [];
    @track showMetadataModal = false;
    @track isLoadingAll = false;
    @track selectedFile = null;
    @track showPreviewModal = false;
    wiredFilesResult;
    wiredConfigResult;
    @track showFileListModal = false;
    @track attachmentTypeOptions = [];
    @track cacheBuster = Date.now();
    @api recordId;
    @api objectApiName;

    @wire(getFiles, {
        objectApiName: '$objectApiName',
        recordId: '$recordId',
        pageSize: 50,
        nextToken: null,
        searchFilter: null,
        cacheBuster: '$cacheBuster'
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

    // Page size options
    pageSizeOptions = [
        { label: '5', value: '5' },
        { label: '10', value: '10' },
        { label: '25', value: '25' },
        { label: '50', value: '50' },
        { label: '100', value: '100' }
    ];

    @track isPortalUser = false; // Default to false (not portal)

    @wire(isCurrentUserPortal)
    wiredUser({ error, data }) {
        if (data) {
            this.isPortalUser = data;
        } else if (error) {
            console.error('Error checking portal user', error);
            // Fail safely by assuming it IS a portal user to hide buttons
            this.isPortalUser = true; 
        }
    }

    get filesCount() {
        console.log('isocCECloudStorageFileList: files '+this.files);
        return this.files ? this.files.length : 0;
    }

    get displayFiles() {
        if (!this.files) return [];
        return this.files.slice(0, this.maxPreviewFiles);
    }

    // Computed properties
    get hasFiles() {
        console.log('files '+this.isLoading + this.hasError + this.files + this.files.length);
        return !this.isLoading && !this.hasError && this.files && this.files.length > 0;
    }

    get hasError() {
        return !this.isLoading && this.errorMessage;
    }

    get showNoFiles() {
        return !this.isLoading && !this.hasError && (!this.files || this.files.length === 0);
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

    get processedFiles() {
        if (!this.files) return [];
        
        return this.files.map(file => ({
            ...file,
            iconName: this.getFileIcon(file.fileExtension),
            modifiedDateFormatted: this.formatDate(file.modifiedDate),
            modifiedDateFull: this.formatFullDate(file.modifiedDate)
        }));
    }

    get sortedFiles() {
        if (!this.processedFiles || this.processedFiles.length === 0) {
            return [];
        }

        const sorted = [...this.processedFiles].sort((a, b) => {
            let aValue = this.getSortValue(a, this.sortField);
            let bValue = this.getSortValue(b, this.sortField);

            // Handle null/undefined values
            if (aValue == null && bValue == null) return 0;
            if (aValue == null) return this.sortDirection === 'asc' ? -1 : 1;
            if (bValue == null) return this.sortDirection === 'asc' ? 1 : -1;

            // Compare values
            let result = 0;
            if (typeof aValue === 'string' && typeof bValue === 'string') {
                result = aValue.toLowerCase().localeCompare(bValue.toLowerCase());
            } else if (aValue instanceof Date && bValue instanceof Date) {
                result = aValue.getTime() - bValue.getTime();
            } else if (typeof aValue === 'number' && typeof bValue === 'number') {
                result = aValue - bValue;
            } else {
                result = String(aValue).localeCompare(String(bValue));
            }

            return this.sortDirection === 'desc' ? -result : result;
        });

        // Apply pagination
        const startIndex = (this.currentPage - 1) * this.pageSize;
        const endIndex = startIndex + parseInt(this.pageSize);
        return sorted.slice(startIndex, endIndex);
    }

    get totalRecords() {
        return this.processedFiles ? this.processedFiles.length : 0;
    }

    get totalPages() {
        return Math.ceil(this.totalRecords / this.pageSize);
    }

    get startRecord() {
        if (this.totalRecords === 0) return 0;
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endRecord() {
        const end = this.currentPage * this.pageSize;
        return Math.min(end, this.totalRecords);
    }

    get isFirstPage() {
        return this.currentPage <= 1;
    }

    get isLastPage() {
        return this.currentPage >= this.totalPages;
    }

    get showPagination() {
        return this.hasFiles && this.totalRecords > this.pageSize;
    }

    // Sort indicators
    get isNameSorted() {
        return this.sortField === 'name';
    }

    get isSizeSorted() {
        return this.sortField === 'size';
    }

    get isModifiedSorted() {
        return this.sortField === 'modifiedDate';
    }

    get nameSortIcon() {
        return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
    }

    get sizeSortIcon() {
        return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
    }

    get modifiedSortIcon() {
        return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
    }

    handleUploadClick() {
        this.showUploadModal = true;
    }

    // Event handlers
    handleSort(event) {
        const field = event.currentTarget.dataset.field;
        
        if (this.sortField === field) {
            // Toggle direction if same field
            this.sortDirection = this.sortDirection === 'asc' ? 'desc' : 'asc';
        } else {
            // New field, default to ascending
            this.sortField = field;
            this.sortDirection = 'asc';
        }

        // Reset to first page when sorting changes
        this.currentPage = 1;
    }

    /**
     * Dispatches a single, consistent 'fileaction' event that the parent component can handle.
     * @param {string} action - The name of the action (e.g., 'preview', 'download').
     * @param {string} fileId - The ID of the file being acted upon.
     */
    dispatchFileAction(action, fileId) {
        this.dispatchEvent(new CustomEvent('fileaction', {
            detail: { action, fileId }
        }));
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }

    handlePreview(event) {
        const fileId = event.currentTarget.dataset.fileId;
        this.dispatchFileAction('preview', fileId);
    }

    handleDownload(event) {
        const fileId = event.currentTarget.dataset.fileId;
        this.dispatchFileAction('download', fileId);
    }   

    handleOpen(event) {
        // The 'open' action uses the webUrl directly, so we'll find the file to pass it up
        const fileId = event.currentTarget.dataset.fileId;
        const file = this.files.find(f => f.id === fileId);
        if (file) {
            this.dispatchFileAction('open', fileId);
        }
    }

    handleDelete(event) {
        const fileId = event.currentTarget.dataset.fileId;
        this.dispatchFileAction('delete', fileId);
    }

    handlePrevious() {
        if (!this.isFirstPage) {
            this.currentPage--;
        }
    }

    handleNext() {
        if (!this.isLastPage) {
            this.currentPage++;
        }
    }

    handleViewAllClick() {
        this.showFileListModal = true;
        this.loadAllFiles();
    }

    handleFileListClose() {
        this.showFileListModal = false;
    }

    handlePageSizeChange(event) {
        this.pageSize = parseInt(event.detail.value);
        this.currentPage = 1; // Reset to first page
    }

     handleUploadComplete(event) {
        console.log('📋 FILE LIST: handleUploadComplete called');
        console.log('📋 Event detail:', event.detail);
        
        debugger;
        this.showUploadModal = false;
        const successfulFiles = event.detail.uploadedFiles || [];
        console.log('📋 Successful files:', successfulFiles);
        
        this.refreshFiles();
        if (successfulFiles.length > 0) {
            this.filesForMetadata = successfulFiles.map(file => ({
                id: file.id,
                name: file.name,
                webUrl: file.webUrl
            }));
            this.showMetadataModal = true;
            
            // Dispatch event to parent (related list component) - NO BUBBLING
            console.log('📋 Dispatching uploadcomplete event to parent (related list) - no bubbling');
            this.dispatchEvent(new CustomEvent('uploadcomplete', {
                detail: {
                    uploadedFiles: successfulFiles
                }
                // bubbles and composed removed - event only goes to direct parent
            }));
        } 
    }
    
    handleMetadataSave() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
        this.showToast('Success', 'Attachment records created successfully.', 'success');
        this.refreshFiles();
    }

    handleFileClick(event) {
        const fileId = event.target.dataset.fileId;
        const file = this.files.find(f => f.id === fileId);
        if (file) {
            this.selectedFile = file;
            this.showPreviewModal = true;
        }
    }

    handlePreviewClose() {
        this.showPreviewModal = false;
        this.selectedFile = null;
    }

    handleDragOver(event) {
        event.preventDefault();
        event.dataTransfer.dropEffect = 'copy';
    }

    handleDragLeave(event) {
        event.preventDefault();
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

    async deleteFile(fileId, fileName) {
        if (!fileId) return;

        const result = await this.showConfirmDialog(
            'Remove File',
            `Are you sure you want to remove "${fileName}"? This action cannot be undone.`
        );

        if (result) {
            try {
                const deleteResult = await deleteFile({ itemId: fileId });
                if (deleteResult.success) {
                    this.showToast('Success', `File "${fileName}" removed successfully`, 'success');
                    this.refreshFiles(); 
                } else {
                    this.showToast('Error', deleteResult.errorMessage || 'Failed to remove file', 'error');
                }
            } catch (error) {
                this.showToast('Error', 'Failed to remove a file : ' + error.message, 'error');
            }
        }
    }

    refreshFiles() {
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
                    this.showToast('Success', `File "${fileName}" is removed.`, 'success');
                    this.refreshFiles();
                    this.loadAllFiles(); 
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
        const processed = files.map(file => {
            const metadata = `${this.formatDate(file.modifiedDate)} • ${file.sizeDisplay} • ${file.fileExtension}`;
            return {
                ...file,
                iconName: this.getFileIcon(file.fileExtension),
                modifiedDateFormatted: this.formatDate(file.modifiedDate),
                metadata: metadata
            };
        });

        return processed.sort((a, b) => {
            const dateA = a.modifiedDate ? new Date(a.modifiedDate) : new Date(0);
            const dateB = b.modifiedDate ? new Date(b.modifiedDate) : new Date(0);
            // Handle invalid dates
            if (isNaN(dateA.getTime()) && isNaN(dateB.getTime())) return 0;
            if (isNaN(dateA.getTime())) return 1;
            if (isNaN(dateB.getTime())) return -1;
            return dateB.getTime() - dateA.getTime();
        });
    }   



    handleMetadataClose() {
        this.showMetadataModal = false;
        this.filesForMetadata = [];
    }

    handleUploadCancel() {
        this.showUploadModal = false;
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

    handleDeleteFromPreview(event) {
        const { fileId, fileName } = event.detail;

        this.showPreviewModal = false;
        this.selectedFile = null;

        this.deleteFile(fileId, fileName);
    }

    async showConfirmDialog(title, message) {
        const result = await LightningConfirm.open({
            message: message,
            variant: 'headerless',
            label: title,
        });
            return result;
    }

    // Helper methods
    getSortValue(file, field) {
        switch (field) {
            case 'name':
                return file.name;
            case 'size':
                return file.size || 0;
            case 'modifiedDate':
                if (!file.modifiedDate) return new Date(0);
                const date = new Date(file.modifiedDate);
                // Return a valid date or epoch if invalid
                return isNaN(date.getTime()) ? new Date(0) : date;
            default:
                return file[field];
        }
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
            // Parse the date string - handle ISO 8601 format with UTC timezone
            let date;
            if (typeof dateString === 'string') {
                date = new Date(dateString);
                if (isNaN(date.getTime())) {
                    console.error('Invalid date string:', dateString);
                    return dateString;
                }
            } else if (dateString instanceof Date) {
                date = dateString;
            } else {
                return dateString;
            }
            
            // Getting current date and file date, normalized to start of day in local timezone
            const now = new Date();
            const fileDate = new Date(date);
            
            // Creating date objects for comparison at day level (ignore time)
            const nowDate = new Date(now.getFullYear(), now.getMonth(), now.getDate());
            const fileDateOnly = new Date(fileDate.getFullYear(), fileDate.getMonth(), fileDate.getDate());
            
            const diffTime = nowDate.getTime() - fileDateOnly.getTime();
            const diffDays = Math.floor(Math.abs(diffTime) / (1000 * 60 * 60 * 24));
            
            if (diffDays === 0) {
                return 'today';
            } else if (diffDays === 1) {
                return diffTime > 0 ? 'yesterday' : 'today';
            } else if (diffDays < 7) {
                return diffTime > 0 ? `${diffDays} days ago` : `in ${diffDays} days`;
            } else if (diffDays < 30) {
                const weeks = Math.floor(diffDays / 7);
                return diffTime > 0 
                    ? (weeks === 1 ? '1 week ago' : `${weeks} weeks ago`)
                    : (weeks === 1 ? 'in 1 week' : `in ${weeks} weeks`);
            } else if (diffDays < 365) {
                const months = Math.floor(diffDays / 30);
                return diffTime > 0
                    ? (months === 1 ? '1 month ago' : `${months} months ago`)
                    : (months === 1 ? 'in 1 month' : `in ${months} months`);
            } else {
                return fileDate.toLocaleDateString();
            }
        } catch (error) {
            console.error('Error formatting date:', error, dateString);
            return dateString;
        }
    }

    formatFullDate(dateString) {
        if (!dateString) return '';
        
        try {
            // Parse the date string - handle ISO 8601 format with UTC timezone
            let date;
            if (typeof dateString === 'string') {
                date = new Date(dateString);
                // Check if date is valid
                if (isNaN(date.getTime())) {
                    console.error('Invalid date string:', dateString);
                    return dateString;
                }
            } else if (dateString instanceof Date) {
                date = dateString;
            } else {
                return String(dateString);
            }
            
            // Format with locale-aware date and time
            return date.toLocaleString(undefined, {
                year: 'numeric',
                month: 'short',
                day: 'numeric',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            });
        } catch (error) {
            console.error('Error formatting full date:', error, dateString);
            return String(dateString);
        }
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

    // Public methods
    @api
    refreshData() {
        // Reset pagination and sorting
        this.currentPage = 1;
        // Trigger re-render by updating a tracked property
        this.sortField = this.sortField;
    }

    @api
    goToPage(pageNumber) {
        if (pageNumber >= 1 && pageNumber <= this.totalPages) {
            this.currentPage = pageNumber;
        }
    }

    @api
    sortBy(field, direction = 'asc') {
        this.sortField = field;
        this.sortDirection = direction;
        this.currentPage = 1;
    }
}