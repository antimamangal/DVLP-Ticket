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
import getRosterDetails from '@salesforce/apex/RosterComponentController.tableCreation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import tileViewChannel from '@salesforce/messageChannel/FS_TileView__c'; //TODO will need to add namespace if packaged
import {publish, MessageContext, subscribe, unsubscribe} from "lightning/messageService";
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';


export default class FSTileViewControls extends LightningElement {


    @api rosterSettingId;
    @api groupId;
    // used to show the controls on tile view, set to false if you want a tile view with not search and filter shown
    @api showControls;
    @track rosterSetting = {};


    isLoading = true;
    fieldApiNameToField = {};

    filterFields;

    sortByFields;
    sortByFieldSelected = "";

    fullSetOfRecords;
    filteredRecords;
    recordsForTileView;
    numberOfTilesPerPage;
    numberOfPages;
    pageSelected = 1;

    @wire(MessageContext)
    messageContext;
    tileViewSubscription;

    objectApiName;
    fieldApiNameForPicklist;
    objectAndFieldApiNameForPicklist;
    recordTypeId;

    picklistOptions ={};
    picklistFilterError;

    checkBoxFilterOptions = [
        {
            label : "",
            value : ""
        },
        {
            label : "Checked",
            value : "checked"
        },
        {
            label : "Unchecked",
            value : "unchecked"
        }
    ];


