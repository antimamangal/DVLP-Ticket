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

global without sharing class FS_AccountCustomFieldsRoutingRule extends Framework.Domain {

    private static final String ACCOUNT = 'Account';
    private static final String ACTIVE = 'Active';
    private static final String PENDING = 'Pending';

    public FS_AccountCustomFieldsRoutingRule(List<OrderApi__Subscription__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_AccountCustomFieldsRoutingRule(sObjectList);
        }
    }

    public override void afterInsert() {
        Framework.Log.push(FS_AccountCustomFieldsRoutingRule.class.getName(), 'After Insert');
        updateAccountCustomFields((List<OrderApi__Subscription__c>) records, null);
        Framework.Log.pop();
    }

    public override void afterUpdate(Map<Id, SObject> oldMap) {
        Framework.Log.push(FS_AccountCustomFieldsRoutingRule.class.getName(), 'After update');
        updateAccountCustomFields((List<OrderApi__Subscription__c>) records, (Map<Id, OrderApi__Subscription__c>) oldMap);
        Framework.Log.pop();
    }


    //Account has no prior membership before
    public static void updateAccountCustomFields(List<OrderApi__Subscription__c> subscriptions, Map<Id, OrderApi__Subscription__c> oldMap) {

        Map<Id, Account> accountMapToUpdate = new Map<Id, Account>();//Accounts to update
        Set<Id> accountIds = new Set<Id>();
        Map<Id, OrderApi__Subscription__c> subscriptionIdToSubscription = new Map<Id, OrderApi__Subscription__c>();

        //Storing subscription associated accountIds into set
        for (OrderApi__Subscription__c subscription : subscriptions) {
            if (subscription.OrderApi__Entity__c == ACCOUNT) {
                subscriptionIdToSubscription.put(subscription.Id, subscription);
                accountIds.add(subscription.OrderApi__Account__c);
            }
        }

        if (!subscriptionIdToSubscription.isEmpty()) {
            Map<Id, OrderApi__Subscription__c> subscriptionsByIds = new Map<Id, OrderApi__Subscription__c>([
                    SELECT Id,
                            OrderApi__Item__r.FS_Is_Membership__c, (
                            SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,
                                    OrderApi__Is_Active__c,OrderApi__Grace_Period_End_Date__c
                            FROM OrderApi__Renewals__r
                            WHERE
                                    OrderApi__Term_Start_Date__c <= TODAY
                            ORDER BY OrderApi__Term_End_Date__c DESC
                    )
                    FROM OrderApi__Subscription__c
                    WHERE OrderApi__Item__r.FS_Is_Membership__c = TRUE AND Id IN:subscriptionIdToSubscription.keySet()
            ]);

            Map<Id, Account> accountsByIds = new Map<Id, Account> ([
                    SELECT Id,FS_Original_Join_Date__c,FS_Rejoin_Date__c,
                            FS_Active_Membership__c, FS_Active_Membership_Type__c, FS_Paid_Through_Date__c,
                            FS_Active_Membership__r.OrderApi__Grace_Period_End_Date__c,FS_Active_Membership__r.OrderApi__Status__c,
                            FS_Active_Membership__r.OrderApi__Paid_Through_Date__c
                    FROM Account
                    WHERE Id IN :accountIds
            ]);

            for (Id subscriptionId : subscriptionsByIds.keySet()) {
                if (subscriptionIdToSubscription.get(subscriptionId) != null) {
                    OrderApi__Subscription__c subscription = subscriptionIdToSubscription.get(subscriptionId);
                    Account acc = accountsByIds.get(subscription.OrderApi__Account__c);
                    if (acc != null && subscription.OrderApi__Status__c == ACTIVE) {
                        if (acc.FS_Original_Join_Date__c == null) {
                            acc.FS_Original_Join_Date__c = subscription.OrderApi__Term_Start_Date__c;
                        }

                        if (acc.FS_Original_Join_Date__c != null && acc.FS_Active_Membership__c != null &&
                                acc.FS_Active_Membership__r.OrderApi__Paid_Through_Date__c != null &&
                                acc.FS_Active_Membership__c != subscription.Id &&
                                acc.FS_Active_Membership__r.OrderApi__Status__c != ACTIVE) {
                            acc.FS_Rejoin_Date__c = subscription.OrderApi__Activated_Date__c;
                        }
                        if (subscription.OrderApi__Term_Start_Date__c <= System.today() && (acc.FS_Paid_Through_Date__c == null &&
                                (subscription.OrderApi__Grace_Period_End_Date__c >= System.today() || subscription.OrderApi__Term_End_Date__c >= System.today()))
                                || (subscription.OrderApi__Paid_Through_Date__c > acc.FS_Paid_Through_Date__c ||
                                subscription.OrderApi__Grace_Period_End_Date__c > acc.FS_Active_Membership__r.OrderApi__Grace_Period_End_Date__c)) {
                            acc.FS_Active_Membership__c = subscription.Id;
                            acc.FS_Paid_Through_Date__c = subscription.OrderApi__Paid_Through_Date__c;

                        } else if (oldMap != null && subscriptionsByIds.get(subscription.Id).OrderApi__Renewals__r != null &&
                                acc.FS_Original_Join_Date__c != null && subscriptionsByIds.get(subscription.Id).OrderApi__Renewals__r.size() > 1 &&
                                acc.FS_Active_Membership__c == subscription.Id && subscriptionsByIds.get(subscription.Id).OrderApi__Renewals__r[0] != null &&
                                subscription.OrderApi__Status__c == ACTIVE) {
                            OrderApi__Subscription__c oldSubscription = (OrderApi__Subscription__c) oldMap.get(subscription.Id);
                            OrderApi__Renewal__c currentTerm = subscriptionsByIds.get(subscription.Id).OrderApi__Renewals__r[0];
                            OrderApi__Renewal__c previousTerm = subscriptionsByIds.get(subscription.Id).OrderApi__Renewals__r[1];

                            Date termStartDate = currentTerm.OrderApi__Term_Start_Date__c.addDays(-1);      // To check old term garce period end date and new term start date when membership is in grace period

                            if (oldSubscription != null && currentTerm != null && previousTerm != null && currentTerm.OrderApi__Is_Active__c && !previousTerm.OrderApi__Is_Active__c &&
                                    previousTerm.OrderApi__Grace_Period_End_Date__c != null && currentTerm.OrderApi__Term_Start_Date__c > previousTerm.OrderApi__Grace_Period_End_Date__c &&
                                    termStartDate != previousTerm.OrderApi__Grace_Period_End_Date__c && ((oldSubscription.OrderApi__Status__c != subscription.OrderApi__Status__c &&
                                    oldSubscription.OrderApi__Status__c != ACTIVE) || (subscription.OrderApi__Renewals__c != oldSubscription.OrderApi__Renewals__c))) {
                                acc.FS_Rejoin_Date__c = currentTerm.OrderApi__Term_Start_Date__c;
                            }
                        }
                        accountMapToUpdate.put(acc.Id, acc);
                    } else if (acc != null && subscription.OrderApi__Status__c == PENDING &&
                            (acc.FS_Paid_Through_Date__c < subscription.OrderApi__Paid_Through_Date__c ||
                                    acc.FS_Active_Membership__r.OrderApi__Grace_Period_End_Date__c < subscription.OrderApi__Grace_Period_End_Date__c)) {
                        acc.FS_Paid_Through_Date__c = subscription.OrderApi__Paid_Through_Date__c;
                        accountMapToUpdate.put(acc.Id, acc);
                    }
                }
            }
        }

        if (!accountMapToUpdate.isEmpty()) {
            update accountMapToUpdate.values();
        }
    }
}