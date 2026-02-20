// import { LightningElement, api, track, wire } from 'lwc';
// import isCurrentUserPortal from '@salesforce/apex/CloudStorageController.isCurrentUserPortal';

// export default class OneDriveFileList extends LightningElement {
//     // Public properties
//     @api files = [];
//     @api isLoading = false;
//     @api errorMessage = '';
//     @api canDelete = false;
//     @api pageSize = '10';

//     // Tracked properties
//     @track currentPage = 1;
//     @track sortField = 'modifiedDate';
//     @track sortDirection = 'desc';

//     // Page size options
//     pageSizeOptions = [
//         { label: '5', value: '5' },
//         { label: '10', value: '10' },
//         { label: '25', value: '25' },
//         { label: '50', value: '50' },
//         { label: '100', value: '100' }
//     ];

//     @track isPortalUser = false; // Default to false (not portal)

//     @wire(isCurrentUserPortal)
//     wiredUser({ error, data }) {
//         if (data) {
//             this.isPortalUser = data;
//         } else if (error) {
//             console.error('Error checking portal user', error);
//             // Fail safely by assuming it IS a portal user to hide buttons
//             this.isPortalUser = true; 
//         }
//     }
//     // Computed properties
//     get hasFiles() {
//         return !this.isLoading && !this.hasError && this.files && this.files.length > 0;
//     }

//     get hasError() {
//         return !this.isLoading && this.errorMessage;
//     }

//     get showNoFiles() {
//         return !this.isLoading && !this.hasError && (!this.files || this.files.length === 0);
//     }

//     get processedFiles() {
//         if (!this.files) return [];
        
//         return this.files.map(file => ({
//             ...file,
//             iconName: this.getFileIcon(file.fileExtension),
//             modifiedDateFormatted: this.formatDate(file.modifiedDate),
//             modifiedDateFull: this.formatFullDate(file.modifiedDate)
//         }));
//     }

//     get sortedFiles() {
//         if (!this.processedFiles || this.processedFiles.length === 0) {
//             return [];
//         }

//         const sorted = [...this.processedFiles].sort((a, b) => {
//             let aValue = this.getSortValue(a, this.sortField);
//             let bValue = this.getSortValue(b, this.sortField);

//             // Handle null/undefined values
//             if (aValue == null && bValue == null) return 0;
//             if (aValue == null) return this.sortDirection === 'asc' ? -1 : 1;
//             if (bValue == null) return this.sortDirection === 'asc' ? 1 : -1;

//             // Compare values
//             let result = 0;
//             if (typeof aValue === 'string' && typeof bValue === 'string') {
//                 result = aValue.toLowerCase().localeCompare(bValue.toLowerCase());
//             } else if (aValue instanceof Date && bValue instanceof Date) {
//                 result = aValue.getTime() - bValue.getTime();
//             } else if (typeof aValue === 'number' && typeof bValue === 'number') {
//                 result = aValue - bValue;
//             } else {
//                 result = String(aValue).localeCompare(String(bValue));
//             }

//             return this.sortDirection === 'desc' ? -result : result;
//         });

//         // Apply pagination
//         const startIndex = (this.currentPage - 1) * this.pageSize;
//         const endIndex = startIndex + parseInt(this.pageSize);
//         return sorted.slice(startIndex, endIndex);
//     }

//     get totalRecords() {
//         return this.processedFiles ? this.processedFiles.length : 0;
//     }

//     get totalPages() {
//         return Math.ceil(this.totalRecords / this.pageSize);
//     }

//     get startRecord() {
//         if (this.totalRecords === 0) return 0;
//         return (this.currentPage - 1) * this.pageSize + 1;
//     }

//     get endRecord() {
//         const end = this.currentPage * this.pageSize;
//         return Math.min(end, this.totalRecords);
//     }

//     get isFirstPage() {
//         return this.currentPage <= 1;
//     }

//     get isLastPage() {
//         return this.currentPage >= this.totalPages;
//     }

//     get showPagination() {
//         return this.hasFiles && this.totalRecords > this.pageSize;
//     }

