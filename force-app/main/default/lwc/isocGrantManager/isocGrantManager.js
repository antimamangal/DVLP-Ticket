import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { RefreshEvent } from 'lightning/refresh';
import createWorkEngagementGrantLink
    from '@salesforce/apex/ISOC_GrantManagerController.createWorkEngagementGrantLink';

export default class IsocGrantManager extends NavigationMixin(LightningElement) {

    @track selectedMode = 'attach';      // 'attach' | 'create'
    @track grantToAttachId = null;

    @track saveAndNew = false;
    @track renderCreateForm = true;

    @wire(CurrentPageReference)
    currentPageReference;

    get recordId() {
        return this.currentPageReference?.state?.c__recordId;
    }

    // UI helpers
    get isCreateMode() { return this.selectedMode === 'create'; }
    get isAttachMode() { return this.selectedMode === 'attach'; }
    get createButtonVariant() { return this.isCreateMode ? 'brand' : 'neutral'; }
    get attachButtonVariant() { return this.isAttachMode ? 'brand' : 'neutral'; }
    get attachButtonDisabled() { return !this.grantToAttachId; }

    handleModeChange(event) {
        this.selectedMode = event.target.name;
    }

    /* ======================
       CREATE MODE
       ====================== */

    handleSubmit(event) {
        event.preventDefault();
        const fields = event.detail.fields;

        // always set parent Work Engagement
        fields.ISOC_Work_Engagement__c = this.recordId;

        this.template
            .querySelector('lightning-record-edit-form')
            .submit(fields);
    }

    handleSave() {
        this.saveAndNew = false;
        this.template.querySelector('lightning-record-edit-form').submit();
    }

    handleSaveAndNew() {
        this.saveAndNew = true;
        this.template.querySelector('lightning-record-edit-form').submit();
    }

    handleSuccess() {
        this.showToast('Success', 'Outgoing Grant created.', 'success');

        // Reset all fields EXCEPT the Work Engagement lookup
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                if (field.fieldName !== 'ISOC_Work_Engagement__c') {
                    field.reset();       // clears other fields [web:124]
                }
            });
        }

        // Ensure lookup still shows current parent
        const weField = this.template.querySelector(
            'lightning-input-field[field-name="ISOC_Work_Engagement__c"]'
        );
        if (weField) {
            weField.value = this.recordId;
        }

        if (this.saveAndNew) {
            // stay on Create tab with cleared fields
            this.renderCreateForm = false;
            setTimeout(() => {
                this.renderCreateForm = true;
            }, 0);
            this.saveAndNew = false;
        } else {
            this.navigateToRecord(this.recordId);
        }
    }

    handleError(event) {
        this.showToast('Error', event.detail.message, 'error');
    }

    handleCancel() {
        this.navigateToRecord(this.recordId);
    }

    /* ======================
       ATTACH MODE
       ====================== */

    handleGrantSelection(event) {
        this.grantToAttachId = event.detail.recordId;
    }
    handleReset() {
        this.navigateToRecord(this.recordId);
    }
    async handleAttachSave() {
        if (!this.grantToAttachId) return;

        try {
            await createWorkEngagementGrantLink({
                grantId: this.grantToAttachId,
                parentWorkEngagementId: this.recordId
            });

            this.showToast('Success', 'Grant linked successfully.', 'success');

            // reset picker for next attach
            this.grantToAttachId = null;
            const picker = this.template.querySelector('lightning-record-picker');
            if (picker && typeof picker.clearSelection === 'function') {
                picker.clearSelection();
            }

            this.dispatchEvent(new RefreshEvent());
            this.navigateToRecord(this.recordId);

        } catch (error) {
            this.showToast(
                'Error',
                error.body?.message || error.message,
                'error'
            );
        }
    }

    /* ======================
       COMMON
       ====================== */

    navigateToRecord(recordIdToNavigate) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordIdToNavigate,
                actionName: 'view'
            }
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}