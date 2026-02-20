import {api, LightningElement, track, wire} from 'lwc';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import {NavigationMixin} from 'lightning/navigation';

import getCommunityGroup from '@salesforce/apex/FS_GroupJoinProcessController.getCommunityGroup';
import submitApplication from '@salesforce/apex/FS_GroupJoinProcessController.submitApplication';

import ISOC_Join_Process_Already_Member from '@salesforce/label/c.ISOC_Join_Process_Already_Member';
import ISOC_Join_Process_Already_Member_Button from '@salesforce/label/c.ISOC_Join_Process_Already_Member_Button';
import ISOC_Join_Process_Confirm_Join from '@salesforce/label/c.ISOC_Join_Process_Confirm_Join';
import ISOC_Join_Process_Not_Eligible from '@salesforce/label/c.ISOC_Join_Process_Not_Eligible';
import ISOC_Join_Process_Not_Eligible_Button from '@salesforce/label/c.ISOC_Join_Process_Not_Eligible_Button';
import ISOC_Join_Process_Not_Global_Member from '@salesforce/label/c.ISOC_Join_Process_Not_Global_Member';
import ISOC_Join_Process_Pending_Application from '@salesforce/label/c.ISOC_Join_Process_Pending_Application';
import ISOC_Join_Process_Pending_Application_Button from '@salesforce/label/c.ISOC_Join_Process_Pending_Application_Button';
import ISOC_Join_Process_Submit from '@salesforce/label/c.ISOC_Join_Process_Submit';
import ISOC_Join_Process_See_List_of_Being_Member from '@salesforce/label/c.ISOC_Join_Process_See_List_of_Being_Member';
import ISOC_Join_Process_Click_to_Access_Group from '@salesforce/label/c.ISOC_Join_Process_Click_to_Access_Group';
import ISOC_Join_Process_See_Application_Status from '@salesforce/label/c.ISOC_Join_Process_See_Application_Status';
import ISOC_Join_Process_Group_Limit_Exceeded_Button from '@salesforce/label/c.ISOC_Join_Process_Group_Limit_Exceeded_Button';
import ISOC_Join_Process_Group_Limit_Exceeded from '@salesforce/label/c.ISOC_Join_Process_Group_Limit_Exceeded';

export default class FsGroupJoinProcess extends NavigationMixin(LightningElement) {

    @api fieldsMode;
    @api fieldSetOrRichTextField;

    label = {
        ISOC_Join_Process_Already_Member_Button,
        ISOC_Join_Process_Confirm_Join,
        ISOC_Join_Process_Not_Eligible_Button,
        ISOC_Join_Process_Pending_Application_Button,
        ISOC_Join_Process_Submit,
        ISOC_Join_Process_See_List_of_Being_Member,
        ISOC_Join_Process_Click_to_Access_Group,
        ISOC_Join_Process_See_Application_Status,
        ISOC_Join_Process_Group_Limit_Exceeded_Button
    }

    get label_ISOC_Join_Process_Group_Limit_Exceeded() {
        return ISOC_Join_Process_Group_Limit_Exceeded.replaceAll('{Groups}', this.joinProcessResult.MaxAllowedCommunityGroupCount.toString());
    }

    get label_ISOC_Join_Process_Already_Member() {
        return ISOC_Join_Process_Already_Member.replaceAll('{Type}', this.joinProcessResult.CommunityGroup.Type);
    }

    get label_ISOC_Join_Process_Not_Eligible() {
        return ISOC_Join_Process_Not_Eligible.replaceAll('{Type}', this.joinProcessResult.CommunityGroup.Type);
    }

    get label_ISOC_Join_Process_Not_Global_Member() {
        return ISOC_Join_Process_Not_Global_Member.replaceAll('{Type}', this.joinProcessResult.CommunityGroup.Type);
    }

    get label_ISOC_Join_Process_Pending_Application() {
        return ISOC_Join_Process_Pending_Application.replaceAll('{Type}', this.joinProcessResult.CommunityGroup.Type);
    }

    get groupUrl() {
        return `/s/group/${this.joinProcessResult.CommunityGroup.ChatterGroupId}`;
    }

    @track isJoinProcessResultLoading = true;
    @track isSubmissionLoading = false;

    get isLoading() {
        return this.isJoinProcessResultLoading || this.isSubmissionLoading;
    }

