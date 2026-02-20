import { LightningElement, track, wire } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';

import getDraftEmailBatchesInfo from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getDraftEmailBatchesInfo';
import getHistoryEmailBatchesInfo from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getHistoryEmailBatchesInfo';
import deleteEmailBatchAndRelated from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.deleteEmailBatchAndRelated';
import createNewChapterEmailRecord from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.createNewChapterEmailRecord';
import cloneEmailBatch from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.cloneEmailBatch';
import hasChapterEmailAccess from '@salesforce/customPermission/ISOC_CE_Outreach_Access';
import { NavigationMixin } from 'lightning/navigation';
import communityBasePath from '@salesforce/community/basePath';

const PAGE_SIZE = 5;

export default class IsocCEListEmailBatch extends NavigationMixin(LightningElement) {
    @track draftEmails = [];
    @track sentEmails = [];
    @track draftPageNumber = 1;
    @track sentPageNumber = 1;
    draftTotalRecords = 0;
    historyTotalRecords = 0;
    draftTotalPages = 0; // added by tm 10.23.25
    historyTotalPages = 0; // added by tm 10.23.25
    isChapterEmailEnabled=false;
    
    // Dynamic columns based on form factor
    @track draftColumns = [];
    @track sentColumns = [];
    
    // Desktop Draft Columns
    draftDesktopColumns = [
    { label: 'Last Modified Date', fieldName: 'LastModifiedDate', type: 'date',
        typeAttributes: { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' },
        initialWidth: 180 
    },
    { label: 'Last Modified By', fieldName: 'LastModifiedName', type: 'text', initialWidth: 200 },
    { label: 'Subject', fieldName: 'ISOC_Subject__c', type: 'text' },
    { label: 'Email Type', fieldName: 'ISOC_Email_Type__c', type: 'text', initialWidth: 180 }, 
    {
        label: 'Actions',
        type: 'customActionsType',
        initialWidth: 400,
        typeAttributes: {
            actions: [
                { label: 'Edit', name: 'edit', variant: 'brand', iconName: 'utility:edit' },
                { label: 'Clone', name: 'clone', variant: 'neutral', iconName: 'utility:preview' },
                { label: 'Delete', name: 'delete', variant: 'neutral', iconName: 'utility:delete' }
            ],
            rowId: {fieldName : 'Id'}
        },
        cellAttributes: { alignment: 'center' }
    }
];

    // Mobile Draft Columns - Primary: Subject
    draftMobileColumns = [
        { label: 'Subject', fieldName: 'ISOC_Subject__c', type: 'text', fixedWidth: 150 },
        { label: 'Last Modified', fieldName: 'LastModifiedDate', type: 'date',fixedWidth: 165,
            typeAttributes: { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' }
        },
        { label: 'Modified By', fieldName: 'LastModifiedName', type: 'text', fixedWidth: 120 },
        { label: 'Type', fieldName: 'ISOC_Email_Type__c', type: 'text', fixedWidth: 90 },
        {
            label: 'Actions',
            type: 'customActionsType',
            fixedWidth: 330,
            typeAttributes: {
                actions: [
                    { label: 'Edit', name: 'edit', variant: 'brand', iconName: 'utility:edit' },
                    { label: 'Clone', name: 'clone', variant: 'neutral', iconName: 'utility:preview' },
                    { label: 'Delete', name: 'delete', variant: 'neutral', iconName: 'utility:delete' }
                ],
                rowId: {fieldName : 'Id'}
            },
            cellAttributes: { alignment: 'center' }
        }
    ];

    // Desktop History/Sent Columns
    sentDesktopColumns = [
        { label: 'Sent On', fieldName: 'ISOC_Submitted_On__c', type: 'date',
            typeAttributes: { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit'}
        },
        { label: 'Sent By', fieldName: 'ISOC_SubmittedByName', type: 'text' },
        { label: 'Subject', fieldName: 'subjectUrl', type: 'url',
            typeAttributes: { label: { fieldName: 'ISOC_Subject__c' }, target: '_self' }
        },
        { label: 'Recipients', fieldName: 'ISOC_Recipient_Count__c', type: 'text' },
        { label: 'Email Type', fieldName: 'ISOC_Email_Type__c', type: 'text' },
        { label: 'Delivery Rate', fieldName: 'ISOC_Delivery_Rate__c', type: 'text' },
        { label: 'Open Rate', fieldName: 'ISOC_Open_Rate__c', type: 'text' },
        {
            label: 'Action',
            type: 'customActionsType',
            typeAttributes: {
                actions: [
                    { label: 'Clone', name: 'clone', variant: 'neutral', iconName: 'utility:preview' }
                ],
                rowId: {fieldName : 'Id'}
            }
        }
    ];

    // Mobile History/Sent Columns - Primary: Sent On, Subject, Sent By
    sentMobileColumns = [
        { label: 'Sent On', fieldName: 'ISOC_Submitted_On__c', type: 'date', fixedWidth: 165,
            typeAttributes: { year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit'}
        },
        { label: 'Subject', fieldName: 'subjectUrl', type: 'url', fixedWidth: 140,
            typeAttributes: { label: { fieldName: 'ISOC_Subject__c' }, target: '_self' }
        },
        { label: 'Sent By', fieldName: 'ISOC_SubmittedByName', type: 'text', fixedWidth: 110 },
        { label: 'Recipients', fieldName: 'ISOC_Recipient_Count__c', type: 'text', fixedWidth: 110 },
        { label: 'Type', fieldName: 'ISOC_Email_Type__c', type: 'text', fixedWidth: 90 },
        { label: 'Delivery', fieldName: 'ISOC_Delivery_Rate__c', type: 'text', fixedWidth: 100 },
        { label: 'Opens', fieldName: 'ISOC_Open_Rate__c', type: 'text', fixedWidth: 100 },
        {
            label: 'Action',
            type: 'customActionsType',
            fixedWidth: 120,
            typeAttributes: {
                actions: [
                    { label: 'Clone', name: 'clone', variant: 'neutral', iconName: 'utility:preview' }
                ],
                rowId: {fieldName : 'Id'}
            }
        }
    ];

    // Actions for Draft Table
    getDraftRowActions() {
        const actions = [
            { label: 'Edit', name: 'edit' },
            { label: 'Delete', name: 'delete' },
            { label: 'Clone', name: 'Clone' }
        ];
        //doneCallback(actions);
    }

    // Actions for Sent Table
    getSentRowActions() {
        const actions = [
            { label: 'Clone', name: 'Clone' }
        ];
        //doneCallback(actions);
    }

    @track showModal = false;
    @track emailBatchId;
    @track showUnsavedModal = false;
    @track showDeleteConfirmModal = false; // UAT: Delete confirmation modal
    @track pendingDeleteId = null; // UAT: Track which item to delete

    handleNewEmail() {
        //console.log('handleNewEmail');
        createNewChapterEmailRecord({})
                .then((data) => {
                    //console.log('Data: '+data);         
                    this.emailBatchId = data; // Replace with actual value
                    this.showModal = true;
                })
                .catch((error) => {
                    console.error('Error creating chapter email record:', error.message);
                });
            
        
    }

    // handleEmailSentEvent(){
    //     console.log('handleEmailSentEvent');
    //     this.sentPageNumber = 1;
    //     this.loadHistoryEmailBatchesInfo();
    //     this.finalizeClose(false);
    // }
    handleEmailSentEvent(){
        // console.log('handleEmailSentEvent');
        
        // 1. Reset pagination to Page 1
        this.sentPageNumber = 1;
        this.draftPageNumber = 1;

        // 2. Close the modal IMMEDIATELY (Do not use finalizeClose() to avoid the auto-refresh)
       
        this.finalizeClose(false);
        // 3. Wait for database commit, then refresh
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.loadHistoryEmailBatchesInfo(); // This refreshes both History and Drafts
        }, 1000); 
    }

    closeModal() {
        //console.log('Model closed-----');
        // 👇 Finds the first <c-email-composer> element in your template
        try{
            //const childCmp = this.template.querySelector('c-isoc-c-e-chapter-email-screen-flow');
            const wrapperCmp = this.template.querySelector('c-isoc-c-e-chapter-email-screen-flow');
            if (wrapperCmp && typeof wrapperCmp.checkUnsavedChanges === 'function') {
                //console.log('wrapper-----');
            // Calls the @api method exposed by the child
            wrapperCmp.checkUnsavedChanges().then(result => {                
                if (result.shouldClose) {
                    //console.log('Close Modal got response: ');                    
                    // Show custom confirmation modal
                    this.showUnsavedModal = true;
                    //this.showModal = false;
                    //this.loadListEmailBatchInfo();
                    // Refresh the current page
                    //window.location.reload();
                } else {
                    this.finalizeClose(false); // close without saving
                }
            });
            } else {
                //console.log('No child Modal: ');
                this.showModal = false;
                // Refresh the current page
                //window.location.reload();
            }
        }catch(e){
            console.log(e.message);
            this.showModal = false;
            this.loadListEmailBatchInfo();
        }      
    }

    cancelClose() {
        this.showUnsavedModal = false; // just hide confirmation
    }

    discardChanges() {
        //console.log('Changes discarded');
        this.showUnsavedModal = false;
        this.finalizeClose(false); // close without saving
    }

    saveDraft() {
        this.showUnsavedModal = false;
        //console.log('Save Draft');
        const wrapper = this.template.querySelector('c-isoc-c-e-chapter-email-screen-flow');
        if (wrapper && typeof wrapper.handleSaveDraftEmail === 'function') {
            wrapper.handleSaveDraftEmail().then(() => {
                this.finalizeClose(true);
            }).catch(err => console.error('Error saving draft:', err));
        } else {
            this.finalizeClose();
        }
    }

    finalizeClose(isRefreshNeeded) {
        this.showModal = false;
        this.loadListEmailBatchInfo();
        if(isRefreshNeeded) {
            window.location.reload();
        }
        
    }

    connectedCallback() {
        //console.log('from connected callback');
        // Set columns based on form factor
        if (FORM_FACTOR === 'Small') {
            this.draftColumns = this.draftMobileColumns;
            this.sentColumns = this.sentMobileColumns;
        } else {
            this.draftColumns = this.draftDesktopColumns;
            this.sentColumns = this.sentDesktopColumns;
        }
        
        if( this.sentPageNumber && hasChapterEmailAccess ) {
            this.isChapterEmailEnabled = true;
            this.loadListEmailBatchInfo();
        } else {
            console.log('No Outreach Access');
        }
        
    }


    loadDraftEmailBatchesInfo() {
        getDraftEmailBatchesInfo({
            pageSize: PAGE_SIZE,
            pageNumber: this.draftPageNumber
        })
        .then(data => {
            if(data) {
                let transformedData = this.transformData(
                    data.draftEmailBatches,
                    'LastModifiedName',
                    'LastModifiedBy.Name'
                );
                this.draftEmails = transformedData;
                this.draftTotalRecords = data.totalRecords;
                // added by tm 10.23.25
                this.draftTotalPages = Math.ceil(this.draftTotalRecords / PAGE_SIZE);
            }
        })
        .catch(error => {
            console.error('Error loading draft emails:', error.message);
            // Handle error display here
        })
        .finally(() => {
            //console.log('Loading');
        });
    }

    loadHistoryEmailBatchesInfo() {
        getHistoryEmailBatchesInfo({
            pageSize: PAGE_SIZE,
            pageNumber: this.sentPageNumber
        })
        .then(data => {
            if(data) {
                
                console.log('History: '+JSON.stringify(data.historyEmailBatches));
                let transformedData = this.transformData(
                    data.historyEmailBatches,
                    'ISOC_SubmittedByName',
                    'ISOC_Submitted_By__r.Name'
                );
                
                // UAT: Format Delivery and Open rates as "Total (Rate%)"
                transformedData = transformedData.map(item => ({
                    ...item,
                    subjectUrl: communityBasePath + '/isoc-chapter-email/' + item.Id,
                    ISOC_Delivery_Rate__c: this.formatRateDisplay(item.ISOC_Total_Delivered_Count__c, item.ISOC_Delivery_Rate__c),
                    ISOC_Open_Rate__c: this.formatRateDisplay(item.ISOC_Total_Open_Count__c, item.ISOC_Open_Rate__c)
                }));
                
                //console.log('History: '+JSON.stringify(transformedData));
                this.sentEmails = transformedData;
                this.historyTotalRecords = data.totalRecords;
                // added by tm 10.23.25
                this.historyTotalPages = Math.ceil(this.historyTotalRecords / PAGE_SIZE);
            }
        })
        .catch(error => {
            console.error('Error loading draft emails:', error.message);
            console.log(JSON.stringify(error));
            // Handle error display here
        })
        .finally(() => {
            //console.log('Loading');
        });

    }

    loadListEmailBatchInfo(){
        //console.log('Called  loadListEmailBatchInfo');
        this.loadDraftEmailBatchesInfo();
        this.loadHistoryEmailBatchesInfo();
        
    }

    /*transformData(data) {
        return data.map(item => {
            let transformedItem = { ...item };
            if (item.Submitted_By__r) {
                transformedItem.Submitted_By_Name = item.Submitted_By__r.Name;
                delete transformedItem.Submitted_By__r;
            }
            return transformedItem;
        });
    }*/

    transformData(data, newKey, oldKeyPath) {
        return data.map(item => {
            let transformedItem = { ...item };
            const oldKeyParts = oldKeyPath.split('.');
            let oldValue = item;
            
            for (const part of oldKeyParts) {
                if (oldValue && oldValue.hasOwnProperty(part)) {
                    oldValue = oldValue[part];
                } else {
                    oldValue = undefined;
                    break;
                }
            }
            
            if (oldValue !== undefined) {
                transformedItem[newKey] = oldValue;
                delete transformedItem[oldKeyParts[0]];
            }
            
            return transformedItem;
        });
    }

    handleNextDraft() {
        if (this.draftPageNumber * PAGE_SIZE < this.draftTotalRecords) {
            this.draftPageNumber++;
        }
        this.loadDraftEmailBatchesInfo();
    }

    handlePrevDraft() {
        if (this.draftPageNumber > 1) {
            this.draftPageNumber--;
        }
        this.loadDraftEmailBatchesInfo();
    }

    handleNextSent() {
        if (this.sentPageNumber * PAGE_SIZE < this.historyTotalRecords) {
            this.sentPageNumber++;
        }
        this.loadHistoryEmailBatchesInfo();
    }

    handlePrevSent() {
        if (this.sentPageNumber > 1) {
            this.sentPageNumber--;
        }
        this.loadHistoryEmailBatchesInfo();
    }

    // Add this method to handle custom actions
        handleCustomAction(event) {
            const action = event.detail.action;
            const rowId = event.detail.rowId;

            switch (action) {
                case 'view':
                    this.viewRecord(rowId);
                    break;
                case 'edit':
                    this.editRecord(rowId);
                    break;
                case 'delete':
                    this.deleteRecord(rowId);
                    break;
                default:
                    break;
            }
        }

        // Action handlers
        viewRecord(rowId) {
            //console.log('Viewing:', rowId);
            // Add your logic here
        }

        editRecord(rowId) {
            //console.log('Editing:', rowId);
            // Add your logic here
        }

        deleteRecord(rowId) {
            //console.log('Deleting:', rowId);
            // Add your logic here
        }

        // Handle View action
        handleView() {
            //console.log('View button clicked: ');
            this.dispatchEvent(new CustomEvent('view', { detail: { rowId: this.rowId } }));
        }

        // Handle Edit action
        handleEdit() {
            this.dispatchEvent(new CustomEvent('edit', { detail: { rowId: this.rowId } }));
        }

        // Handle Delete action
        handleDelete() {
            this.dispatchEvent(new CustomEvent('delete', { detail: { rowId: this.rowId } }));
        }

        handleDraftRowAction(event){
            //console.log('handleDraftRowAction: onrowaction '+JSON.stringify(event.detail));
            if( event.detail.action == 'edit') {
                //console.log('inside if loop');
                this.emailBatchId = event.detail.rowId; // Replace with actual value
                //console.log('this.emailBatchId: '+this.emailBatchId);
                this.showModal = true;
            } else if( event.detail.action == 'delete') {
                // UAT: Show confirmation modal instead of deleting directly
                this.pendingDeleteId = event.detail.rowId;
                this.showDeleteConfirmModal = true;
            } else if( event.detail.action == 'clone') {
                //console.log('call clone method and clone records-----');
                this.emailBatchId = event.detail.rowId;
                //console.log('emailBatchId: '+this.emailBatchId);
                cloneEmailBatch({ batchId: this.emailBatchId })
                .then(() => {
                    
                    // Optional: Refresh the view if needed
                    eval("$A.get('e.force:refreshView').fire();");
                    //this.loadListEmailBatchInfo();
                })
                .catch(error => {
                    console.log( error.message);
                });  
            }
        }

        showToast(title, message, variant) {
            const event = new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
                mode: "pester"
            });
            this.dispatchEvent(event);
        }

        // UAT: Cancel delete action
        cancelDelete() {
            this.showDeleteConfirmModal = false;
            this.pendingDeleteId = null;
        }

        // UAT: Confirm and execute delete action
        confirmDelete() {
            this.showDeleteConfirmModal = false;
            if (this.pendingDeleteId) {
                deleteEmailBatchAndRelated({ batchId: this.pendingDeleteId })
                    .then(() => {
                        // Refresh the view
                        eval("$A.get('e.force:refreshView').fire();");
                    })
                    .catch(error => {
                        console.log(error.message);
                    });
                this.pendingDeleteId = null;
            }
        }

        // UAT: Format rate as "Total (Rate%)" e.g., "2 (66.67%)"
        formatRateDisplay(count, rate) {
            if (count == null && rate == null) return '';
            const countVal = count != null ? Math.round(count) : 0;
            const rateVal = rate != null ? parseFloat(rate).toFixed(2) : '0.00';
            return `${countVal} (${rateVal}%)`;
        }

}