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
import {
    subscribe,
    unsubscribe,
    // APPLICATION_SCOPE,
    MessageContext,
    publish
} from 'lightning/messageService';
import tileViewChannel from '@salesforce/messageChannel/FS_TileView__c';

export default class FsTileTemplate extends LightningElement {

    @api groupId;
    // To pass scope, you must get a message context.
    @wire(MessageContext)
    messageContext;

    recordsToDisplay;

    tileViewSubscription;

    connectedCallback() {
        if (!this.tileViewSubscription) {
            this.tileViewSubscription = this.subscribeToMessageChannel();
            // const buttons = this.template.querySelectorAll("button.fs-custom-button");
            // if (buttons) {
            //     for (const i in buttons) {
            //         buttons[i].addEventListener("click", this.handleButtonClick);
            //     }
            // }
            //this.template.addEventListener("click", this.handleButtonClick)
        }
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


    handleMessage(message) {
        if (this.groupId === message.groupId && (message.action === "REFRESH_RECORDS" || message.action === "INITIALIZE")) {
            this.recordsToDisplay = message.filteredRecordList.map((value, index) => {
                return {index : index, rowData : value}
            });
        }
    }

    publishButtonClickedEvent(buttonData) {
        const payload = {
            groupId: this.groupId,
            action: "BUTTON_CLICKED",
            buttonData : buttonData
        };

        publish(this.messageContext, tileViewChannel, payload);
    }

    handleButtonClick(event) {
        //console.debug(JSON.parse(JSON.stringify(event.detail)));
    }
}