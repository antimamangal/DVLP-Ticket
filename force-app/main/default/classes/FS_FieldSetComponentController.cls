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
/**
 * @description Get the community Site information
 * Assume this class being called from Lightning component(FS_CustomFieldsetsComponent)
 */
public with sharing class FS_FieldSetComponentController {
    @TestVisible
    private static Id testNetworkId = null;

    @AuraEnabled
    public static SiteWrapper getCommunitySite() {

        Id networkId = Network.getNetworkId();

        if (Test.isRunningTest()) {
            networkId = testNetworkId;
        }

        SiteWrapper wrapper = new SiteWrapper();

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')) {
            if (networkId != null) {
                String query = 'SELECT Id, LTE__My_Info_Instructions__c, LTE__Profile_Contact_Fieldset_CSV__c\n' +
                        'FROM LTE__Site__c\n' +
                        'WHERE LTE__Community_ID__c = :networkId\n' +
                        'WITH SECURITY_ENFORCED\n' +
                        'LIMIT 1';

                List<SObject> relevantSites = Database.query(query);

                if (relevantSites != null && !relevantSites.isEmpty()) {
                    wrapper.contactFieldSets = (String) relevantSites[0].get('LTE__Profile_Contact_Fieldset_CSV__c');
                    wrapper.myInfoInstructions = (String) relevantSites[0].get('LTE__My_Info_Instructions__c');
                    wrapper.isBaseOrg = false;
                } else {
                    throw new AuraHandledException('No community site found for network id: ' + networkId);
                }
            } else {
                throw new AuraHandledException('Network Id is null');
            }
        } else {
            wrapper.isBaseOrg = true;
        }
        return wrapper;
    }
    @AuraEnabled
    public static Id getContactId() {
        Id currUserId = UserInfo.getUserId();
        User currContact = [
                SELECT ContactId
                FROM User
                WHERE Id = :currUserId
                WITH SECURITY_ENFORCED
        ];

        return currContact.ContactId;
    }

    public class SiteWrapper {
        @AuraEnabled
        public String myInfoInstructions { get; set; }
        @AuraEnabled
        public String contactFieldSets { get; set; }
        @AuraEnabled
        public Boolean isBaseOrg { get; set; }

        public SiteWrapper() {
            this.myInfoInstructions = myInfoInstructions;
            this.contactFieldSets = contactFieldSets;
            this.isBaseOrg = isBaseOrg;
        }
    }
}