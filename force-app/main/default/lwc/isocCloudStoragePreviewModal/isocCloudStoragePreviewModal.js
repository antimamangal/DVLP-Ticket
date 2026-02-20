import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFileContentAsBase64 from '@salesforce/apex/ISOC_CloudStorageController.getFileContentAsBase64';
import getDownloadUrl from '@salesforce/apex/ISOC_CloudStorageController.getDownloadUrl';
import getPreviewUrl from '@salesforce/apex/ISOC_CloudStorageController.getPreviewUrl'; 

export default class IsoccloudStoragePreviewModal extends LightningElement {
    @api file = {};

    @track isLoading = true;
    @track hasError = false;
    @track errorMessage = '';
    @track previewUrl = '';
    @track textContent = ''; // For text-based files

    // --- COMPUTED PROPERTIES ---
    get showPreview() { return !this.isLoading && !this.hasError; }
    get fileExtension() { return this.file?.fileExtension?.toLowerCase() || ''; }

    get isImage() {
        const imageExtensions = ['png', 'jpg', 'jpeg', 'gif', 'bmp', 'svg'];
        return imageExtensions.includes(this.fileExtension);
    }

    get isPdf() {
        return this.fileExtension === 'pdf';
    }

    get isText() {
        const textExtensions = ['txt', 'csv', 'log', 'md', 'json', 'xml', 'html', 'css', 'js'];
        return textExtensions.includes(this.fileExtension);
    }

    get canPreview() {
        return this.isImage || this.isPdf || this.isText;
    }

    // --- LIFECYCLE HOOKS ---
    connectedCallback() {
        this.loadPreview();
    }

    async loadPreview() {
        this.isLoading = true;
        this.hasError = false;

        try {
            // This one call now handles ALL file types
            const result = await getPreviewUrl({ itemId: this.file.id });

            if (result.success) {
                // The URL is in the 'base64Data' property we reused
                this.previewUrl = result.base64Data; 
            } else {
                throw new Error(result.errorMessage);
            }
        } catch (error) {
            this.showErrorState(error.message || 'An unknown error occurred while loading the preview.');
        } finally {
            this.isLoading = false;
        }
    }

    showErrorState(message) {
        this.isLoading = false;
        this.hasError = true;
        this.errorMessage = message;
    }

    // --- EVENT HANDLERS ---
    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    async handleDownload() {

        try {

            const result = await getDownloadUrl({ itemId: this.file.id });

            if (result.success && result.downloadUrl) {

                // Create temporary link to trigger download
                const link = document.createElement('a');
                link.href = result.downloadUrl;
                link.download = this.file.name;
                link.style.display = 'none';
                document.body.appendChild(link);
                link.click();
                document.body.removeChild(link);
                this.showToast('Success', 'File download started', 'success');
            } else {
                this.showToast('Error', result.errorMessage || 'Failed to get download URL', 'error');
            }
        } catch (error) {
            this.showToast('Error', 'Failed to download file: ' + error.message, 'error');
        }
    }

    handleOpenInOneDrive() {
        if (this.file?.webUrl) {
            window.open(this.file.webUrl, '_blank');
        } else {
            this.showToast('Error', 'OneDrive URL not available', 'error');
        }
    }

    // --- MAIN LOGIC ---

    async initializePreview() {
        this.isLoading = true;

        if (!this.canPreview) {
            this.showError('Preview is not supported for this file type.');
            return;
        }

        try {
            if (this.isPdf) {
                debugger;
                // ** THE FIX **
                // For PDFs, point the iframe to our Visualforce page viewer,
                // passing the file ID as a parameter.
                this.previewUrl = '/apex/OneDrivePdfViewer?id=' + this.file.id; // The VF page has its own loading spinner
            } else {
                // For Images and Text, the existing logic works perfectly.
                const result = await getFileContentAsBase64({ itemId: this.file.id });
                if (result.success) {
                    if (this.isText) {
                        this.textContent = atob(result.base64Data);
                    } else { // isImage
                        this.previewUrl = `data:${result.mimeType};base64,${result.base64Data}`;
                    }
                } else {
                    throw new Error(result.errorMessage);
                }
            }
        } catch (error) {
            this.showError(error.message);
            this.isLoading = false;
        }
    }

    /**
     * Converts a Base64 string into a Blob object.
     */
    base64ToBlob(base64, mimeType = '') {
        const byteCharacters = atob(base64);
        const byteNumbers = new Array(byteCharacters.length);
        for (let i = 0; i < byteCharacters.length; i++) {
            byteNumbers[i] = byteCharacters.charCodeAt(i);
        }
        const byteArray = new Uint8Array(byteNumbers);
        return new Blob([byteArray], { type: mimeType });
    }

    showError(message) {
        this.hasError = true;
        this.errorMessage = message;
        this.isLoading = false;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleDelete() {
        // Dispatch a custom event with the file's details.
        // The parent component will listen for this event.
        this.dispatchEvent(new CustomEvent('filedelete', {
            detail: {
                fileId: this.file.id,
                fileName: this.file.name
            }
        }));
    }

    handleIframeLoad() {
    // Hide spinner only when the iframe fully loads
    this.isLoading = false;
}
}