//     // Sort indicators
//     get isNameSorted() {
//         return this.sortField === 'name';
//     }

//     get isSizeSorted() {
//         return this.sortField === 'size';
//     }

//     get isModifiedSorted() {
//         return this.sortField === 'modifiedDate';
//     }

//     get nameSortIcon() {
//         return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
//     }

//     get sizeSortIcon() {
//         return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
//     }

//     get modifiedSortIcon() {
//         return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
//     }

//     // Event handlers
//     handleSort(event) {
//         const field = event.currentTarget.dataset.field;
        
//         if (this.sortField === field) {
//             // Toggle direction if same field
//             this.sortDirection = this.sortDirection === 'asc' ? 'desc' : 'asc';
//         } else {
//             // New field, default to ascending
//             this.sortField = field;
//             this.sortDirection = 'asc';
//         }

//         // Reset to first page when sorting changes
//         this.currentPage = 1;
//     }

//     /**
//      * Dispatches a single, consistent 'fileaction' event that the parent component can handle.
//      * @param {string} action - The name of the action (e.g., 'preview', 'download').
//      * @param {string} fileId - The ID of the file being acted upon.
//      */
//     dispatchFileAction(action, fileId) {
//         this.dispatchEvent(new CustomEvent('fileaction', {
//             detail: { action, fileId }
//         }));
//     }

//     handlePreview(event) {
//         const fileId = event.currentTarget.dataset.fileId;
//         this.dispatchFileAction('preview', fileId);
//     }

//     handleDownload(event) {
//         const fileId = event.currentTarget.dataset.fileId;
//         this.dispatchFileAction('download', fileId);
//     }   

//     handleOpen(event) {
//         // The 'open' action uses the webUrl directly, so we'll find the file to pass it up
//         const fileId = event.currentTarget.dataset.fileId;
//         const file = this.files.find(f => f.id === fileId);
//         if (file) {
//             this.dispatchFileAction('open', fileId);
//         }
//     }

//     handleDelete(event) {
//         const fileId = event.currentTarget.dataset.fileId;
//         this.dispatchFileAction('delete', fileId);
//     }

//     handlePrevious() {
//         if (!this.isFirstPage) {
//             this.currentPage--;
//         }
//     }

//     handleNext() {
//         if (!this.isLastPage) {
//             this.currentPage++;
//         }
//     }

//     handlePageSizeChange(event) {
//         this.pageSize = parseInt(event.detail.value);
//         this.currentPage = 1; // Reset to first page
//     }

//     // Helper methods
//     getSortValue(file, field) {
//         switch (field) {
//             case 'name':
//                 return file.name;
//             case 'size':
//                 return file.size || 0;
//             case 'modifiedDate':
//                 return file.modifiedDate ? new Date(file.modifiedDate) : new Date(0);
//             default:
//                 return file[field];
//         }
//     }

//     getFileIcon(extension) {
//         if (!extension) return 'doctype:unknown';
        
//         const iconMap = {
//             'pdf': 'doctype:pdf',
//             'doc': 'doctype:word',
//             'docx': 'doctype:word',
//             'xls': 'doctype:excel',
//             'xlsx': 'doctype:excel',
//             'ppt': 'doctype:ppt',
//             'pptx': 'doctype:ppt',
//             'txt': 'doctype:txt',
//             'zip': 'doctype:zip',
//             'png': 'doctype:image',
//             'jpg': 'doctype:image',
//             'jpeg': 'doctype:image',
//             'gif': 'doctype:image',
//             'bmp': 'doctype:image',
//             'svg': 'doctype:image'
//         };
        
//         return iconMap[extension.toLowerCase()] || 'doctype:unknown';
//     }

//     formatDate(dateString) {
//         if (!dateString) return '';
        
//         try {
//             const date = new Date(dateString);
//             const now = new Date();
//             const diffTime = Math.abs(now - date);
//             const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
            
