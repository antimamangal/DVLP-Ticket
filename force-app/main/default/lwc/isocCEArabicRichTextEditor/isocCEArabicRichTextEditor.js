import { LightningElement, track } from 'lwc';

export default class IsocCEArabicRichTextEditor extends LightningElement {
    @track richTextValue = '';

    handleTextChange(event) {
        this.richTextValue = event.detail.value;
    }
}