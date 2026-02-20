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
import tileViewChannel from '@salesforce/messageChannel/FS_TileView__c';
import {MessageContext, publish, subscribe, unsubscribe} from "lightning/messageService";

export default class FsTileViewPagination extends LightningElement {
    PAGE_BUTTON_ID_PREFIX="pageButton-";

    @api groupId;
    // To pass scope, you must get a message context.
    @wire(MessageContext)
    messageContext;

    numberOfPages;
    pageNumber = 1;
    @track pageNumberButtonList;

    tileViewSubscription;

    connectedCallback() {
        if (!this.tileViewSubscription) {
            this.tileViewSubscription = this.subscribeToMessageChannel();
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

    setupPageList() {
        if (!this.pageNumberButtonList ||this.pageNumberButtonList.length === 0) {
            for (let i = 1; i <= this.numberOfPages; i++) {
                this.pageNumberButtonList.push({
                    id: this.PAGE_BUTTON_ID_PREFIX + i,
                    label: i,
                    variant: i === this.pageNumber ? "brand" : "default"
                });
            }
        } else {
            for (let i = 0; i < this.numberOfPages; i++) {
                let currPage = i + 1;
                this.pageNumberButtonList[i]["variant"] = currPage === this.pageNumber ? "brand" : "default";
            }
        }
    }

    handleMessage(message) {
        if (this.groupId === message.groupId && (message.action === "REFRESH_RECORDS" || message.action === "INITIALIZE")) {
            this.pageNumber = message.page;
            this.numberOfPages = message.numberOfPages;
        }
        this.pageNumberButtonList = [];
        this.setupPageList();
    }

    handlePageChange(event) {
        this.pageNumber = event.target.value;
        this.setupPageList();

        const payload = {
            groupId: this.groupId,
            action: "PAGINATION_CHANGE",
            page : this.pageNumber
        };

        publish(this.messageContext, tileViewChannel, payload);
    }

}