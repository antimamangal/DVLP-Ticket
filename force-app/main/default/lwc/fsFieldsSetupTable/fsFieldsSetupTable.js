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

import {api, LightningElement, track, wire} from 'lwc';
import {loadScript} from "lightning/platformResourceLoader";
import SORTABLE_RESOURCE from "@salesforce/resourceUrl/FS_sortable_1_15_0"
import rosterConfigChannel from '@salesforce/messageChannel/FS_RosterConfig__c'; //TODO will need to add namespace if packaged
import {publish, MessageContext} from "lightning/messageService";


export default class FsFieldsSetupTable extends LightningElement {
    @wire(MessageContext)
    messageContext;

    @api recordId;
    @api isLoaded;
    @api fieldsList;
    @api fieldNameWithAPINames;
    @api fieldTypes;
    @api nextPageLabel;
    @api sortFieldSelected;
    @api sortDirectionSelected;

    @track fieldsObject;
    isOpen;
    fieldType;
    otherFieldsList;

    _fieldNameToAPIOptions; //used in picklist
    displayOrAddOptions = [
        {label : "Display", value : "Display"},
        {label : "Add", value : "Add"},
        {label : "Display/Add", value : "Display/Add"}
    ];

    sortOptions = [
        {label : "First Column (Default)", value : ""}
    ];

    sortDirections = [
        {label : "Ascending", value : "asc"},
        {label : "Descending", value : "desc"},
    ]



    sortableElement;

    async connectedCallback() {
        if (typeof this.fieldsList !== "undefined") {
            this.fieldsList = JSON.parse(JSON.stringify(this.fieldsList));
        } else {
            this.fieldsList = [];
        }

        this.updateAvailableSortOptions();

        await Promise.all([
            loadScript(this, SORTABLE_RESOURCE + "/node_modules/sortablejs/Sortable.min.js")
        ]);


        if (this.sortableElement == null) {
            const elementToSort = this.template.querySelector(".fs-sortable");
            this.sortableElement = Sortable.create(elementToSort, {
                animation: 150,
                ghostClass: 'blue-background-class'
            });
        }
    }

    editRecord(event) {
        const apiName = event.target.value;
        const thisRecord = this.fieldsList.find(element => element.api === apiName);
        this.fieldType = this.fieldTypes[thisRecord['api'].toLowerCase()];

        if (thisRecord.otherFieldsList != null && typeof thisRecord.otherFieldsList !== "undefined") {
            this.otherFieldsList = JSON.parse(thisRecord.otherFieldsList).map((value, i) => {
                    return {
                        //temporary label fields, will be deleted on save
                        id: "otherFields" + (i + 1),
                        otherFieldApiLabel: "Other Field API " + (i + 1),
                        otherLabelLabel: "Other Label " + (i + 1),
                        otherReplaceLabel: "Other Replace " + (i + 1),
                        otherHelpTextLabel: "Help Text " + (i + 1),
                        ...value
                    }
                }
            ); //JSON.parse(thisRecord.otherFieldsList);
        }

        this.fieldsObject = thisRecord;
        this.isOpen = true;
    }

    deleteRecord(event) {
        const apiName = event.target.value;

        if (confirm('Are you sure you wish to remove this? This cannot be undone')) {
            this.fieldsList = this.fieldsList.filter(value => value.api !== apiName);
            if(this.sortFieldSelected === apiName) {
                this.sortFieldSelected = "";
                this.sortDirectionSelected = "asc";
            }
        }
    }

    get fieldNameToAPIOptions() {
        if (this._fieldNameToAPIOptions == null) {
            this._fieldNameToAPIOptions = this.fieldNameWithAPINames.map(value => {
               return {
                   label : value.Label,
                   value : value.API
               }
            });
        }

        return this._fieldNameToAPIOptions;
    }

    handleApiNameSelected(event) {
        const nameSelected = event.target.value;
        if(nameSelected == null) {
            return;
        }
        this.fieldsObject.api = nameSelected;
        this.fieldType = this.fieldTypes[nameSelected.toLowerCase()];
    }

    updateEditable(event) {
        this.fieldsObject.editable = event.target.checked;
    }

    updateRequired(event) {
        this.fieldsObject.required = event.target.checked;
    }

    get picklistFieldType() {
        return this.fieldType === "Picklist";
    }

    get lookupFieldType() {
        return this.fieldType === "Lookup";
    }

    updateSearchable(event) {
        this.fieldsObject.searchable = event.target.checked;
    }

    updateNotChooseOne(event) {
        this.fieldsObject.notChooseOne = event.target.checked;
    }

    handleNumberOfOtherFields(event) {
        const noOfOtherFields = event.target.value;

        if (noOfOtherFields == null) {
            return;
        }

        const otherFieldsList = [];

        for (let i = 1; i <= noOfOtherFields; i++) {
            const otherFieldsMapping = {
                //temporary label fields, will be deleted on save
                id: "otherFields" + i,
                otherFieldApiLabel: "Other Field API " + i,
                otherLabelLabel: "Other Label " + i,
                otherReplaceLabel: "Other Replace " + i,
                otherHelpTextLabel: "Help Text " + i,

                // the fields below will be retained
                otherFieldAPI : "",
                otherLabel : "",
                otherReplace : false,
                otherHelpText : ""
            };

            otherFieldsList.push(otherFieldsMapping);
        }

        this.fieldsObject.numberOfOtherFields = noOfOtherFields;
        this.otherFieldsList = otherFieldsList;
    }

    handleUseTypeChange(event) {
        this.fieldsObject.useType = event.detail.value;
    }

