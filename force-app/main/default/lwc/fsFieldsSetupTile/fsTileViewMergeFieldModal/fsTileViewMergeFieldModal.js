/**
 * /*************************************************************************
 *
 * fusionSpan CONFIDENTIAL
 * __________________
 *
 *  All Rights Reserved.
 *
 * NOTICE:  All information contained herein is, and remains
 * the property of fusionSpan LLC,
 * The intellectual and technical concepts contained
 * herein are proprietary to fusionSpan
 * and may be covered by U.S. and Foreign Patents,
 * patents in process, and are protected by trade secret or copyright law.
 * Dissemination of this information or reproduction of this material
 * is strictly forbidden unless prior written permission is obtained
 * from fusionSpan.
 */


import { api } from 'lwc';
import LightningModal from 'lightning/modal';

export default class fsTileViewMergeFieldModal extends LightningModal {
    // Data is passed to api properties via .open({ options: [] })
    @api fieldList;
    @api mode; //MERGE_FIELD or BUTTON

    fieldDetailsSelected;

    fieldOptions;
    fieldDisplayOptions = [{label: "None", value : ""}, {label: "Image", value : "image"}];
    imageStyleOptions = [
        {label: "No Style", value : ""},
        {label:"Circular Image", value : "border-radius: 50%"},
        {label: "Float Left", value: "float:left"},
        {label: "Float Right", value: "float:right"},
    ];
    displayFieldLabel = false;
    displayFieldLabelOnEmpty = false;
    emptyFieldText = "";
    displayAsImage = false;
    imageOptionsStyleSelected = "";


    buttonVariants = [
        {label: "Base", value : ""},
        {label: "Neutral", value : "slds-button_neutral"},
        {label:"Brand", value : "slds-button_brand"},
        {label:"Brand Outline", value : "slds-button_outline-brand"},
        {label:"Destructive", value : "slds-button_destructive"},
        {label:"Destructive Text", value : "slds-button_text-destructive"},
        {label:"Success", value : "slds-button_success"}
    ];

    linkTargetOptions = [
        {
            label: "Self",
            value: "_self"
        },
        {
            label: "Blank",
            value: "_blank"
        }
    ];



    mergeField;
    button;
    buttonLabel;
    buttonVariantSelected = "";
    linkTargetSelected="_self";
    buttonIsLink = true;

 connectedCallback() {
     this.fieldOptions = this.fieldList.map(value => {
        return {label: value.header, value: value.api};
     });

     if (this.mode === "BUTTON") {
         this.button = true;
     } else {
         this.mergeField = true;
     }

 }

 fieldSelected(event) {
        const fieldApiName = event.detail.value;
        if (fieldApiName) {
            this.fieldDetailsSelected = this.fieldList.find((value) => {
                return value.api === fieldApiName;
            });
        } else {
            this.fieldDetailsSelected = null
        }
    }

    handleDisplayFieldLabel(event) {
        this.displayFieldLabel = !this.displayFieldLabel;
    }

    handleDisplayFieldLabelOnEmpty(event) {
        this.displayFieldLabelOnEmpty = !this.displayFieldLabelOnEmpty;
    }

    handleEmptyFieldText(event) {
        if(!event.detail.value) {
            this.emptyFieldText = "";
        } else {
            this.emptyFieldText = event.detail.value;
        }
    }

    handleFieldDisplayOption(event) {
        switch (event.detail.value) {
            case "image":
                this.displayAsImage = true;
                break;
            default:
                this.displayAsImage = false;
                break;
        }
    }

    handleImageOptionsStyleSelected(event) {
        this.imageOptionsStyleSelected = event.detail.value;
    }

    toggleButtonIsLink() {
        // this.buttonIsLink = !this.buttonIsLink;
    }

    handleButtonVariantSelected(event) {
        this.buttonVariantSelected = event.detail.value;
    }

    handleTargetOptionSelected(event) {
        this.linkTargetSelected = event.detail.value;
    }

    updateButtonLabel(event) {
        this.buttonLabel = event.detail.value;
    }

    createMergeField() {
        if (this.mergeField) {
            this.close(
                "[field]" +
                JSON.stringify({
                    apiName: this.fieldDetailsSelected.api,
                    displayFieldLabel: this.displayFieldLabel,
                    displayFieldLabelOnEmpty: this.displayFieldLabelOnEmpty,
                    emptyFieldText: this.emptyFieldText,
                    displayAsImage: this.displayAsImage,
                    imageOptionsStyleSelected: this.imageOptionsStyleSelected
                }) +
                "[/field]"
            );
        } else {
            this.close(
                "[customButton]" +
                JSON.stringify({
                    apiName: this.fieldDetailsSelected.api,
                    buttonLabel : this.buttonLabel,
                    buttonIsLink : this.buttonIsLink,
                    target : this.linkTargetSelected,
                    buttonVariant : this.buttonVariantSelected,
                }) +
                "[/customButton]"
            );
        }
    }

    cancel() {
        this.close();
    }
}