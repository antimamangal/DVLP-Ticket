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
 * @description When ever the Account field on Contact is updated, Creating the new affiliation and making FS_Is_Primary_Account__c as true
 *  and If Contact has an existing Primary Account affiliation then making FS_Is_Primary_Account__c to false and deactivating the affiliation,
 *  also cloning this affiliation as today as start date
 */
global without sharing class FS_AffiliationsContactRoutingRule extends Framework.Domain {
    public FS_AffiliationsContactRoutingRule(List<Contact> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_AffiliationsContactRoutingRule(sObjectList);
        }
    }

    public override void afterUpdate(Map<Id, SObject> oldRecords) {
        Framework.Log.push(FS_AffiliationsContactRoutingRule.class.getName(), 'afterUpdate');
        //We update the contact when affiliation inserted or updated, so checking two boolean variables
        if(FS_AffiliationsHelper.isInsertAffFirstTime && FS_AffiliationsHelper.isUpdateAffFirstTime){
            FS_AffiliationsHelper.updateOrInsertAffiliationWhenContactUpdated((List<Contact>) records, oldRecords);
        }
        Framework.Log.pop();
    }

    public override void afterInsert() {
        Framework.Log.push(FS_AffiliationsContactRoutingRule.class.getName(), 'afterInsert');
        if(FS_AffiliationsHelper.isInsertAffFirstTime){
            Map<Id, Id> conIdAccIdMap = new Map<Id, Id>();
            for(Contact con : (List<Contact>) records){
                if(con.AccountId != null){
                    conIdAccIdMap.put(con.Id, con.AccountId);
                }
            }
            if(!conIdAccIdMap.isEmpty()){
                FS_AffiliationsHelper.createInitialAffiliation(conIdAccIdMap);
            }
        }
        Framework.Log.pop();
    }
}