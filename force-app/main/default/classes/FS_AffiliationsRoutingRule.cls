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
 * @description
 * 1. When ever Affiliation record is inserted, It will update the status field on the Affiliation based on the start date and end dates.
 * 2. when ever Affiliation record is updated, It will update FS_Is_Primary_Account__c and FS_Is_Primary_Contact__c fields based on the conditions.
 */
@SuppressWarnings('PMD.CyclomaticComplexity')
global without sharing class FS_AffiliationsRoutingRule extends Framework.Domain {
    public FS_AffiliationsRoutingRule(List<FS_Affiliation__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_AffiliationsRoutingRule(sObjectList);
        }
    }

    public override void afterInsert(){
        Framework.Log.push(FS_AffiliationsRoutingRule.class.getName(), 'afterInsert');
        if(FS_AffiliationsHelper.isInsertAffFirstTime){
            FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted((List<FS_Affiliation__c>)records);
        }
        Framework.Log.pop();
    }


    public override void beforeUpdate(Map<Id, SObject> oldRecords) {
        Framework.Log.push(FS_AffiliationsRoutingRule.class.getName(), 'afterUpdate');
        if(FS_AffiliationsHelper.isUpdateAffFirstTime){
            List<FS_Affiliation__c> recordsList = new List<FS_Affiliation__c>();

            updateAffiliationStatus((List<FS_Affiliation__c>) records);
            for(FS_Affiliation__c affiliation : (List<FS_Affiliation__c>) records){
                FS_Affiliation__c oldAffiliation = (FS_Affiliation__c) oldRecords.get(affiliation.Id);
                if((affiliation.FS_Is_Primary_Contact__c ||  affiliation.FS_Is_Primary_Account__c) &&
                        ((affiliation.FS_Status__c == FS_AffiliationsHelper.PAST_STRING
                                && affiliation.FS_End_Date__c != oldAffiliation.FS_End_Date__c && affiliation.FS_End_Date__c <= FS_AffiliationsHelper.TODAY)
                                ||
                                (affiliation.FS_Status__c == FS_AffiliationsHelper.FUTURE_STRING &&
                                        affiliation.FS_Start_Date__c != oldAffiliation.FS_Start_Date__c && affiliation.FS_Start_Date__c > FS_AffiliationsHelper.TODAY)
                        )
                        ){
                    recordsList.add(affiliation);
                }

                if(affiliation.FS_Status__c == FS_AffiliationsHelper.ACTIVE_STRING
                        && (affiliation.FS_End_Date__c == null || affiliation.FS_End_Date__c > FS_AffiliationsHelper.TODAY)
                        && affiliation.FS_Start_Date__c <= FS_AffiliationsHelper.TODAY
                        &&((affiliation.FS_Is_Primary_Contact__c != oldAffiliation.FS_Is_Primary_Contact__c
                        || affiliation.FS_Is_Primary_Account__c != oldAffiliation.FS_Is_Primary_Account__c)
                        ||
                        (((affiliation.FS_Start_Date__c != oldAffiliation.FS_Start_Date__c || affiliation.FS_End_Date__c != oldAffiliation.FS_End_Date__c)
                                && affiliation.FS_Status__c != oldAffiliation.FS_Status__c)
                                && (affiliation.FS_Is_Primary_Contact__c || affiliation.FS_Is_Primary_Account__c)
                        )
                )
                        ){
                    recordsList.add(affiliation);
                }

            }
            if(!recordsList.isEmpty()){
                FS_AffiliationsHelper.updateContactOrAccountWhenAffiliationUpdated(recordsList, oldRecords);
            }
        }

        Framework.Log.pop();
    }

    public override void beforeInsert(){
        Framework.Log.push(FS_AffiliationsRoutingRule.class.getName(), 'beforeInsert');
        updateAffiliationStatus((List<FS_Affiliation__c>) records);
        Framework.Log.pop();
    }

    private static void updateAffiliationStatus(List<FS_Affiliation__c> records){
        for(FS_Affiliation__c affiliation : records){
            if(affiliation.FS_Start_Date__c == null){
                affiliation.FS_Start_Date__c = System.today();
            }

            if(affiliation.FS_Start_Date__c <= System.today() && ( affiliation.FS_End_Date__c == null || affiliation.FS_End_Date__c > System.today())){
                affiliation.FS_Status__c = 'Active';
            }else if(affiliation.FS_Start_Date__c > System.today() && (affiliation.FS_End_Date__c == null || affiliation.FS_End_Date__c > affiliation.FS_Start_Date__c)){
                affiliation.FS_Status__c = 'Future';
            }else if(affiliation.FS_Start_Date__c <= System.today() && affiliation.FS_End_Date__c <= System.today()){
                affiliation.FS_Status__c = 'Past';
            }
        }
    }

}