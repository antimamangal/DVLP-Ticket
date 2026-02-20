import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';

// Note: You must create/update this Apex method for the Connectivity object
import createWorkEngagementSolutionLink from '@salesforce/apex/ISOC_ConnectivityManagerController.createWorkEngagementSolutionLink';

export default class IsocConnectivityManager extends NavigationMixin(LightningElement) {
    @api recordId;
    objectApiName = 'ISOC_Community_Centered_Connectivity__c';

    @track selectedMode = 'attach';
    submitterName;
    isSaveAndNew = false;
    @track solutionToAttachId = null;

    @wire(CurrentPageReference)
    currentPageReference;
    get recordId() {
        return this.currentPageReference?.state?.c__recordId;
    }

    // Computed properties for UI logic
    get isCreateMode() { return this.selectedMode === 'create'; }
    get isAttachMode() { return this.selectedMode === 'attach'; }
    get createButtonVariant() { return this.isCreateMode ? 'brand' : 'neutral'; }
    get attachButtonVariant() { return this.isAttachMode ? 'brand' : 'neutral'; }
    get attachButtonDisabled() { return !this.solutionToAttachId; }

    handleModeChange(event) {
        this.selectedMode = event.target.name;
    }

    handleClick(event) {
        this.submitterName = event.target.name;
    }

    handleSolutionSelection(event) {
        this.solutionToAttachId = event.detail.recordId;
    }

    handleSubmit(event) { 
        event.preventDefault(); 
        const fields = event.detail.fields; 
        // Auto-populate the lookup to Work Engagement
        fields.ISOC_Work_Engagement__c = this.recordId; 
        
        this.isSaveAndNew = (this.submitterName === 'saveandnew'); 
        this.template.querySelector('lightning-record-edit-form').submit(fields); 
    }

    async handleSuccess(event) {
        debugger;
        const newSolutionId = event.detail.id;
        this.showToast('Success', 'Connectivity Solution created.', 'success');

        try {
           
            
            if (this.isSaveAndNew) {
                this.handleResetFormFields(); 
            } else {
                this.handleResetFormFields();
                this.navigateToRecord(this.recordId);
            }
        } catch (error) {
            this.showToast('Error', 'Could not link solution to Work Engagement.', 'error');
        } finally {
            this.isSaveAndNew = false;
            this.submitterName = null;
        }
    }

    async handleAttachSave() {
        if (!this.solutionToAttachId) return;

        try {
            await createWorkEngagementSolutionLink({
                solutionId: this.solutionToAttachId,
                parentWorkEngagementId: this.recordId
            });
            this.showToast('Success', 'Solution linked successfully.', 'success');
            this.dispatchEvent(new RefreshEvent());
            this.navigateToRecord(this.recordId);
        } catch (error) {
            this.showToast('Error', error.body?.message || error.message, 'error');
        }
    }

    handleResetFormFields() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                if (field.fieldName !== 'ISOC_Work_Engagement__c') { 
                    field.reset();
                }
            });
        }
    }

    handleReset() {
        this.navigateToRecord(this.recordId);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    navigateToRecord(recordIdToNavigate) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordIdToNavigate,
                actionName: 'view'
            }
        });
    }

    handleError(event) {
        this.showToast('Error', event.detail.message, 'error');
    }
}