import { LightningElement, api, wire, track } from 'lwc';
import searchRecords from '@salesforce/apex/ISOC_LookupController.searchRecords';


export default class CustomLookup extends LightningElement {
    @api label;
    @api objectApiName;
    @api placeholder = 'Search...';
    @api iconName = 'standard:record';
    @api required = false;
    @api uniqueKey;
    @api disabled = false;
    @api filterClause = '';
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedRecordId = '';
    @track selectedName = '';
    @track hasFocus = false;

    @api
    checkValidity() {
        return this.template.querySelector('.validation-proxy').checkValidity();
    }

    @api
    setDefaultValue(recordId, recordName) {
        this.selectedRecordId = recordId;
        this.selectedName = recordName;
    }
    @api
    reportValidity() {
        return this.template.querySelector('.validation-proxy').reportValidity();
    }

    get hasSelection() {
        return !!this.selectedRecordId;
    }
    
    get uniqueId() {
        return `lookup-input-${this.uniqueKey}`;
    }

    get comboboxClasses() {
        let classes = 'slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click';
        if (this.hasFocus && this.hasResults) {
            classes += ' slds-is-open';
        }
        return classes;
    }

    get hasResults() {
        return this.searchResults.length > 0;
    }

    @wire(searchRecords, { objectApiName: '$objectApiName', searchTerm: '$searchTerm', filterClause: '$filterClause' })
    wiredRecords({ error, data }) {
        if (data) {
            // this.searchResults = data;
            this.searchResults = data.map(r => ({
            ...r,
            displayName: r.Subject ? r.Subject : r.Name
        }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.searchResults = [];
        }
    }

    

    handleSearchTermChange(event) {
        window.clearTimeout(this.delayTimeout);
        const searchTerm = event.target.value;
        this.delayTimeout = setTimeout(() => {
            this.searchTerm = searchTerm;
        }, 300);
    }

    handleFocus() {
        this.hasFocus = true;
    }

    handleBlur() {
        setTimeout(() => {
            this.hasFocus = false;
        }, 200);
    }

    handleRecordSelect(event) {
        this.selectedRecordId = event.currentTarget.dataset.id;
        this.selectedName = event.currentTarget.dataset.name;
        this.searchTerm = '';
        this.searchResults = [];

        const selectedEvent = new CustomEvent('recordselected', {
            detail: {
                recordId: this.selectedRecordId,
                uniqueKey: this.uniqueKey,
                recordName: this.selectedName
            }
        });
        this.dispatchEvent(selectedEvent);
    }
 
    @api
    handleClearSelection() {
        this.selectedRecordId = '';
        this.selectedName = '';
        this.searchTerm = '';

        const clearedEvent = new CustomEvent('recordselected', {
            detail: {
                recordId: '', 
                uniqueKey: this.uniqueKey,
                recordName: ''
            }
        });
        this.dispatchEvent(clearedEvent);
    }
}