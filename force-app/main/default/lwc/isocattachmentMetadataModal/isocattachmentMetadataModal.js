import { LightningElement, api, track } from 'lwc';
import createAttachmentRecords from '@salesforce/apex/ISOC_CloudStorageController.createAttachmentRecords';

export default class IsocattachmentMetadataModal extends LightningElement {
    @api recordId;
    @api uploadedFiles = [];
    @api attachmentTypeOptions = [];

    @track files = [];
    isLoading = false;

    connectedCallback() {
        this.files = JSON.parse(JSON.stringify(this.uploadedFiles)).map(file => ({
            ...file,
            selectedType: null
        }));
    }

    get isSaveDisabled() {
        if (this.isLoading) return true;
        return this.files.some(file => !file.selectedType);
    }

    handleTypeChange(event) {
        const fileId = event.target.dataset.id;
        const selectedType = event.detail.value;

        const file = this.files.find(f => f.id === fileId);
        if (file) {
            file.selectedType = selectedType;
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    async handleSave() {
        this.isLoading = true;

        const attachmentsToCreate = this.files.map(file => {
            return {
                parentRecordId: this.recordId,
                fileName: file.name,
                fileUrl: file.webUrl, 
                attachmentType: file.selectedType,
                oneDriveItemId: file.id
            };
        });

        try {
            debugger;
            console.log('attachments '+JSON.stringify(attachmentsToCreate));
            await createAttachmentRecords({ attachments: attachmentsToCreate });
            this.dispatchEvent(new CustomEvent('save'));
        } catch (error) {
            console.error('Error saving attachments:', error);
            const event = new ShowToastEvent({
                title: 'Error Saving Records',
                message: error.body ? error.body.message : error.message,
                variant: 'error'
            });
            this.dispatchEvent(event);
        } finally {
            this.isLoading = false;
        }
    }
}