import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';

// Apex method to link records via junction object
import createWorkEngagementSolutionLink from '@salesforce/apex/ISOC_IXPController.createWorkEngagementSolutionLink';

export default class IsocIXPManager extends NavigationMixin(LightningElement) {
    @api recordId; // Note: In many contexts, recordId is passed automatically if on a Record Page
    objectApiName = 'ISOC_IXP__c';

    @track selectedMode = 'attach'; // Defaults to Attach mode
    @track geographicLevel;
    @track trainingToAttachId = null;
    
    submitterName;
    isSaveAndNew = false;

    // Configuration for the Record Picker
    matchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'ISOC_Target_Audience__c' }],
    };

    // --- Wire Adapters ---

    @wire(CurrentPageReference)
    currentPageReference;

    // Get recordId from URL state if not provided via @api
    get parentRecordId() {
        return this.recordId || this.currentPageReference?.state?.c__recordId;
    }

    // --- Computed Properties for UI ---

    get isCreateMode() { return this.selectedMode === 'create'; }
    get isAttachMode() { return this.selectedMode === 'attach'; }
    get createButtonVariant() { return this.isCreateMode ? 'brand' : 'neutral'; }
    get attachButtonVariant() { return this.isAttachMode ? 'brand' : 'neutral'; }
    get attachButtonDisabled() { return !this.trainingToAttachId; }
    
    // Logic for conditional field rendering
    get showGlobal() { return this.geographicLevel === 'Global'; }
    get showRegional() { return this.geographicLevel === 'Regional'; }
    get showCountry() { return this.geographicLevel === 'Country'; }

    // --- Event Handlers ---

    handleModeChange(event) {
        this.selectedMode = event.target.name;
    }

    handleGeoLevelChange(event) {
        this.geographicLevel = event.detail.value;
    }

    handleClick(event) {
        // Captures which button (Save vs Save & New) was clicked
        this.submitterName = event.target.name;
        this.isSaveAndNew = (clickedButtonName === 'saveandnew'); 

    }
    

    // --- Form Submission Logic ---

    handleSubmit(event) { 
        event.preventDefault(); 
        const fields = event.detail.fields; 
        
        // Auto-populate the relationship field
        fields.ISOC_Work_Engagement__c = this.parentRecordId; 
        
        this.isSaveAndNew = (this.submitterName === 'saveandnew'); 
        this.template.querySelector('lightning-record-edit-form').submit(fields); 
    }

    async handleSuccess(event) {
        const newTrainingId = event.detail.id;
        this.showToast('Success', `IXP record created: ${newTrainingId}`, 'success');

        try {
            // Call Apex to create the junction link
            await createWorkEngagementSolutionLink({
                ixpId: newTrainingId,
                parentWorkEngagementId: this.parentRecordId
            });
            
            this.showToast('Link Created', 'IXP linked to Work Engagement.', 'success');
            this.dispatchEvent(new RefreshEvent());
            
            if (this.isSaveAndNew) {
                this.handleResetFormFields(); 
            } else {
                this.navigateToRecord(this.parentRecordId);
            }

        } catch (error) {
            this.showToast('Linking Error', error.body?.message || error.message, 'error');
        } finally {
            this.isSaveAndNew = false; 
            this.submitterName = null; 
        }
    }

    // --- Attach Mode Logic ---

    handleIXPSelection(event) {
        this.trainingToAttachId = event.detail.recordId;
    }

    async handleAttachSave() {
        if (!this.trainingToAttachId) return;

        try {
            await createWorkEngagementSolutionLink({
                ixpId: this.trainingToAttachId,
                parentWorkEngagementId: this.parentRecordId
            });
            
            this.showToast('Success', 'Existing IXP linked successfully.', 'success');
            this.dispatchEvent(new RefreshEvent());
            
            // Clear selection
            this.trainingToAttachId = null;
            const recordPicker = this.template.querySelector('lightning-record-picker');
            if (recordPicker) recordPicker.clearSelection();

            this.navigateToRecord(this.parentRecordId);

        } catch (error) {
            this.showToast('Error Linking IXP', error.body?.message || error.message, 'error');
        }
    }

    // --- Helper Methods ---

    handleResetFormFields() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                // Keep the parent ID intact if desired, otherwise reset all
                if (field.fieldName !== 'ISOC_Work_Engagement__c') { 
                    field.reset();
                }
            });
        }
        this.geographicLevel = null;
    }

    handleReset() {
        if (this.parentRecordId) {
            this.navigateToRecord(this.parentRecordId);
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    navigateToRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                actionName: 'view'
            }
        });
    }

    handleError(event) { 
        this.showToast('Form Error', event.detail.message, 'error'); 
    }
}