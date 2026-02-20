import {api, LightningElement, track, wire} from 'lwc';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getCommunityGroupMembers from '@salesforce/apex/ISOC_MemberController.getCommunityGroupMembers';

const columns = {
    'WithStartDate': [
        { label: 'Contact Name', fieldName: 'FullName', sortable: 'true' }, // TM Addition 02.27.24: sortable option
        { label: 'Term Start Date', fieldName: 'TermStartDate', type: 'date-local', sortable: 'true' },
        { label: 'Term End Date', fieldName: 'TermEndDate', type: 'date-local', sortable: 'true' },
    ],
    'WithGraceEndDate': [
        { label: 'Contact Name', fieldName: 'FullName', sortable: 'true' }, // TM Addition 02.27.24: sortable option
        { label: 'Term End Date', fieldName: 'TermEndDate', type: 'date', sortable: 'true' },
        { label: 'Term Grace End Date', fieldName: 'TermGraceEndDate', type: 'date', sortable: 'true' },
    ]
}

export default class FsDataTableQuickAction extends LightningElement {

    @api recordId;
    @api objectApiName;

    @api continueButtonName;
    @api title;
    @api message;

    @api columnVariant;
    @track columns;

    @track sortBy;
    @track sortDirection;

    @track communityGroupMembers
    @wire( getCommunityGroupMembers, { communityGroupId: '$recordId', objectApiName: '$objectApiName' } )
    getCommunityGroupMembers( {err, data} ) {
        if (data) {
            if (this.objectApiName === 'PagesApi__Community_Group_Member__c') {
                this.selectedMembers = data;
                this.doContinue();
            }
            else {
                this.communityGroupMembers = data;
                this.columns = columns[this.columnVariant];
                this.showSpinner = false;
                this.showButtons = true;
            }
        }
        else if (err) {
            this.dispatchEvent( new ShowToastEvent({
                title: 'Error!',
                message: err.body.message,
                variant: 'error'
            }) );
        }
    }

    @track showSpinner = true;
    @track showButtons = false;

    selectedMembers;

    handleMemberSelection(event) {
        this.selectedMembers = event.detail.selectedRows;
    }

    handleSorting(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData(this.sortBy, this.sortDirection);
    }

    sortData(fieldName, direction) {
        let parseData = JSON.parse(JSON.stringify(this.communityGroupMembers));
        let keyValue = (a) => {
            return a[fieldName];
        };
        let isReverse = direction === 'asc' ? 1: -1;
        parseData.sort((x, y) => {
            x = keyValue(x) ? keyValue(x) : '';
            y = keyValue(y) ? keyValue(y) : '';
            return isReverse * ((x > y) - (y > x));
        });

        this.communityGroupMembers = parseData;
    }

    doContinue() {
        this.dispatchEvent(new CustomEvent('continue', { detail: this.selectedMembers }))
    }

    @api toggleSpinnerOff() {
        this.showSpinner = false;
    }

    doClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

}