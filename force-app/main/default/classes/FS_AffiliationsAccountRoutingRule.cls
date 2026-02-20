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
 * @description Whenever the primary contact field on account is updated, it will Create the new affiliation and making FS_Is_Primary_Contact__c as true
 *   If Account has an existing Primary Contact affiliation then making FS_Is_Primary_Contact__c to false and deactivating the affiliation,
 *   also cloning this affiliation as today as start date.
 */
global without sharing class FS_AffiliationsAccountRoutingRule extends Framework.Domain {
    public FS_AffiliationsAccountRoutingRule(List<Account> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_AffiliationsAccountRoutingRule(sObjectList);
        }
    }

    public override void afterUpdate(Map<Id, SObject> oldRecords) {
        Framework.Log.push(FS_AffiliationsAccountRoutingRule.class.getName(), 'afterUpdate');
        //We update the contact when affiliation inserted or updated, so checking two boolean variables
        if(FS_AffiliationsHelper.isInsertAffFirstTime && FS_AffiliationsHelper.isUpdateAffFirstTime){
            List<Account> accountsToBeProcessed = new List<Account>();
            Map<Id, Account> oldAccountsMap = new Map<Id, Account>();
            for(Account acc : (List<Account>) records){
                Account oldAccount = (Account)oldRecords.get(acc.Id);
                if(oldAccount != null && acc.OrderApi__Primary_Contact__c != oldAccount.OrderApi__Primary_Contact__c){
                    accountsToBeProcessed.add(acc);
                    oldAccountsMap.put(acc.Id, oldAccount);
                }
            }

            if (!accountsToBeProcessed.isEmpty()) {
                FS_AffiliationsHelper.updateOrInsertAffiliationWhenAccountUpdated(accountsToBeProcessed, oldAccountsMap);
            }
        }
        Framework.Log.pop();
    }
}