    @track chatterGroupId;

    @track preventSubmit = false;

    @track joinProcessResult;
    @wire( getCommunityGroup, { communityGroupId: '$chatterGroupId', fieldsMode: '$fieldsMode', fieldSetOrRichTextField: '$fieldSetOrRichTextField' } )
    getJoinProcessResult({ error, data }) {
        if (data) {
            this.isJoinProcessResultLoading = false;
            this.joinProcessResult = data;
        }
        else if (error) {
            this.dispatchEvent(new ShowToastEvent({
                variant: 'error',
                title: 'An error occurred',
                message: error.body.message
            }));
        }
    }

    connectedCallback() {
        const urlParams = new URLSearchParams(window.location.search);
        this.chatterGroupId = urlParams.get('groupId');
    }

    get isRichTextMode() {
        return this.fieldsMode === 'Rich Text Field';
    }

    get isFieldSetMode() {
        return this.fieldsMode === 'Field Set';
    }

    get fieldSetList() {
        const fieldSet = [];
        const fieldNames = Object.keys(this.joinProcessResult.CommunityGroup.FieldSetFields);
        fieldNames.forEach( fieldName =>
            fieldSet.push({
                label: fieldName,
                value: this.joinProcessResult.CommunityGroup.FieldSetFields[fieldName]
            }));

        return fieldSet;
    }

    get doesNotMatchCountry() {
        return !this.joinProcessResult.CommunityGroup.IsMember &&
               !this.joinProcessResult.CommunityGroup.HasPendingApplication &&
               this.joinProcessResult.CommunityGroup.ResidentRequiredForJoining &&
               !this.joinProcessResult.CommunityGroup.ResidencyMatches;
    }

    get isNotGlobalMember() {
        return this.joinProcessResult.CommunityGroup.GlobalMemberRequiredForJoining &&
            !this.joinProcessResult.IsGlobalMember &&
            (
                this.joinProcessResult.CommunityGroupCount + 1 <= this.joinProcessResult.MaxAllowedCommunityGroupCount ||
                this.joinProcessResult.CommunityGroupCount == null
            )
    }

    get isTooManyGroupsMember() {
        return !this.joinProcessResult.CommunityGroup.IsMember &&
               !this.joinProcessResult.CommunityGroup.HasPendingApplication &&
            (
                this.joinProcessResult.CommunityGroupCount + 1 > this.joinProcessResult.MaxAllowedCommunityGroupCount &&
                this.joinProcessResult.CommunityGroupCount != null
            )
    }

    get canBecomeMember() {
        return !this.joinProcessResult.CommunityGroup.HasPendingApplication &&
               !this.joinProcessResult.CommunityGroup.IsMember &&
                (
                    this.joinProcessResult.CommunityGroupCount + 1 <= this.joinProcessResult.MaxAllowedCommunityGroupCount ||
                    this.joinProcessResult.CommunityGroupCount == null
                ) &&
                (
                   (
                       this.joinProcessResult.CommunityGroup.ResidencyMatches ||
                       !this.joinProcessResult.CommunityGroup.ResidentRequiredForJoining
                   ) ||
                   (
                       this.joinProcessResult.CommunityGroup.ResidentRequiredForJoining &&
                       this.joinProcessResult.CommunityGroup.ResidencyMatches
                   )
               );
    }

    onGlobalMemberChanged(event) {
        this.preventSubmit = !event.target.checked;
    }

    onSubmit() {
        if (!this.preventSubmit) {
            this.isSubmissionLoading = true;
            this.preventSubmit = true;

            submitApplication( { communityGroupId: this.chatterGroupId } )
                .then( _ => {
                    this[NavigationMixin.Navigate]({
                        type: 'comm__namedPage',
                        attributes: {
                            name: 'Join_Process_Confirmation__c',
                        },
                        state: {
                            groupId: this.chatterGroupId,
                            fieldsMode: this.fieldsMode,
                            fieldSetOrRichTextField: this.fieldSetOrRichTextField
                        }
                    });
                } )
                .catch( err => {
                    console.log(err.body.message);
                    const toastEvent = new ShowToastEvent({
                        title: 'An error occurred',
                        message: err.body.message,
                        type: 'error'
                    });
                    this.dispatchEvent(toastEvent);
                })
        }
    }
}