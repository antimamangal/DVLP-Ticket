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

global without sharing class FS_ContactCustomFieldsRoutingRule extends Framework.Domain {
    private static final String CONTACT_STRING = 'Contact';
    private static final String ACTIVE_STATUS_STRING = 'Active';
    private static final String PENDING_STATUS_STRING = 'Pending';

    public FS_ContactCustomFieldsRoutingRule(List<OrderApi__Subscription__c> sObjectList) {
        super(sObjectList);
    }
    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_ContactCustomFieldsRoutingRule(sObjectList);
        }
    }
    public override void afterInsert() {
        Framework.Log.push(FS_ContactCustomFieldsRoutingRule.class.getName(), 'afterInsert');
        updateContactFromSubscription((List<OrderApi__Subscription__c>) records,null);
        Framework.Log.pop();
    }
    public override void afterUpdate(Map<Id, SObject> oldRecords) {
        Framework.Log.push(FS_ContactCustomFieldsRoutingRule.class.getName(), 'afterUpdate');
        updateContactFromSubscription((List<OrderApi__Subscription__c>) records, oldRecords);
        Framework.Log.pop();
    }
    private static void updateContactFromSubscription(List<OrderApi__Subscription__c> records,Map<Id, SObject> oldRecords) {

        Map<Id, OrderApi__Subscription__c> subsRecordsToProcess = new Map<Id, OrderApi__Subscription__c>();

        Map<Id, OrderApi__Subscription__c> subscriptionIdToSubscription = new Map<Id, OrderApi__Subscription__c>();

        for (OrderApi__Subscription__c sub : records) {
            if (sub.OrderApi__Entity__c == CONTACT_STRING ) {
                subscriptionIdToSubscription.put(sub.Id, sub);
                subsRecordsToProcess.put(sub.OrderApi__Contact__c, sub);
            }
        }
        if(!subscriptionIdToSubscription.isEmpty()){
            Map<Id, OrderApi__Subscription__c> subToTermMap = new Map<Id, OrderApi__Subscription__c>([SELECT Id,
                    OrderApi__Item__r.FS_Is_Membership__c,(SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,
                    OrderApi__Is_Active__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewals__r WHERE
                    OrderApi__Term_Start_Date__c <= TODAY ORDER BY OrderApi__Term_End_Date__c DESC) FROM OrderApi__Subscription__c
            WHERE OrderApi__Item__r.FS_Is_Membership__c = TRUE AND Id IN:subscriptionIdToSubscription.keySet()]);

            Map<Id, Contact> contactsToProcess = new Map<Id, Contact> ([SELECT Id,FS_Ind_Original_Join_Date__c,FS_Individual_Rejoin_Date__c,
                    FS_Individual_Membership__c, FS_Individual_Membership_Type__c, FS_Ind_Paid_Through_Date__c,
                    FS_Individual_Membership__r.OrderApi__Grace_Period_End_Date__c,FS_Individual_Membership__r.OrderApi__Status__c,
                    FS_Individual_Membership__r.OrderApi__Paid_Through_Date__c FROM Contact WHERE Id IN :subsRecordsToProcess.keySet()]);

            Map<Id, Contact> contactsToUpdate = new Map<Id, Contact>();
            for (OrderApi__Subscription__c subscription : subscriptionIdToSubscription.values()) {
                if(subToTermMap.containsKey(subscription.Id)){
                    Contact con = contactsToProcess.get(subscription.OrderApi__Contact__c);
                    if (con != null && subscription.OrderApi__Status__c == ACTIVE_STATUS_STRING) {
                        if (con.FS_Ind_Original_Join_Date__c == null) {
                            con.FS_Ind_Original_Join_Date__c = subscription.OrderApi__Term_Start_Date__c;
                        }
                        if(con.FS_Ind_Original_Join_Date__c != null && con.FS_Individual_Membership__c != null &&
                                con.FS_Individual_Membership__r.OrderApi__Paid_Through_Date__c != null &&
                                con.FS_Individual_Membership__c != subscription.Id &&
                                con.FS_Individual_Membership__r.OrderApi__Status__c != ACTIVE_STATUS_STRING ){
                            con.FS_Individual_Rejoin_Date__c =  subscription.OrderApi__Activated_Date__c;
                        }
                        if(subscription.OrderApi__Term_Start_Date__c <= System.today() && (con.FS_Ind_Paid_Through_Date__c == null && (subscription.OrderApi__Grace_Period_End_Date__c >= System.today() || subscription.OrderApi__Term_End_Date__c >= System.today()))
                                ||(subscription.OrderApi__Paid_Through_Date__c > con.FS_Ind_Paid_Through_Date__c ||
                                subscription.OrderApi__Grace_Period_End_Date__c > con.FS_Individual_Membership__r.OrderApi__Grace_Period_End_Date__c )){
                            con.FS_Individual_Membership__c = subscription.Id;
                            con.FS_Ind_Paid_Through_Date__c = subscription.OrderApi__Paid_Through_Date__c;

                        } else if(oldRecords != null && subToTermMap.get(subscription.Id).OrderApi__Renewals__r != null &&
                                con.FS_Ind_Original_Join_Date__c != null && subToTermMap.get(subscription.Id).OrderApi__Renewals__r.size() > 1 &&
                                con.FS_Individual_Membership__c == subscription.Id && subToTermMap.get(subscription.Id).OrderApi__Renewals__r[0] != null &&
                                subscription.OrderApi__Status__c == ACTIVE_STATUS_STRING ){

                            OrderApi__Subscription__c oldSubscription = (OrderApi__Subscription__c) oldRecords.get(subscription.Id);
                            OrderApi__Renewal__c currentTerm = subToTermMap.get(subscription.Id).OrderApi__Renewals__r[0];
                            OrderApi__Renewal__c previousTerm = subToTermMap.get(subscription.Id).OrderApi__Renewals__r[1];

                            Date termStartDate = currentTerm.OrderApi__Term_Start_Date__c.addDays(-1);      // To check old term garce period end date and new term start date when membership is in grace period

                            if(oldSubscription != null && currentTerm != null && previousTerm != null && currentTerm.OrderApi__Is_Active__c && !previousTerm.OrderApi__Is_Active__c &&
                                    previousTerm.OrderApi__Grace_Period_End_Date__c != null && currentTerm.OrderApi__Term_Start_Date__c > previousTerm.OrderApi__Grace_Period_End_Date__c &&
                                    termStartDate != previousTerm.OrderApi__Grace_Period_End_Date__c && ((oldSubscription.OrderApi__Status__c != subscription.OrderApi__Status__c &&
                                    oldSubscription.OrderApi__Status__c != ACTIVE_STATUS_STRING) || (subscription.OrderApi__Renewals__c != oldSubscription.OrderApi__Renewals__c))){

                                con.FS_Individual_Rejoin_Date__c =  currentTerm.OrderApi__Term_Start_Date__c;
                            }
                        }
                        contactsToUpdate.put(con.Id, con);
                    }else if(con != null && subscription.OrderApi__Status__c == PENDING_STATUS_STRING &&
                            (con.FS_Ind_Paid_Through_Date__c < subscription.OrderApi__Paid_Through_Date__c ||
                                    con.FS_Individual_Membership__r.OrderApi__Grace_Period_End_Date__c < subscription.OrderApi__Grace_Period_End_Date__c)){
                        con.FS_Ind_Paid_Through_Date__c = subscription.OrderApi__Paid_Through_Date__c;
                        contactsToUpdate.put(con.Id, con);
                    }
                }
            }
            if(!contactsToUpdate.isEmpty()){
                update contactsToUpdate.values();
            }
        }
    }
}