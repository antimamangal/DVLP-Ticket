import {api, LightningElement} from 'lwc';
import {ShowToastEvent} from "lightning/platformShowToastEvent";

import performTerminate from '@salesforce/apex/ISOC_MemberController.performTerminate';

export default class FsTerminate extends LightningElement {

    @api recordId;
    @api objectApiName;

    async doTerminate(event) {
        const communityGroupMemberList = event.detail;
        if (communityGroupMemberList != null && communityGroupMemberList.length !== 0) {
            try {
                await performTerminate( { communityGroupMemberWrapperList: event.detail } );
                this.dispatchEvent( new ShowToastEvent({
                    title: 'Success!',
                    message: 'The memberships have been terminated.',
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
                message: 'No membership to terminate',
                variant: 'error'
            }) );
            this.dispatchEvent(new CustomEvent('close'));
        }
    }

}