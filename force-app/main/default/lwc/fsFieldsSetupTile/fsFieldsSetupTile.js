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

import {api, LightningElement} from 'lwc';
import fsTileViewMergeFieldModal from "./fsTileViewMergeFieldModal/fsTileViewMergeFieldModal";
import {ShowToastEvent} from "lightning/platformShowToastEvent";
// import CODE_MIRROR_RESOURCE from "@salesforce/resourceUrl/FS_CodeMirror";
import {loadScript} from "lightning/platformResourceLoader";

export default class FsFieldsSetupTile extends LightningElement {
    // static renderMode = 'light';

    // gridStack;
    @api fieldTypes;
    @api fieldList;
    @api tileViewSettings;

    showHTMLEditor= false;


    savedTemplateText = "";
    fieldApiNameMap = {};

    async connectedCallback() {

        // try {
        //     await Promise.all([
        //         loadScript(this, CODE_MIRROR_RESOURCE)
        //     ]);
        // } catch (e) {
        //     console.error(e);
        //     throw e;
        // }

        // let editor = new EditorView({
        //     extensions: [basicSetup, html()],
        //     parent: this.template.querySelector(".htmlEditor"),
        //     root: this.template
        // })


        if (!this.tileViewSettings) {
           this.tileViewSettings = {
               filterFields : [],
               sortByFields : []
           };
        } else {
            this.tileViewSettings = JSON.parse(JSON.stringify(this.tileViewSettings));
            if (this.tileViewSettings.templateRichText) {
                this.savedTemplateText = this.tileViewSettings.templateRichText;
            }
        }

        if (this.isUndefinedOrNull(this.tileViewSettings.filterFields)) {
            this.tileViewSettings.filterFields = [];
        }

        if (this.isUndefinedOrNull(this.tileViewSettings.sortByFields)) {
            this.tileViewSettings.sortByFields = [];
        }

        this.tileViewSettings = JSON.parse(JSON.stringify(this.tileViewSettings));

        this.buildValidFieldsMap();
        this.removeBadValuesFromSortAndFilterFields();
    }

    focused=false;
    renderedCallback() {
        const tileTemplateSelector = this.template.querySelector(".tile-template");
        if (!this.focused && tileTemplateSelector) {
            tileTemplateSelector.focus();
        }
    }

    buildValidFieldsMap() {
        for (let i = 0; i < this.fieldList.length; i++) {
            // this.fieldApiNameSet.add(this.fieldList[i].api);
            this.fieldApiNameMap[this.fieldList[i].api] = this.fieldList[i];
        }
    }

    removeBadValuesFromSortAndFilterFields() {
        this.tileViewSettings.filterFields = this.tileViewSettings.filterFields.filter(apiName => !this.isUndefinedOrNull(this.fieldApiNameMap[apiName]));
        this.tileViewSettings.sortByFields = this.tileViewSettings.sortByFields.filter(apiName => !this.isUndefinedOrNull(this.fieldApiNameMap[apiName]));
    }

    get filterFieldSelectedOptions() {
        return this.tileViewSettings.filterFields.join(";");
    }

    get filterFieldOptions() {
        return this.fieldList
            .filter(value => {
                switch (this.fieldTypes[value.api.toLowerCase()]) {
                    case "Picklist":
                    case "Multipicklist":
                    case "Boolean":
                        return true;
                    default:
                        return false;
                }
            })
            .map(value => {
                return {
                    label : value.header,
                    value : value.api
                }
            });
    }

    get sotByFieldSelectedOptions() {
        return this.tileViewSettings.sortByFields.join(";");
    }

    get sortByFieldOptions() {
        return this.fieldList.map(value => {
            return {
                label : value.header,
                value : value.api
            }
        });
    }


    async handleCreateButton(event) {
        const result = await fsTileViewMergeFieldModal.open({
            // `label` is not included here in this example.
            // it is set on lightning-modal-header instead
            label:"Add Button",
            size: 'medium',
            description: 'Add button to text box',
            fieldList : this.fieldList,
            mode:"BUTTON"
        });

        if (result) {
            let editor = this.template.querySelector(
                '.tile-template'
            );
            editor.setRangeText(result);
        }
    }

    async handleAddField(event) {
        const result = await fsTileViewMergeFieldModal.open({
            // `label` is not included here in this example.
            // it is set on lightning-modal-header instead
            label:"Add Field",
            size: 'medium',
            description: 'Add field to text box',
            fieldList : this.fieldList,
            mode:"MERGE_FIELD"
        });

        if (result) {
            let editor = this.template.querySelector(
                '.tile-template'
            );
            editor.setRangeText(result);
        }
    }

    handleTilesPerPageChange(event) {
        const numberOfTiles = event.detail.value;
        this.tileViewSettings.numberOfTilesPerPage = numberOfTiles;
    }

    nextPage(event) {
        const inputRichText = this.template.querySelector(
            '.tile-template'
        ).value;

        if (!inputRichText) {
            // this.toastError("Template is required");
            alert("Template is required");
            return;
        }

        if(!this.template.querySelector(".number-of-tiles-per-page").reportValidity()) {
            alert("A positive number is required for number of tiles per page.");
            // this.toastError("A positive number is required for number of tiles per page.");
            return;
        }

        this.savedTemplateText = inputRichText;
        this.tileViewSettings.templateRichText = inputRichText;

        const pageEvent = new CustomEvent("page_change", {
            detail : {
                tileViewSettings : this.tileViewSettings
            }
        });

        this.dispatchEvent(pageEvent);
    }

    toastError(message) {
        const evt = new ShowToastEvent({
            title: "Error",
            message: message,
            variant: "error",
        });
        this.dispatchEvent(evt);
    }

    filterOptionsChanged(event) {
        this.tileViewSettings.filterFields = event.detail.value.split(";");
    }

    sortByOptionsChanged(event) {
        this.tileViewSettings.sortByFields = event.detail.value.split(";");
    }

    toggleHTMLEditor() {
        this.showHTMLEditor = !this.showHTMLEditor;

        const inputRichText = this.template.querySelector(
            '.tile-template'
        ).value;

        this.savedTemplateText = inputRichText;
        this.tileViewSettings.templateRichText = inputRichText;
    }

    get htmlEditorButtonText() {
        if(this.showHTMLEditor) {
            return "Switch to Rich Text Editor";
        } else {
            return "Switch to HTML Editor";
        }
    }

    isUndefinedOrNull(obj) {
        return (typeof obj === "undefined" || obj == null);
    }
}