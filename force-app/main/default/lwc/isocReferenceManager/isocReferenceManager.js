import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { encodeDefaultFieldValues } from 'lightning/pageReferenceUtils';

// Field to get Work Engagement from the Research record
import RESEARCH_WORK_ENGAGEMENT_FIELD from '@salesforce/schema/ISOC_Research__c.ISOC_Work_Engagement__c';

const FIELDS = [RESEARCH_WORK_ENGAGEMENT_FIELD];

export default class IsocReferenceManager extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;

    researchId;
    workEngagementId;
    hasNavigated = false;

    @wire(CurrentPageReference)
    handlePageReference(pageRef) {
        if (pageRef) {
            this.researchId = pageRef.state?.c__recordId;
        }
    }

    @wire(getRecord, { recordId: '$researchId', fields: FIELDS })
    wiredResearch({ error, data }) {
        if (data) {
            this.workEngagementId = getFieldValue(data, RESEARCH_WORK_ENGAGEMENT_FIELD);
            this.navigateToNewReference();
        } else if (error) {
            console.error('Error loading research record details', error);
            // Navigate without work engagement if there's an error
            this.navigateToNewReference();
        }
    }

    navigateToNewReference() {
        // Prevent multiple navigations
        if (this.hasNavigated) {
            return;
        }
        this.hasNavigated = true;

        // Build default field values
        const defaultValues = {};

        if (this.researchId) {
            defaultValues.ISOC_Research__c = this.researchId;
        }

        if (this.workEngagementId) {
            defaultValues.ISOC_Associated_Work_Engagement__c = this.workEngagementId;
        }

        // Navigate to standard new record page with default values
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'ISOC_Reference__c',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: encodeDefaultFieldValues(defaultValues),
                backgroundContext: `/lightning/r/ISOC_Research__c/${this.researchId}/view`
            }
        });
    }
}