import { LightningElement, track, wire, api } from 'lwc';
// FIX 1: Corrected Apex method name
import searchTaskEvents from '@salesforce/apex/ISOC_LookupController.searchTaskEvents';

export default class IsocJointActivityLookup extends LightningElement {
    @api label = 'Task/Event';
    @api placeholder = 'Search Task or Event';
    // FIX 2: Changed default icon to match your screenshot
    @api iconName = 'standard:task'; 
    @api required = false;
    @api uniqueKey = 'jointTaskEvent';
    @api disabled = false;

    @track searchTerm = '';
    @track searchResults = [];
    @track selectedRecordId = '';
    @track selectedName = '';
    @track objectApiName = '';
    @track hasFocus = false;
    
    delayTimeout;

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

    // FIX 3: Corrected wire call and added data mapping
    @wire(searchTaskEvents, { searchTerm: '$searchTerm' })
    wiredRecords({ error, data }) {
        if (data) {
            // Map Apex data (item.Name) to template property (displayName)
            // Also map the icon dynamically based on the Type
            this.searchResults = data.map(item => {
                return {
                    Id: item.Id,
                    displayName: item.Name,
                    Type: item.Type,
                    iconName: item.Type === 'Task' ? 'standard:task' : 'standard:event'
                }
            });
        } else if (error) {
            this.searchResults = [];
            console.error('Error in wiredRecords', JSON.stringify(error));
        }
    }

    // FIX 4: Corrected debouncing logic
    handleSearchTermChange(event) {
        window.clearTimeout(this.delayTimeout);
        const currentSearchTerm = event.target.value;
        this.delayTimeout = setTimeout(() => {
            // Assign to reactive property only *after* delay
            this.searchTerm = currentSearchTerm; 
        }, 300);
    }

    handleFocus() {
        this.hasFocus = true;
    }
    handleBlur() {
        // Delay blur to allow click event to register
        setTimeout(() => { this.hasFocus = false; }, 200);
    }

    handleRecordSelect(event) {
        this.selectedRecordId = event.currentTarget.dataset.id;
        this.selectedName = event.currentTarget.dataset.name;
        this.objectApiName = event.currentTarget.dataset.api; // This will work now
        this.searchTerm = this.selectedName; // Optional: reset search term
        
        const selectedEvent = new CustomEvent('recordselected', {
            detail: {
                recordId: this.selectedRecordId,
                recordName: this.selectedName,
                objectApiName: this.objectApiName,
                uniqueKey: this.uniqueKey
            }
        });
        this.dispatchEvent(selectedEvent);
    }

    handleClearSelection() {
        this.selectedRecordId = '';
        this.selectedName = '';
        this.objectApiName = '';
        this.searchTerm = '';
        
        const clearedEvent = new CustomEvent('recordselected', {
            detail: {
                recordId: '',
                recordName: '',
                objectApiName: '',
                uniqueKey: this.uniqueKey
            }
        });
        this.dispatchEvent(clearedEvent);
    }

    // Public method for validation
    @api
    reportValidity() {
        return this.template.querySelector('.validation-proxy').reportValidity();
    }

    @api
    setDefaultValue(recordId, recordName, objectApiName) {
        this.selectedRecordId = recordId;
        this.selectedName = recordName;
        this.objectApiName = objectApiName;
        this.searchTerm = recordName; // So the name shows up
        
        // Set the icon for the pill
        this.selectedIconName = objectApiName === 'Task' ? 'standard:task' : 'standard:event';
    }
}