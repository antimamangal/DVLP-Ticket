import { LightningElement, api } from 'lwc';

export default class IsocCEGenericLightningDataTable extends LightningElement {
    // Public properties
    @api objectApiName; // API name of the object to query
    @api columns = []; // Array of column definitions
    @api tableData = []; // Array of records to display
    @api totalRecords = 0; // Total number of records
    @api pageSize = 10; // Number of records per page
    @api currentPage = 1; // Current page number
    @api showSearch = false; // Whether to show search bar
    @api enableRowSelection = false; // Whether to show checkboxes

    // Private properties
    selectedRows = [];
    searchTerm = '';
    debounceTimeout;

    get totalPages() {
        return Math.ceil(this.totalRecords / this.pageSize);
    }

    // Handle row selection
    handleRowSelection(event) {
        this.selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('rowselection', {
            detail: {
                selectedIds: this.selectedRows.map(row => row.Id)
            }
        }));
    }

    // Handle search input with debounce
    handleSearch(event) {
        this.searchTerm = event.target.value;
        clearTimeout(this.debounceTimeout);
        this.debounceTimeout = setTimeout(() => {
            this.dispatchEvent(new CustomEvent('search', {
                detail: {
                    searchTerm: this.searchTerm,
                    page: 1
                }
            }));
        }, 300);
    }

    // Pagination handlers
    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.dispatchPageChange();
        }
    }

    handleNext() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.dispatchPageChange();
        }
    }

    dispatchPageChange() {
        this.dispatchEvent(new CustomEvent('pagechange', {
            detail: {
                page: this.currentPage,
                pageSize: this.pageSize,
                searchTerm: this.searchTerm
            }
        }));
    }
}