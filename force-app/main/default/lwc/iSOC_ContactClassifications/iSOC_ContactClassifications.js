import { LightningElement, wire, api } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import PORTALUSER_FIELD from '@salesforce/schema/Contact.ISOC_Active_User__c';
import OFAC_FIELD from '@salesforce/schema/Contact.ISOC_Compliance_Screening_Status__c';
import MEMBER_FIELD from '@salesforce/schema/Contact.ISOC_Global_Member__c';
import DONOR_FIELD from '@salesforce/schema/Contact.ISOC_Individual_Donations_Lifetime__c';
import BADACTOR_FIELD from '@salesforce/schema/Contact.ISOC_Bad_Actor__c';

export default class ISOC_ContactClassifications extends LightningElement {
    member;
    donor;
    portalUser;
    OFAC;
    badActor;
    displayClassifications = false;
    @api recordId;

    @wire(getRecord, { recordId: '$recordId', fields: [PORTALUSER_FIELD, BADACTOR_FIELD, MEMBER_FIELD, DONOR_FIELD, OFAC_FIELD] })
    contactDetails({ error, data }) {
        if (error) {
            this.error = error;
        } else if (data) {
            if (data.fields.ISOC_Compliance_Screening_Status__c.value == 'Blocked') {
                this.OFAC = 'OFAC BLOCKED';
                this.displayClassifications = true;
            }
            if (data.fields.ISOC_Bad_Actor__c.value != false) {
                this.badActor = 'Bad Actor';
                this.displayClassifications = true;
            } 
            if (data.fields.ISOC_Global_Member__c.value != false) {
                this.displayClassifications = true;
                this.member = 'Member'; //  data.fields.ISOC_Global_Member__c.value;
            }
            if (data.fields.ISOC_Individual_Donations_Lifetime__c.value > 0) {
                this.displayClassifications = true;
                this.donor = 'Donor'; //  data.fields.ISOC_Global_Member__c.value;
            }
            if (data.fields.ISOC_Active_User__c.value != null) {
                this.portalUser = 'Portal User';
                this.displayClassifications = true;
            }
        }
    }
}