//             if (diffDays === 0) {
//                 return 'today';
//             } else if (diffDays === 1) {
//                 return 'yesterday';
//             } else if (diffDays < 7) {
//                 return `${diffDays} days ago`;
//             } else if (diffDays < 30) {
//                 const weeks = Math.floor(diffDays / 7);
//                 return weeks === 1 ? '1 week ago' : `${weeks} weeks ago`;
//             } else if (diffDays < 365) {
//                 const months = Math.floor(diffDays / 30);
//                 return months === 1 ? '1 month ago' : `${months} months ago`;
//             } else {
//                 return date.toLocaleDateString();
//             }
//         } catch (error) {
//             return dateString;
//         }
//     }

//     formatFullDate(dateString) {
//         if (!dateString) return '';
        
//         try {
//             const date = new Date(dateString);
//             return date.toLocaleString();
//         } catch (error) {
//             return dateString;
//         }
//     }

//     // Public methods
//     @api
//     refreshData() {
//         // Reset pagination and sorting
//         this.currentPage = 1;
//         // Trigger re-render by updating a tracked property
//         this.sortField = this.sortField;
//     }

//     @api
//     goToPage(pageNumber) {
//         if (pageNumber >= 1 && pageNumber <= this.totalPages) {
//             this.currentPage = pageNumber;
//         }
//     }

//     @api
//     sortBy(field, direction = 'asc') {
//         this.sortField = field;
//         this.sortDirection = direction;
//         this.currentPage = 1;
//     }
// }

import { LightningElement, api, track, wire } from 'lwc';
import isCurrentUserPortal from '@salesforce/apex/CloudStorageController.isCurrentUserPortal';

export default class OneDriveFileList extends LightningElement {
    // Public properties
    @api files = [];
    @api isLoading = false;
    @api errorMessage = '';
    @api canDelete = false;
    @api pageSize = '10';

    // Tracked properties
    @track currentPage = 1;
    @track sortField = 'modifiedDate';
    @track sortDirection = 'desc';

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
    // Computed properties
    get hasFiles() {
        return !this.isLoading && !this.hasError && this.files && this.files.length > 0;
    }

    get hasError() {
        return !this.isLoading && this.errorMessage;
    }

    get showNoFiles() {
        return !this.isLoading && !this.hasError && (!this.files || this.files.length === 0);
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
        // Only show pagination if there are files and more files than the page size
        return this.hasFiles && this.totalRecords > parseInt(this.pageSize, 10);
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

    handlePreview(event) {
        const fileId = event.currentTarget.dataset.fileId;
        this.dispatchFileAction('preview', fileId);
    }

    handleDownload(event) {
        const fileId = event.currentTarget.dataset.fileId;
        this.dispatchFileAction('download', fileId);
    }   

    handleOpen(event) {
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

    handlePageSizeChange(event) {
        this.pageSize = parseInt(event.detail.value);
        this.currentPage = 1; // Reset to first page
    }

    // Helper methods
    getSortValue(file, field) {
        switch (field) {
            case 'name':
                return file.name;
            case 'size':
                return file.size || 0;
            case 'modifiedDate':
                return file.modifiedDate ? new Date(file.modifiedDate) : new Date(0);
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
            const date = new Date(dateString);
            const now = new Date();
            const diffTime = Math.abs(now - date);
            const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
            
            if (diffDays === 0) {
                return 'today';
            } else if (diffDays === 1) {
                return 'yesterday';
            } else if (diffDays < 7) {
                return `${diffDays} days ago`;
            } else if (diffDays < 30) {
                const weeks = Math.floor(diffDays / 7);
                return weeks === 1 ? '1 week ago' : `${weeks} weeks ago`;
            } else if (diffDays < 365) {
                const months = Math.floor(diffDays / 30);
                return months === 1 ? '1 month ago' : `${months} months ago`;
            } else {
                return date.toLocaleDateString();
            }
        } catch (error) {
            return dateString;
        }
    }

    formatFullDate(dateString) {
        if (!dateString) return '';
        
        try {
            const date = new Date(dateString);
            return date.toLocaleString();
        } catch (error) {
            return dateString;
        }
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