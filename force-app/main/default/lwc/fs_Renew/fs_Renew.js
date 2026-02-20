import { api, LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import performRenew from '@salesforce/apex/ISOC_MemberController.performRenew';

export default class FsRenew extends LightningElement {

    @api recordId;
    @api objectApiName;

    async doRenew(event) {
        const communityGroupMemberList = event.detail;
        if (communityGroupMemberList != null && communityGroupMemberList.length !== 0) {
            try {
                await performRenew( { communityGroupMemberWrapperList: event.detail } );
                this.dispatchEvent( new ShowToastEvent({
                    title: 'Success!',
                    message: 'The memberships have been renewed.',
                    variant: 'success'
                }) );
            } catch (err) {
                console.error(JSON.stringify(err.body));
                this.dispatchEvent( new ShowToastEvent({
                    title: 'Error!',
                    message: err.body.message,
                    variant: 'error'
                }) );
            } finally {
                this.dispatchEvent(new CustomEvent('close'));
            }
        }
        else {
            this.dispatchEvent( new ShowToastEvent({
                title: 'Error!',
                message: 'No membership to renew',
                variant: 'error'
            }) );
            this.dispatchEvent(new CustomEvent('close'));
        }
    }
}