    @wire(getObjectInfo, { objectApiName: '$objectApiName' })
    getObjectData({ error, data }) {
        if (data) {
            if (this.recordTypeId == null)
                this.recordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            // Handle error
            this.picklistFilterError = error;
            console.error(error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: '$objectAndFieldApiNameForPicklist' })
    getPicklistValues({ error, data }) {
        if (data) {
            // Map picklist values
            this.picklistOptions[this.objectAndFieldApiNameForPicklist] = data.values.map(plValue => {
                return {
                    label: plValue.label,
                    value: plValue.value
                };
            });
        } else if (error) {
            // Handle error
            this.picklistFilterError = error;
            console.error(error);
        }
    }

    async connectedCallback() {
        this.showControls = true;
        let params = new URL(document.location).searchParams;
        let selectedId = params.get("selectedId");
        let recordParamId = params.get("recordParamId");

        if(typeof selectedId === "undefined") {
            selectedId = null;
        }

        if(typeof recordParamId === "undefined") {
            recordParamId = null;
        }

        try {
            this.rosterSetting = await getRosterDetails({
                rosterSetting: this.rosterSettingId,
                parentId : selectedId,
                recordParamId : recordParamId
            });

            this.createFieldApiNameToFieldMap(this.rosterSetting.fieldSettings);

            await this.retrievePicklistFilterValues();

            this.filterFields = this.rosterSetting.tileViewSettings.filterFields.map(apiName => {
                return {label : this.fieldApiNameToField[apiName].header, value : apiName}
            });

            this.sortByFields = this.rosterSetting.tileViewSettings.sortByFields.map(apiName => {
                return {label : this.fieldApiNameToField[apiName].header, value : apiName}
            });

            this.sortByFields.unshift({label : this.sortByFieldSelected, value : this.sortByFieldSelected}); // No Sort

            this.sortByFieldSelected = this.rosterSetting.sortField;
            if (this.isUndefinedOrNull(this.sortByFieldSelected) || this.sortByFieldSelected === "") {
                this.sortByFieldSelected = this.rosterSetting.fieldSettings[0].fieldAPI;
            }

            if (this.rosterSetting.sortDirection === "desc") {
                this.sortAscending = false;
                this.sortIcon = "utility:arrowdown";
            }

            this.fullSetOfRecords = JSON.parse(this.rosterSetting.resultsJSON).map((value) => {
                delete value["attributes"];
                return value;
            });
            this.filteredRecords = [...this.fullSetOfRecords];
            this.numberOfTilesPerPage = this.rosterSetting.tileViewSettings.numberOfTilesPerPage;
            this.numberOfPages = Math.ceil(this.fullSetOfRecords.length / this.numberOfTilesPerPage);
            this.filterSearchResults();

            this.publishTileRecordsEvent("INITIALIZE");

            if (!this.tileViewSubscription) {
                this.tileViewSubscription = this.subscribeToMessageChannel();
            }

            this.isLoading = false;
        } catch (e) {
            console.error(e);
            this.toastError(e.message);
        }
    }

    createTileFromTemplate(rowData) {
        const template = this.rosterSetting.tileViewSettings.templateRichText;

        const fieldRegex = /\[field\](.*?)\[\/field\]/gm;
        const buttonRegex = /\[customButton\](.*?)\[\/customButton\]/gm;

        const tile = template.replace(fieldRegex, (match, p1) => {
            const mergeField = JSON.parse(p1);
            return this.generateStringBasedOnMergeField(mergeField, rowData);
        }).replace(buttonRegex, (match, p1) => {
                const mergeField = JSON.parse(p1);
                return this.generateStringBasedOnCustomButton(mergeField, rowData);
            }

        );

        return tile;
    }

    /**
     * Example object
     * {"apiName":"LastName",
     *  "displayFieldLabel":false,
     *  "displayFieldLabelOnEmpty":false,
     *  "emptyFieldText":"Example Empty Text",
     *  "displayAsImage" : false,
     *  "imageOptionsStyleSelected" : <string>
     *  }
     */
    generateStringBasedOnMergeField(mergeField, rowData) {
        let dataToReplace = rowData[mergeField.apiName];
        dataToReplace =  this.isUndefinedOrNull(dataToReplace) ? "" : dataToReplace;

        if (mergeField.displayFieldLabel) {
            dataToReplace = `${this.fieldApiNameToField[mergeField.apiName].header}: ${dataToReplace}`;
        }

        if (!mergeField.displayFieldLabelOnEmpty &&
            ( this.isUndefinedOrNull(rowData[mergeField.apiName]) || rowData[mergeField.apiName] === "")) {
            dataToReplace = "";
        }

        if ((this.isUndefinedOrNull(rowData[mergeField.apiName]) ||  rowData[mergeField.apiName] === "")
            && !this.isUndefinedOrNull(mergeField.emptyFieldText) && mergeField.emptyFieldText !== "") {
                let spacing = "";
                if (dataToReplace !== "") {
                    spacing = " ";
                }
                dataToReplace += spacing + mergeField.emptyFieldText
            }

        if (mergeField.displayAsImage) {
            if ((this.isUndefinedOrNull(rowData[mergeField.apiName]) ||  rowData[mergeField.apiName] === "")) {
                dataToReplace = "";
            } else {
                dataToReplace = "<img src=\"" + rowData[mergeField.apiName] + "\"";

                if ((this.isUndefinedOrNull(mergeField.imageOptionsStyleSelected)
                    ||  mergeField.imageOptionsStyleSelected === "")) {
                    dataToReplace += " style=\"" + mergeField.imageOptionsStyleSelected + "\""
                }

                dataToReplace += "></img>"
            }
        }
        return dataToReplace;
    }

    /**
     * Example object
     * {
     *  apiName: "LastName",
     *  buttonIsLink : true,
     *  buttonLabel: "Click Here"
     *  target : "_self",
     *  buttonVariant : "brand"
     * }
     */
    generateStringBasedOnCustomButton(mergeField, rowData) {
        let dataToReplace = rowData[mergeField.apiName];

        if (this.isUndefinedOrNull(dataToReplace) || dataToReplace === "") {
            return "";
        }

        let classString = "class=\"fs-custom-button slds-button";
        if (!this.isUndefinedOrNull(mergeField.buttonVariant)
            &&  mergeField.buttonVariant !== "" ) {
            classString += ` ${mergeField.buttonVariant}"`;
        } else {
            classString += `"`;
        }

        if (mergeField.buttonIsLink) {
            dataToReplace = `<a ${classString} href="${dataToReplace}" target="${mergeField.target}">${mergeField.buttonLabel}</a>`;
        } else {
            dataToReplace = `<button ${classString} data-content="${dataToReplace}">${mergeField.buttonLabel}</button>`;
        }
        return dataToReplace;
    }


    disconnectedCallback() {
        this.unsubscribeToMessageChannel();
    }

    // Pass scope to the subscribe() method.
    subscribeToMessageChannel() {
        if (!this.tileViewSubscription) {
            return subscribe(
                this.messageContext,
                tileViewChannel,
                (message) => this.handleMessage(message),
                // { scope: APPLICATION_SCOPE } not needed since we are using the active scope
            );
        } else {
            return this.tileViewSubscription;
        }
    }

    unsubscribeToMessageChannel() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }
    
    publishTileRecordsEvent(action = "REFRESH_RECORDS") {
        const payload = {
            groupId: this.groupId,
            action: action,
            filteredRecordList: this.recordsForTileView,
            numberOfPages : this.numberOfPages,
            page : this.pageSelected
        };

        publish(this.messageContext, tileViewChannel, payload);
    }

