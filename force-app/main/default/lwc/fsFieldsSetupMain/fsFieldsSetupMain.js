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

import {api, LightningElement, wire} from 'lwc';
import getFields from '@salesforce/apex/FieldsSetupController.getFieldsJSON';
import setFields from '@salesforce/apex/FieldsSetupController.setFieldsJSON';
import {ShowToastEvent} from "lightning/platformShowToastEvent";
import rosterConfigChannel from '@salesforce/messageChannel/FS_RosterConfig__c'; //TODO will need to add namespace if packaged
import {publish, MessageContext, subscribe, unsubscribe} from "lightning/messageService";

export default class FsFieldsSetupMain extends LightningElement {
    DISPLAY_TYPE_TILE = "Tile";
    ACTION_NEXT_PAGE = "NEXT_PAGE";

    recordId;
    isLoaded;
    fieldsList;
    sortField;
    sortDirection;
    tileViewSettings;
    fieldNameWithAPINames;
    fieldTypes;
    nextPageLabel;
    displayType;

    orderedList; // same as fieldList, but ordered based on sort order. Needs to be a separate variable to prevent rendering issues
    currentPage = 1;
    isPage1 = true;
    isPage2 = false;
    subscription;

    @wire(MessageContext)
    messageContext;


    async connectedCallback() {
        try {
            let params = new URL(document.location).searchParams;
            this.recordId = params.get("recordId");

            if(typeof this.recordId === "undefined") {
                throw new Error("No record id specified");
            }

            const response = await getFields({rosterSettingId: this.recordId});
            this.currentPage = 1;
            this.fieldTypes = response.fieldTypes;
            let fieldWithApiNames = response.fieldNameWithAPINames.sort((field1, field2) => {
                let order = 1;
                if (field1.Label < field2.Label) {
                    order = -1;
                }
                return order;
            });

            this.fieldNameWithAPINames = fieldWithApiNames;

            if (typeof response.fieldsSetting !== "undefined") {
                const obj = JSON.parse(response.fieldsSetting);
                this.fieldsList = obj.fields;
                this.orderedList = obj.fields;
                this.sortField = obj.sortField;
                this.sortDirection = obj.sortDirection;
                this.tileViewSettings = this.isUndefinedOrNull(obj.tileView) ? {} : obj.tileView;
            }

            this.displayType = response.displayType;


            if (response.displayType === "Tile") {
                this.nextPageLabel = "Next"
            } else {
                this.nextPageLabel = "Submit";
            }

            this.subscribeToMessageChannel();

            // needs to be the last thing in this function
            // change handlers are tied to this field
            this.isLoaded = true;
        } catch (e) {
            this.toastError(e.message);
        }
    }

    disconnectedCallback() {
        this.unsubscribeToMessageChannel();
    }

    // Pass scope to the subscribe() method.
    subscribeToMessageChannel() {
        if (!this.subscription) {
            this.subscription = subscribe(
                this.messageContext,
                rosterConfigChannel,
                 async (message) => await this.handleMessage(message),
                // { scope: APPLICATION_SCOPE } not needed since we are using the active scope
            );
        }

        return this.subscription;
    }

    unsubscribeToMessageChannel() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }

    async handleMessage(message) {
        this.orderedList = message.fieldsList;
        this.sortDirection = message.sortDirection;
        this.sortField = message.sortField;
        if (message.action === this.ACTION_NEXT_PAGE) {
            await this.handleNextPage();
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

    toastSuccess(message) {
        const evt = new ShowToastEvent({
            title: "Success",
            message: message,
            variant: "success",
        });
        this.dispatchEvent(evt);
    }

    isUndefinedOrNull(obj) {
        return (typeof obj === "undefined" || obj == null);
    }

    page1() {
        return this.currentPage === 1;
    }

    page2() {
        return this.currentPage === 2;
    }

    async saveSettingsToDatabase() {

        try {

            const toStringify = {
                fields: this.orderedList,
                sortField : this.sortField,
                sortDirection : this.sortDirection
            };
            if (!this.isUndefinedOrNull(this.tileViewSettings) && this.displayType === this.DISPLAY_TYPE_TILE) {
                toStringify["tileView"] = this.tileViewSettings;
            }

            const fieldsJSON = JSON.stringify(toStringify);
            const resp = await setFields({
                rosterSettingId: this.recordId,
                fieldsJSON: fieldsJSON
            });

            // this.toastSuccess("Changes successfully saved!");
            alert("Changes successfully saved!");
        } catch (err) {
            console.error(err);
            // this.toastError(err.message);
        }

    }

    async handleNextPage(event) {
        if (this.displayType === this.DISPLAY_TYPE_TILE) {
            if (this.currentPage < 2) {
                this.isPage1 = false;
                this.isPage2 = true;
                this.currentPage++;
                return;
            } else {
                this.tileViewSettings = event.detail.tileViewSettings;
            }
        }

        await this.saveSettingsToDatabase();
        window.location.href = "/" + this.recordId;
    }
}