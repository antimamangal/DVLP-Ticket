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
@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc, PMD.ApexCRUDViolation, PMD.AvoidGlobalModifier')
global without sharing class FS_SalesOrderRoutingRule extends Framework.Domain {
    private static final String SUBSCRIPTION_ACTIVE_STATUS = 'Active';
    public static final String END_DATE_TYPE_NUMBER_OF_DAYS = 'Number of Days';
    public static final String END_DATE_TYPE_SPECIFIC_DATE = 'Specific Date';
    private static final Date TODAY = Date.today();

    public FS_SalesOrderRoutingRule(List<OrderApi__Sales_Order__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_SalesOrderRoutingRule(sObjectList);
        }
    }

    public override void afterUpdate(Map<Id, SObject> oldMap) {
        if(FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_SalesOrderRoutingRule.class.getName(), 'afterUpdate');
            processSalesOrders((Map<Id, OrderApi__Sales_Order__c>) oldMap);
            Framework.Log.pop();
        }
    }

    private static Savepoint sp = Database.setSavepoint();

    public static void processSalesOrders(Map<Id, OrderApi__Sales_Order__c> oldMap) {

        try {

            List<OrderApi__Sales_Order_Line__c> salesOrderLinesToCheck = [
                    SELECT Id, OrderApi__Contact__c, OrderApi__Item__r.FS_Linked_Community_Group__c,
                            OrderApi__Item__r.FS_Is_Membership__c,
                            OrderApi__Sales_Order__c,
                            OrderApi__Item__r.FS_Community_Group_Member_End_Date_Type__c,
                            OrderApi__Item__r.FS_Community_Group_Member_Number_of_Days__c,
                            OrderApi__Item__r.FS_Community_Group_Member_Specific_Date__c,
                            OrderApi__Sales_Order__r.OrderApi__Is_Posted__c
                    FROM OrderApi__Sales_Order_Line__c
                    WHERE OrderApi__Sales_Order__c IN :oldMap.keySet()
                    AND (OrderApi__Item__r.FS_Linked_Community_Group__c != NULL OR OrderApi__Item__r.FS_Is_Membership__c = TRUE)
                    AND OrderApi__Sales_Order__r.OrderApi__Is_Closed__c = TRUE
                    AND OrderApi__Sales_Order__r.OrderApi__Is_Posted__c = TRUE
                    ORDER BY OrderApi__Item__r.FS_Is_Membership__c DESC
            ];

            Set<Id> membershipSOL = new Set<Id>();
            List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
            Set<Id> contactIds = new Set<Id>();

            for (OrderApi__Sales_Order_Line__c currSOL : salesOrderLinesToCheck) {

                if (currSOL.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c
                        && !oldMap.get(currSOL.OrderApi__Sales_Order__c).OrderApi__Is_Posted__c) { // make sure this update is for new postings

                    if (currSOL.OrderApi__Item__r.FS_Is_Membership__c) {
                        membershipSOL.add(currSOL.OrderApi__Sales_Order__c);

                        // we can be sure that membershipSOL is already fully populated at this point since we order by in the soql query
                    } else if (isNumberOfDaysOrSpecificDate(currSOL.OrderApi__Item__r)
                            || !membershipSOL.contains(currSOL.OrderApi__Sales_Order__c)) {
                        salesOrderLines.add(currSOL);
                        contactIds.add(currSOL.OrderApi__Contact__c);
                    }
                }
            }

            //retrieving the contact and Subscription related info where subscription status is Active and FS_Is_Membership__c = TRUE
            List<Contact> contacts = [
                    SELECT Id, (
                            SELECT Id, OrderApi__Item__c, OrderApi__Activated_Date__c,
                                    OrderApi__Expired_Date__c
                            FROM OrderApi__Subscriptions__r
                            WHERE OrderApi__Status__c = :SUBSCRIPTION_ACTIVE_STATUS
                            AND OrderApi__Item__r.FS_Is_Membership__c = TRUE
                    )
                    FROM Contact
                    WHERE Id IN :contactIds
            ];

            Map<Id, OrderApi__Subscription__c> contactIdToMembership = new Map<Id, OrderApi__Subscription__c>();
            Map<Id, OrderApi__Renewal__c> contactIdToTerm = new Map<Id, OrderApi__Renewal__c>();
            Map<Id, OrderApi__Renewal__c> contactIdToFutureTerm = new Map<Id, OrderApi__Renewal__c>();
            for (Contact tempContact : contacts) {
                if (!tempContact.OrderApi__Subscriptions__r.isEmpty()) {
                    contactIdToMembership.put(tempContact.Id, tempContact.OrderApi__Subscriptions__r[0]);
                }
            }
            storeContactIdToTermInMap(contactIdToMembership, contactIdToTerm);
            storeContactIdToFutureTermInMap(contactIdToMembership, contactIdToFutureTerm);

            Map<Id, Map<String, Object>> contactIdToExistingCommunityGroups = new Map<Id, Map<String, Object>>();

            for (PagesApi__Community_Group_Member__c tempCommunityGroupMember : [
                    SELECT Id, PagesApi__Contact__c,
                            PagesApi__Community_Group__c
                    FROM PagesApi__Community_Group_Member__c
                    WHERE PagesApi__Contact__c IN :contacts
            ]) {
                if (contactIdToExistingCommunityGroups.containsKey(tempCommunityGroupMember.PagesApi__Contact__c)) {
                    ((Set<Id>) contactIdToExistingCommunityGroups.get(tempCommunityGroupMember.PagesApi__Contact__c).get('Ids')).add(tempCommunityGroupMember.PagesApi__Community_Group__c);
                    ((Map<Id, Id>) contactIdToExistingCommunityGroups.get(tempCommunityGroupMember.PagesApi__Contact__c).get('CGM')).put(tempCommunityGroupMember.PagesApi__Community_Group__c, tempCommunityGroupMember.Id);
                } else {
                    //Storing the Contact Id as key and map<String,object> as Values
                    //in Map Community group ids as key and Community Groupmember Id in a map as object
                    contactIdToExistingCommunityGroups.put(tempCommunityGroupMember.PagesApi__Contact__c, new Map<String, Object>{
                            'Ids' => new Set<Id>{
                                    tempCommunityGroupMember.PagesApi__Community_Group__c
                            },
                            'CGM' => new Map<Id, Id>{
                                    tempCommunityGroupMember.PagesApi__Community_Group__c => tempCommunityGroupMember.Id
                            }
                    });
                }
            }
            insertingCommunityGroupMembers(salesOrderLines, contactIdToMembership, contactIdToExistingCommunityGroups, contactIdToFutureTerm, contactIdToTerm);
        } catch (Exception e) {
            Database.rollback(sp);
            System.debug(System.LoggingLevel.ERROR, 'Exception caught');
            System.debug(System.LoggingLevel.ERROR, e.getMessage());
            System.debug(System.LoggingLevel.ERROR, e.getLineNumber());
            System.debug(System.LoggingLevel.ERROR, e.getCause());
            Framework.Log.debugException(e);
        }
    }

    public static Boolean isNumberOfDaysOrSpecificDate(OrderApi__Item__c item) {
        return item.FS_Community_Group_Member_End_Date_Type__c == END_DATE_TYPE_NUMBER_OF_DAYS
                || item.FS_Community_Group_Member_End_Date_Type__c == END_DATE_TYPE_SPECIFIC_DATE;
    }

    private static Date calculateStartDate(OrderApi__Sales_Order_Line__c salesOrderLine,
            Map<Id, OrderApi__Renewal__c> contactIdToTermMap, Date endDate) {
        Date startDate;
        if(isNumberOfDaysOrSpecificDate(salesOrderLine.OrderApi__Item__r)) {
            startDate = TODAY;
        } else {
            startDate = contactIdToTermMap.get(salesOrderLine.OrderApi__Contact__c).OrderApi__Term_Start_Date__c;
        }

        if (endDate < startDate) {
            startDate = endDate;
        }

        return startDate;
    }

    private static Date calculateGracePeriodEndDate(OrderApi__Sales_Order_Line__c salesOrderLine,
            Map<Id, OrderApi__Renewal__c> contactIdToTermMap, Date endDate) {
        Date gracePeriodEndDate;

        OrderApi__Item__c item = salesOrderLine.OrderApi__Item__r;

        if (isNumberOfDaysOrSpecificDate(item)) {
            gracePeriodEndDate = endDate;
        } else {
            gracePeriodEndDate = contactIdToTermMap.get(salesOrderLine.OrderApi__Contact__c).OrderApi__Grace_Period_End_Date__c;
        }

        return gracePeriodEndDate;

    }

    private static Date calculateEndDate(OrderApi__Sales_Order_Line__c salesOrderLine, Map<Id, OrderApi__Renewal__c> contactIdToTermMap) {
        OrderApi__Item__c item = salesOrderLine.OrderApi__Item__r;
        Date endDate;
        if (item.FS_Community_Group_Member_End_Date_Type__c == END_DATE_TYPE_NUMBER_OF_DAYS) {
            Integer numberOfDaysToAdd = item.FS_Community_Group_Member_Number_of_Days__c == null
                    || item.FS_Community_Group_Member_Number_of_Days__c < 0 ?
                    0 : Integer.valueOf(item.FS_Community_Group_Member_Number_of_Days__c);
            endDate = TODAY.addDays(numberOfDaysToAdd);
        } else if (item.FS_Community_Group_Member_End_Date_Type__c == END_DATE_TYPE_SPECIFIC_DATE) {
            endDate = item.FS_Community_Group_Member_Specific_Date__c == null ? TODAY : item.FS_Community_Group_Member_Specific_Date__c;
        } else {
            endDate = contactIdToTermMap.get(salesOrderLine.OrderApi__Contact__c).OrderApi__Term_End_Date__c;
        }

        return endDate;
    }



    private static void insertingCommunityGroupMembers(
            List<OrderApi__Sales_Order_Line__c> salesOrderLines, Map<Id, OrderApi__Subscription__c> contactIdToMembership,
            Map<Id, Map<String, Object>> contactIdToExistingCommunityGroups, Map<Id, OrderApi__Renewal__c> contactIdToFutureTerm,
            Map<Id, OrderApi__Renewal__c> contactIdToTerm) {
        Map<String, PagesApi__Community_Group_Member__c> communityGroupMembersNeedToInsert = new Map<String, PagesApi__Community_Group_Member__c>();
        List<FS_Community_Group_Member_Term__c> termsNeedToInsert = new List<FS_Community_Group_Member_Term__c>();
        Map<String, FS_Community_Group_Member_Term__c> termsNeedToInsertLater = new Map<String, FS_Community_Group_Member_Term__c>();

        try {
            for (OrderApi__Sales_Order_Line__c tempSalesOrderLine : salesOrderLines) {
                // only consider has an active membership or is a non membership type sales order
                if (contactIdToMembership.containsKey(tempSalesOrderLine.OrderApi__Contact__c) || isNumberOfDaysOrSpecificDate(tempSalesOrderLine.OrderApi__Item__r)) {
                    if (!contactIdToExistingCommunityGroups.isEmpty()
                            && ((Set<Id>) contactIdToExistingCommunityGroups.get(tempSalesOrderLine.OrderApi__Contact__c).get('Ids')).contains(tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c)) {
                        //Creating Future Term if contact has already active membership
                        if (contactIdToFutureTerm.containsKey(tempSalesOrderLine.OrderApi__Contact__c)) {

                            Date endDate = calculateEndDate(tempSalesOrderLine, contactIdToFutureTerm);
                            Date startDate = calculateStartDate(tempSalesOrderLine, contactIdToFutureTerm, endDate);
                            Date gracePeriodEndDate = calculateGracePeriodEndDate(tempSalesOrderLine, contactIdToFutureTerm, endDate);
                            Id termId = isNumberOfDaysOrSpecificDate(tempSalesOrderLine.OrderApi__Item__r) ? null
                                    : contactIdToFutureTerm.get(tempSalesOrderLine.OrderApi__Contact__c).Id;



                            termsNeedToInsert.add(new FS_Community_Group_Member_Term__c(
                                    FS_Community_Group_Member__c = ((Map<Id, Id>) contactIdToExistingCommunityGroups.get(tempSalesOrderLine.OrderApi__Contact__c).get('CGM')).get(tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c),
                                    FS_Sales_Order_Line__c = tempSalesOrderLine.Id,
                                    FS_Term__c = termId,
                                    FS_CGM_Term_Start_Date__c = startDate,
                                    FS_CGM_Term_End_Date__c = endDate,
                                    FS_CGM_Term_Grace_Period_End_Date__c = gracePeriodEndDate
                            ));
                        } else {

                            Date endDate = calculateEndDate(tempSalesOrderLine, contactIdToTerm);
                            Date startDate = calculateStartDate(tempSalesOrderLine, contactIdToTerm, endDate);
                            Date gracePeriodEndDate = calculateGracePeriodEndDate(tempSalesOrderLine, contactIdToTerm, endDate);
                            Id termId = isNumberOfDaysOrSpecificDate(tempSalesOrderLine.OrderApi__Item__r) ? null
                                    : contactIdToTerm.get(tempSalesOrderLine.OrderApi__Contact__c).Id;

                            termsNeedToInsert.add(new FS_Community_Group_Member_Term__c(
                                    FS_Community_Group_Member__c = ((Map<Id, Id>) contactIdToExistingCommunityGroups.get(tempSalesOrderLine.OrderApi__Contact__c).get('CGM')).get(tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c),
                                    FS_Sales_Order_Line__c = tempSalesOrderLine.Id,
                                    FS_Term__c = termId,
                                    FS_CGM_Term_Start_Date__c = startDate,
                                    FS_CGM_Term_End_Date__c = endDate,
                                    FS_CGM_Term_Grace_Period_End_Date__c = gracePeriodEndDate
                            ));
                        }
                    } else {

                        String status = 'Active';

                        Date endDate = calculateEndDate(tempSalesOrderLine, contactIdToTerm);
                        Date startDate = calculateStartDate(tempSalesOrderLine, contactIdToTerm, endDate);
                        Date gracePeriodEndDate = calculateGracePeriodEndDate(tempSalesOrderLine, contactIdToTerm, endDate);
                        Id termId = isNumberOfDaysOrSpecificDate(tempSalesOrderLine.OrderApi__Item__r) ? null
                                : contactIdToTerm.get(tempSalesOrderLine.OrderApi__Contact__c).Id;

                        if (startDate != null && endDate != null && (startDate > TODAY || endDate < TODAY)) {
                            if (gracePeriodEndDate == null || gracePeriodEndDate < TODAY) {
                                status = 'Deactivated';
                            }
                        }

                        communityGroupMembersNeedToInsert.put(
                                tempSalesOrderLine.OrderApi__Contact__c + '&' + tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c,
                                new PagesApi__Community_Group_Member__c(
                                        PagesApi__Contact__c = tempSalesOrderLine.OrderApi__Contact__c,
                                        PagesApi__Community_Group__c = tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c,
                                        PagesApi__Status__c = status,
                                        FS_Start_Date__c = startDate,
                                        FS_End_Date__c = endDate,
                                        FS_Grace_Period_End_Date__c = gracePeriodEndDate
                                )
                        );
                        termsNeedToInsertLater.put(
                                tempSalesOrderLine.OrderApi__Contact__c + '&' + tempSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c,
                                new FS_Community_Group_Member_Term__c(
                                        FS_Sales_Order_Line__c = tempSalesOrderLine.Id,
                                        FS_Term__c = termId,
                                        FS_CGM_Term_Start_Date__c = startDate,
                                        FS_CGM_Term_End_Date__c = endDate,
                                        FS_CGM_Term_Grace_Period_End_Date__c = gracePeriodEndDate
                                )
                        );
                    }
                }
            }
            //inserting the community group member Term records
            if (!termsNeedToInsert.isEmpty()) {
                insert termsNeedToInsert; //NO PMD
            }
            FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);
            //Inserting the community Group member records
            if (!communityGroupMembersNeedToInsert.isEmpty()) {
                insert communityGroupMembersNeedToInsert.values();
                for (String tempKey : termsNeedToInsertLater.keySet()) {
                    termsNeedToInsertLater.get(tempKey).FS_Community_Group_Member__c = communityGroupMembersNeedToInsert.get(tempKey).Id;
                }
                insert termsNeedToInsertLater.values();
            }
        } catch (Exception e) {
            Database.rollback(sp);
            System.debug(System.LoggingLevel.ERROR, 'Exception caught');
            System.debug(System.LoggingLevel.ERROR, e.getMessage());
            System.debug(System.LoggingLevel.ERROR, e.getLineNumber());
            System.debug(System.LoggingLevel.ERROR, e.getCause());
            Framework.Log.debugException(e);
        }
    }

    @SuppressWarnings('PMD.NcssMethodCount')
    private static void storeContactIdToTermInMap(Map<Id, OrderApi__Subscription__c> contactIdToMembership, Map<Id, OrderApi__Renewal__c> contactIdToTerm) {
        //Storing the Contact id and membership Term record of 1st active Subscription record in map
        for (OrderApi__Subscription__c tempSubscription : [
                SELECT Id, OrderApi__Contact__c, (
                        SELECT Id, OrderApi__Is_Active__c, OrderApi__Term_Start_Date__c,
                                OrderApi__Term_End_Date__c, OrderApi__Grace_Period_End_Date__c
                        FROM OrderApi__Renewals__r
                        WHERE OrderApi__Is_Active__c = TRUE
                        ORDER BY OrderApi__Term_End_Date__c DESC
                        LIMIT 1
                )
                FROM OrderApi__Subscription__c
                WHERE Id IN :contactIdToMembership.values()
        ]) {
            if (!tempSubscription.OrderApi__Renewals__r.isEmpty()) {
                contactIdToTerm.put(tempSubscription.OrderApi__Contact__c, tempSubscription.OrderApi__Renewals__r[0]);
            }
        }
    }
    private static void storeContactIdToFutureTermInMap(Map<Id, OrderApi__Subscription__c> contactIdToMembership, Map<Id, OrderApi__Renewal__c> contactIdToFutureTerm) {
        //Storing the Contact Id and Membership Term record of 1st DeActive subscription record in map
        for (OrderApi__Subscription__c tempSubscription : [
                SELECT Id, OrderApi__Contact__c, (
                        SELECT Id, OrderApi__Is_Active__c, OrderApi__Term_Start_Date__c,
                                OrderApi__Term_End_Date__c, OrderApi__Grace_Period_End_Date__c
                        FROM OrderApi__Renewals__r
                        WHERE OrderApi__Is_Active__c = FALSE AND OrderApi__Term_Start_Date__c > TODAY
                        ORDER BY OrderApi__Term_End_Date__c DESC
                        LIMIT 1
                )
                FROM OrderApi__Subscription__c
                WHERE Id IN :contactIdToMembership.values()
        ]) {
            if (!tempSubscription.OrderApi__Renewals__r.isEmpty()) {
                contactIdToFutureTerm.put(tempSubscription.OrderApi__Contact__c, tempSubscription.OrderApi__Renewals__r[0]);
            }
        }
    }
}