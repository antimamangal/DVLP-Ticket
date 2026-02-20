import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';

import { RefreshEvent } from 'lightning/refresh';
import createWorkEngagementTrainingLink from '@salesforce/apex/ISOC_TrainingManagerController.createWorkEngagementTrainingLink';

export default class IsocTrainingManager extends NavigationMixin(LightningElement) {
    @api recordId;
    objectApiName = 'ISOC_Training__c';

    @track selectedMode = 'attach';
    submitterName;
    isSaveAndNew = false;
    @track geographicLevel;
    @track trainingToAttachId = null;
    matchingInfo = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'ISOC_Training_Type__c' }],
    };

    @wire(CurrentPageReference)
    currentPageReference;
    get recordId() {
        return this.currentPageReference?.state?.c__recordId;
    }

    get isCreateMode() { return this.selectedMode === 'create'; }
    get isAttachMode() { return this.selectedMode === 'attach'; }
    get createButtonVariant() { return this.isCreateMode ? 'brand' : 'neutral'; }
    get attachButtonVariant() { return this.isAttachMode ? 'brand' : 'neutral'; }
    get attachButtonDisabled() { return !this.trainingToAttachId; }
    get showGlobal() {
        return this.geographicLevel === 'Global';
    }
    get showRegional() {
        return this.geographicLevel === 'Regional';
    }
    get showCountry() {
        return this.geographicLevel === 'Country';
    }
    get trainingFilter() {
        return {
            criteria: [],
        };
    }

    handleModeChange(event) {
        this.selectedMode = event.target.name;
    }

    handleSubmit(event) { 
        event.preventDefault(); 
        const fields = event.detail.fields; 
        fields.ISOC_Work_Engagement__c = this.recordId; 
        const clickedButtonName = this.submitterName; 
        this.isSaveAndNew = (clickedButtonName === 'saveandnew'); 
        this.template.querySelector('lightning-record-edit-form').submit(fields); 
    }
    // constructor() { super(); this.template.addEventListener('click', (event) => { if (event.target.name === 'save' || event.target.name === 'saveandnew') { this.submitterName = event.target.name; } }); }

    // async handleSuccess(event) {
    //     const newTrainingId = event.detail.id;
    //     this.showToast('Success', `Training record created: ${newTrainingId}`, 'success');

    //     try {
    //         await createWorkEngagementTrainingLink({
    //             trainingId: newTrainingId,
    //             parentWorkEngagementId: this.recordId
    //         });
    //         this.showToast('Success', 'Training linked to Work Engagement.', 'success');
    //         this.dispatchEvent(new RefreshEvent());
    //         if (this.isSaveAndNew) {
    //             this.handleResetFormFields();
    //         } else {
    //             this.navigateToRecord(this.recordId);
    //         }

    //     } catch (linkError) {
    //         this.showToast('Linking Error', `Failed to link new Training: ${linkError.body ? linkError.body.message : linkError.message}`, 'error');
    //         if (!this.isSaveAndNew) {
    //             this.navigateToRecord(this.recordId);
    //         }
    //     } finally {
    //         this.isSaveAndNew = false;
    //     }
    // }

    async handleSuccess(event) {
        const newTrainingId = event.detail.id;
        this.showToast('Success', `Training record created: ${newTrainingId}`, 'success');

        try {
            await createWorkEngagementTrainingLink({
                trainingId: newTrainingId,
                parentWorkEngagementId: this.recordId
            });
            this.showToast('Success', 'Training linked to Work Engagement.', 'success');
            this.dispatchEvent(new RefreshEvent());
            
            // This 'if' block will now work as expected
            if (this.isSaveAndNew) {
                this.handleResetFormFields(); 
            } else {
                this.navigateToRecord(this.recordId);
            }

        } catch (linkError) {
            // ... (your error handling)
        } finally {
            this.isSaveAndNew = false; 
            // Clear the submitterName in case the user submits again
            // without clicking (e.g., pressing Enter)
            this.submitterName = null; 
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
        this.submitterName = null;
        this.geographicLevel = null;
    }


    handleError(event) { this.showToast('Error creating record', event.detail.message, 'error'); }
    // handleReset() { const inputFields = this.template.querySelectorAll('lightning-input-field'); if (inputFields) { inputFields.forEach(field => { if (field.fieldName !== 'ISOC_Work_Engagement__c') { field.reset(); } }); } }
    handleReset() {
        if (this.recordId) {
            this.navigateToRecord(this.recordId);
        } else {
            this.showToast('Error', 'Record ID not found.', 'error');
        }
    }
    handleTrainingSelection(event) {
        this.trainingToAttachId = event.detail.recordId;
    }

    async handleAttachSave() {
        if (!this.trainingToAttachId) {
            this.showToast('Error', 'Please select a Training to link.', 'error'); // Updated message
            return;
        }
        try {
            await createWorkEngagementTrainingLink({
                trainingId: this.trainingToAttachId,
                parentWorkEngagementId: this.recordId
            });
            this.showToast('Success', 'Training linked successfully via junction record.', 'success'); // Updated message
            this.dispatchEvent(new RefreshEvent());
            this.trainingToAttachId = null;
            const recordPicker = this.template.querySelector('lightning-record-picker');
            if (recordPicker) {
                recordPicker.clearSelection();
            }
            this.navigateToRecord(this.recordId);

        } catch (error) {
            this.showToast('Error Linking Training', error.body ? error.body.message : error.message, 'error'); // Updated message
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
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

    handleReset() {
        if (this.recordId) {
            this.navigateToRecord(this.recordId);
        } else {
            this.showToast('Error', 'Record ID not found.', 'error');
        }
    }

    handleClick(event) {
        this.submitterName = event.target.name;
    }

    handleFormLoad(event) {
        // This handles default values when the form loads
        try {
            const fields = event.detail.records[event.detail.recordId].fields;
            const geoLevelField = fields.GDC_Geographic_Level__c;
            if (geoLevelField) {
                this.geographicLevel = geoLevelField.value;
            }
        } catch (e) {
            console.error('Error getting default Geographic Level on form load', e);
        }
    }

    // NEW Handler for the Geographic Level picklist change
    handleGeoLevelChange(event) {
        this.geographicLevel = event.detail.value;
    }
}