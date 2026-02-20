import { LightningElement, track, wire } from 'lwc';

export default class IsocCEEmailBatch extends LightningElement {
    @track activeTab = '';  
    @track emailBatchId=null;

    handleTabSelect(event) {
        console.log('on tab select');
        this.activeTab = event.target.value; // Update selectedTab with the new tabId
        console.log('Selected tab: '+this.activeTab);
    }

    handleRowAction(event) {
        //this.activeTab = 'newEmailTab';
        this.emailBatchId = event.detail.rowId;
        this.showModal = true

    }

    closeModal() {
        this.showModal = false;
    }
    
}