    handleTextInput(event) {
        this.fieldsObject[event.target.name] = event.target.value;
    }

    handleOtherFieldsTextInput(event) {
        this.otherFieldsList[event.currentTarget.dataset.oindex][event.currentTarget.name] = event.currentTarget.value;
    }

    removeLabelsOnNumberOfOtherFieldsObject() {
        if(this.otherFieldsList != null) {
            for (let i = 0; i < this.otherFieldsList.length; i++) {
                const currObj = this.otherFieldsList[i];

                delete currObj.id;
                delete currObj.otherFieldApiLabel;
                delete currObj.otherLabelLabel;
                delete currObj.otherReplaceLabel;
                delete currObj.otherHelpTextLabel;

            }
        }
    }


    handleOtherReplaceChange(event) {
        this.template.querySelectorAll(".otherOptionsReplace")
            .forEach((value, index) => {
                if(value.checked) {
                    this.otherFieldsList[index].otherReplace = true;
                } else {
                    this.otherFieldsList[index].otherReplace = false;
                }
        });
    }

    closeModal() {
        this.fieldType = "";
        this.otherFieldsList = [];
        this.fieldsObject = {};
        this.isOpen = false;
    }

    saveModal() {
        if (this.validFieldEntry()) {
            const fieldRowToSave = this.buildFieldRowToSave();


            let editing = false;
            for (let i = 0; i < this.fieldsList.length; i++) {
                if (this.fieldsList[i].api === fieldRowToSave.api) {
                    this.fieldsList[i] = fieldRowToSave;
                    editing = true;
                    break;
                }
            }

            if (!editing) {
                this.fieldsList.push(fieldRowToSave);
            }

            this.updateAvailableSortOptions();

            this.closeModal();
        } else {
            alert("Please enter required values");
        }
    }

    validFieldEntry() {

        return (this.fieldsObject != null && this.fieldsObject.header
                                && this.fieldsObject.api
                                && this.fieldsObject.useType);
    }

    buildFieldRowToSave() {
        this.removeLabelsOnNumberOfOtherFieldsObject();

        const fieldInfoToSave = {};
        fieldInfoToSave.header = this.fieldsObject.header;
        fieldInfoToSave.api = this.fieldsObject.api;
        fieldInfoToSave.useType = this.fieldsObject.useType;
        fieldInfoToSave.helpText = this.fieldsObject.helpText;
        fieldInfoToSave.editable = !!this.fieldsObject.editable;
        fieldInfoToSave.required = !!this.fieldsObject.required;

        if(this.picklistFieldType) {
            fieldInfoToSave.searchable = !!this.fieldsObject.searchable;
            fieldInfoToSave.notChooseOne = !!this.fieldsObject.notChooseOne;
            fieldInfoToSave.specialValues = this.fieldsObject.specialValues;
            fieldInfoToSave.numberOfOtherFields = this.fieldsObject.numberOfOtherFields;
            fieldInfoToSave.otherFieldsList = JSON.stringify(this.otherFieldsList);
        } else if(this.lookupFieldType) {
            fieldInfoToSave.lookupDisplayField = this.fieldsObject.lookupDisplayField;
            fieldInfoToSave.lookupDisplayFieldTable = this.fieldsObject.lookupDisplayFieldTable;
            fieldInfoToSave.lookupFieldAPIs = this.fieldsObject.lookupFieldAPIs;
            fieldInfoToSave.lookupDelimiter = this.fieldsObject.lookupDelimiter;
            fieldInfoToSave.lookupWhereClauseAnd = this.fieldsObject.lookupWhereClauseAnd;
            fieldInfoToSave.lookupWhereClauseOr = this.fieldsObject.lookupWhereClauseOr;
            fieldInfoToSave.lookupWhereFields = this.fieldsObject.lookupWhereFields;
            fieldInfoToSave.specialValues = this.fieldsObject.specialValues;
            fieldInfoToSave.numberOfOtherFields = this.fieldsObject.numberOfOtherFields;
            fieldInfoToSave.otherFieldsList = JSON.stringify(this.otherFieldsList);
        }

        return fieldInfoToSave;
    }

    newRecord() {
        this.fieldsObject = {};
        this.isOpen = true;
    }

    updateAvailableSortOptions() {
        this.sortOptions = [this.sortOptions[0]];
        for (const i in this.fieldsList) {
            this.sortOptions.push({
               label: this.fieldsList[i].header,
               value: this.fieldsList[i].api
            });
        }
    }

    updateSortOption(event) {
        this.sortFieldSelected = event.detail.value;
    }

    updateSortDirection(event) {
        this.sortDirectionSelected = event.detail.value;
    }

    nextPage() {
        const orderedList = this.saveFieldMap();
        this.publishNextPageEvent(orderedList);
    }

    saveFieldMap() {
        const order = this.sortableElement.toArray();


        const fieldsList = this.fieldsList;
        const tempMap = {};
        for (let i = 0; i < fieldsList.length; i++) {
            tempMap[fieldsList[i].api] = fieldsList[i];
        }

        const orderedList = [];
        for (let i = 0; i < order.length; i++) {
            orderedList.push(tempMap[order[i]]);
        }

        // cannot set fieldList to orderedList, that will cause issues. Need to keep them separate.
        // this.fieldsList = orderedList;

        return orderedList;
    }

    publishNextPageEvent(orderedList) {
        const payload = {
            name : "fsFieldSetupTable",
            action: "NEXT_PAGE",
            fieldsList : orderedList,
            sortField : this.sortFieldSelected,
            sortDirection : this.sortDirectionSelected
        };

        publish(this.messageContext, rosterConfigChannel, payload);
    }
}