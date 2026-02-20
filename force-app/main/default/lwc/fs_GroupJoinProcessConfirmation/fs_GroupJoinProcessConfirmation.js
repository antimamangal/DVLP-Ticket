import { LightningElement, track, wire} from 'lwc';

import getCommunityGroup from '@salesforce/apex/FS_GroupJoinProcessController.getCommunityGroup';

import ISOC_Join_Process_Thanks_for_Interest from '@salesforce/label/c.ISOC_Join_Process_Thanks_for_Interest';
import ISOC_Join_Process_Application_Accepted from '@salesforce/label/c.ISOC_Join_Process_Application_Accepted';
import ISOC_Join_Process_Application_Pending from '@salesforce/label/c.ISOC_Join_Process_Application_Pending';
import ISOC_Join_Process_Check_Mailbox from '@salesforce/label/c.ISOC_Join_Process_Check_Mailbox';
import ISOC_Join_Process_Go_to_Member_Area from '@salesforce/label/c.ISOC_Join_Process_Go_to_Member_Area';
import ISOC_Join_Process_View_My_Profile from '@salesforce/label/c.ISOC_Join_Process_View_My_Profile';
import ISOC_Join_Process_View_Applications from '@salesforce/label/c.ISOC_Join_Process_View_Applications';

export default class FsGroupJoinProcessConfirmation extends LightningElement {

    label = {
        ISOC_Join_Process_Thanks_for_Interest,
        ISOC_Join_Process_Application_Accepted,
        ISOC_Join_Process_Go_to_Member_Area,
        ISOC_Join_Process_View_My_Profile,
        ISOC_Join_Process_View_Applications
    }

    get label_ISOC_Join_Process_Application_Pending() {
        return ISOC_Join_Process_Application_Pending.replaceAll('{Type}', this.joinProcessResult.data.CommunityGroup.Type);
    }

    get label_ISOC_Join_Process_Check_Mailbox() {
        return ISOC_Join_Process_Check_Mailbox.replaceAll('{Type}', this.joinProcessResult.data.CommunityGroup.Type);
    }

    @track chatterGroupId;
    @track fieldsMode;
    @track fieldSetOrRichTextField;

    @wire( getCommunityGroup, { communityGroupId: '$chatterGroupId', fieldsMode: '$fieldsMode', fieldSetOrRichTextField: '$fieldSetOrRichTextField' } )
    joinProcessResult;

    connectedCallback() {
        const urlParams = new URLSearchParams(window.location.search);
        this.chatterGroupId = urlParams.get('groupId');
        this.fieldsMode = urlParams.get('fieldsMode');
        this.fieldSetOrRichTextField = urlParams.get('fieldSetOrRichTextField');
    }

}