    handleMessage(message) {
        if (message.groupId === this.groupId) {
            switch (message.action) {
                case "PAGINATION_CHANGE":
                    this.pageSelected = message.page;
                    this.recordsForTileView =
                        this.filteredRecords
                            .slice((message.page - 1) * this.numberOfTilesPerPage,
                                    this.numberOfTilesPerPage * this.pageSelected)
                            .map(rowData => this.createTileFromTemplate(rowData));
                    this.publishTileRecordsEvent();
                    break;
                default:
                    break;
            }
        }
    }

    async retrievePicklistFilterValues() {
        this.objectApiName = this.rosterSetting.objectToDisplay;

        for (const apiName in this.fieldApiNameToField) {
            const currField = this.fieldApiNameToField[apiName];
            if (currField.fieldType === "Picklist"
                || currField.fieldType === "Multipicklist") {

                this.fieldApiNameForPicklist = apiName;
                this.objectAndFieldApiNameForPicklist = this.objectApiName + "." + apiName;

                while (!this.picklistOptions[this.objectAndFieldApiNameForPicklist] && !this.picklistFilterError) {
                    // sleep for .5 seconds
                    await new Promise((resolve, reject) => setTimeout( () => resolve(), 500));
                }

                this.selectedFilterOptions.push({
                    label: currField.header,
                    isPicklist: true,
                    apiName: apiName,
                    picklistOptions : this.picklistOptions[this.objectAndFieldApiNameForPicklist]
                });

                if(this.picklistFilterError) {
                    throw this.picklistFilterError;
                }
            } else if (currField.fieldType === "Boolean") {
                this.selectedFilterOptions.push({
                    label: currField.header,
                    isPicklist: false,
                    apiName: apiName
                });
            }
        }
    }

    /**
     * Creates a map for fieldApiName : fieldLabel
     * @param fieldSettings - an object array of the following format
     *  [{
     *   editable: true,
     *   fieldAPI: 'FirstName',
     *   fieldType: 'String',
     *   header: 'First Name',
     *   inputType: 'text',
     *   required: false,
     *   useType: "Display/Add"
     * }, ...]
     */
    createFieldApiNameToFieldMap(fieldSettings) {
        for (let i = 0; i < fieldSettings.length; i++) {
            this.fieldApiNameToField[fieldSettings[i].fieldAPI] = fieldSettings[i];
        }
    }


    toastError(message) {
        const evt = new ShowToastEvent({
            title: "Error",
            message: message,
            variant: "error",
        });
        this.dispatchEvent(evt);
    }

    searchTimeoutId = -1;
    searchTerm;
    searchLoading = false;

    handleSearchKeyUp(evt) {
        const isEnterKey = evt.keyCode === 13;
        this.searchTerm = evt.target.value;
        if (this.searchTerm) {
            this.searchTerm = this.searchTerm.toLowerCase();
        }
        if (isEnterKey) {
            this.filterSearchResults();
        } else {
            // schedule a search job
            if (this.searchTimeoutId === -1) {
                this.searchLoading = true;
                this.searchTimeoutId = setTimeout(() => this.filterSearchResults(), 500);
            }
        }
    }

    specificFieldFilters = {} // apiname to filter
    filterSearchResults() {
        clearTimeout(this.searchTimeoutId);
        this.searchTimeoutId = -1;


        this.filteredRecords = this.fullSetOfRecords.filter(currRecord => {
            let potentialMatch = false;
            for (const apiName in this.fieldApiNameToField) {
                if (apiName !== "attributes") {
                    const value = currRecord[apiName];

                    try {
                        if (this.fieldApiNameToField[apiName].fieldType === "Picklist"
                            && this.specificFieldFilters[apiName]
                            && this.specificFieldFilters[apiName].length > 0) {
                            const listOfValuesSelected = this.specificFieldFilters[apiName].split(";");

                            if (!value || !listOfValuesSelected.includes(value)) {
                                return false;
                            }

                        } else if (this.fieldApiNameToField[apiName].fieldType === "Multipicklist"
                            && this.specificFieldFilters[apiName]
                            && this.specificFieldFilters[apiName].length > 0) {
                            const listOfValuesSelected = this.specificFieldFilters[apiName].split(";");
                            if (!value) {
                                return false;
                            }

                            const valueSet = new Set(value.split(";"));

                            let found = false;
                            for (let i = 0; i < listOfValuesSelected.length; i++) {
                                if (valueSet.has(listOfValuesSelected[i])) {
                                    found = true;
                                    break;
                                }
                            }

                            if (!found) {
                                return false;
                            }
                        } else if (this.fieldApiNameToField[apiName].fieldType === "Boolean"
                            && !this.isUndefinedOrNull(this.specificFieldFilters[apiName])) {

                            if (value !== true && this.specificFieldFilters[apiName] === "checked"
                                || value !== false && this.specificFieldFilters[apiName] === "unchecked") {
                                return false;
                            }
                        }

                        if (this.searchTerm === ""
                            || typeof this.searchTerm === "undefined"
                            || this.searchTerm === null
                            || (value != null && typeof value !== "undefined" && String(value.toLowerCase()).indexOf(this.searchTerm) > -1)) {
                            potentialMatch = true;
                        }
                    } catch (err) {
                        console.error(err);
                    }
                }
            }

            return potentialMatch;
        });

        if (this.sortByFieldSelected) {
            this.sortFilteredRecords();
        }

        this.numberOfPages = Math.ceil(this.filteredRecords.length / this.numberOfTilesPerPage);
        this.recordsForTileView = this.filteredRecords
                        .slice(0,this.numberOfTilesPerPage)
                        .map(rowData => this.createTileFromTemplate(rowData));

        this.publishTileRecordsEvent()
        this.searchLoading = false;
    }

    sortAscending = true;
    sortFilteredRecords() {
        if (this.sortByFieldSelected) {
            const fieldInfo = this.rosterSetting.fieldSettings.find(field => field.fieldAPI === this.sortByFieldSelected);
            const apiName = fieldInfo.fieldAPI;

            let lowerNumber = -1;
            let upperNumber = 1;

            if (!this.sortAscending) {
                lowerNumber = 1;
                upperNumber = -1;
            }

            if (fieldInfo) {
                const genericCompareFunction = (a, b) => {
                    if (a[apiName] == null) {
                        return lowerNumber;
                    }
                    if (b[apiName] == null) {
                        return upperNumber;
                    }

                    if (a[apiName] < b[apiName]) {
                        return lowerNumber;
                    }
                    if (a[apiName] > b[apiName]) {
                        return upperNumber;
                    }
                    return 0;
                };

                let sortCompareFunction;

                switch (fieldInfo.fieldType) {
                    case "DateTime":
                    case "Date":
                        sortCompareFunction = (a, b) => {
                            if (a[apiName] == null) {
                                return lowerNumber;
                            }
                            if (b[apiName] == null) {
                                return upperNumber;
                            }
                            return genericCompareFunction(new Date(a[apiName]), new Date(b[apiName]));
                        }
                        break;
                    case "Currency":
                    case "Double":
                        sortCompareFunction = (a, b) => {
                            if (a[apiName] == null) {
                                return lowerNumber;
                            }
                            if (b[apiName] == null) {
                                return upperNumber;
                            }
                            return genericCompareFunction(parseInt(a[apiName]), parseInt(b[apiName]));
                        }
                        break;
                    default :
                        sortCompareFunction = genericCompareFunction;
                }

                this.filteredRecords.sort(sortCompareFunction);
            }
        }
    }

    selectedFilterOptions = [];
    filterOptionSelected(event) {
        if (event.detail.name) {
            this.specificFieldFilters[event.detail.name] = event.detail.value;
        } else {
            this.specificFieldFilters[event.target.name] = event.target.value;
        }
        this.filterSearchResults();
    }

    doSort(event) {
        this.sortByFieldSelected = event.detail.value
        if (event.detail.value === "") {
            this.filterSearchResults(); // reset to unsorted
        } else {
            this.sortFilteredRecords();
        }

        this.recordsForTileView = this.filteredRecords
            .slice((this.pageSelected - 1) * this.numberOfTilesPerPage,
                    this.pageSelected * this.numberOfTilesPerPage)
            .map(rowData => this.createTileFromTemplate(rowData));
        this.publishTileRecordsEvent()
    }

    sortIcon = "utility:arrowup";
    changeSortOrder() {
        this.sortAscending = !this.sortAscending;
        if (this.sortAscending) {
            this.sortIcon = "utility:arrowup";
        } else {
            this.sortIcon = "utility:arrowdown";
        }
        this.sortFilteredRecords();

        this.recordsForTileView = this.filteredRecords
            .slice(
                (this.pageSelected - 1) * this.numberOfTilesPerPage,
                this.pageSelected * this.numberOfTilesPerPage)
            .map(rowData => this.createTileFromTemplate(rowData));
        this.publishTileRecordsEvent()
    }

    isUndefinedOrNull(obj) {
        return (typeof obj === "undefined" || obj == null);
    }
}