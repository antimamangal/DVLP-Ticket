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
@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.ApexCRUDViolation, PMD.AvoidGlobalModifier')
global without sharing class FS_TermRoutingRule extends Framework.Domain {

    private static final String UNABLE_TO_LOCK_ROW = 'UNABLE_TO_LOCK_ROW';

    @TestVisible
    private static Boolean runDeferredJob = false;

    public FS_TermRoutingRule(List<OrderApi__Renewal__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_TermRoutingRule(sObjectList);
        }
    }
    public override void afterInsert() {
        if (FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_TermRoutingRule.class.getName(), 'afterInsert');
            createCommunityGroupTermsIfNeeded((List<OrderApi__Renewal__c>) records, false);
            Framework.Log.pop();
        }
    }
    /**
    *  retrieving related Sales Order Lines from Term records and after Processing the Sales Order Line
    *  retrieving the related Contact  Community Group members data
    * */
    public static void createCommunityGroupTermsIfNeeded(List<OrderApi__Renewal__c> termsCreated, Boolean runningFromScheduledCreator) {
        if (runDeferredJob && !runningFromScheduledCreator) { // this is only set to true in tests
            retryCreatingCGMTAtAnotherTime(termsCreated);
        } else {
            Set<Id> salesOrderIds = new Set<Id>();
            Map<String, OrderApi__Renewal__c> contactIdSalesOrderIdToTerm = new Map<String, OrderApi__Renewal__c>();

            Set<Id> contactIds = new Set<Id>();
            Set<Id> communityGroupIds = new Set<Id>();

            Map<Id, OrderApi__Renewal__c> salesOrderLineToTerm = new Map<Id, OrderApi__Renewal__c>();
            Set<Id> itemIds = new Set<Id>();
            for (OrderApi__Renewal__c currTerm : termsCreated) {
                itemIds.add(currTerm.OrderApi__Item__c);
            }
            Map<Id, OrderApi__Item__c> itemIdsWithMembershipTrueToItemObj = new Map<Id, OrderApi__Item__c>();
            for (OrderApi__Item__c item : [SELECT Id FROM OrderApi__Item__c WHERE FS_Is_Membership__c = TRUE AND Id IN:itemIds]) {
                itemIdsWithMembershipTrueToItemObj.put(item.Id, item);
            }
            for (OrderApi__Renewal__c currTerm : termsCreated) {
                if (itemIdsWithMembershipTrueToItemObj.containsKey(currTerm.OrderApi__Item__c)) {
                    contactIds.add(currTerm.OrderApi__Contact__c);
                    salesOrderIds.add(currTerm.OrderApi__Sales_Order__c);
                    contactIdSalesOrderIdToTerm.put(String.valueOf(currTerm.OrderApi__Contact__c) + '' +
                            String.valueOf(currTerm.OrderApi__Sales_Order__c),
                            currTerm);
                    salesOrderLineToTerm.put(currTerm.OrderApi__Sales_Order_Line__c, currTerm);
                }
            }
            List<OrderApi__Sales_Order_Line__c> relevantSalesOrderLines
                    = [
                    SELECT Id, OrderApi__Item__r.FS_Linked_Community_Group__c,
                            OrderApi__Contact__c, OrderApi__Sales_Order__c, OrderApi__Item_Class__c,
                            OrderApi__Item_Class__r.Name
                    FROM OrderApi__Sales_Order_Line__c
                    WHERE
                    OrderApi__Sales_Order__c IN :salesOrderIds
                    AND OrderApi__Sales_Order__r.OrderApi__Is_Closed__c = TRUE
                    AND OrderApi__Sales_Order__r.OrderApi__Is_Posted__c = TRUE
                    AND OrderApi__Item__r.FS_Linked_Community_Group__c != NULL
                    AND OrderApi__Item__r.FS_Community_Group_Member_End_Date_Type__c != :FS_SalesOrderRoutingRule.END_DATE_TYPE_NUMBER_OF_DAYS
                    AND OrderApi__Item__r.FS_Community_Group_Member_End_Date_Type__c != :FS_SalesOrderRoutingRule.END_DATE_TYPE_SPECIFIC_DATE
            ];

            // need list of community group members
            for (OrderApi__Sales_Order_Line__c currSalesOrderLine : relevantSalesOrderLines) {
                communityGroupIds.add(currSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c);

            }

            Map<String, PagesApi__Community_Group_Member__c> contactIdToCGIdToCGM =
                    new Map<String, PagesApi__Community_Group_Member__c>();

            List<PagesApi__Community_Group_Member__c> relevantCommunityGroupMembers = [
                    SELECT Id, PagesApi__Contact__c, PagesApi__Community_Group__c,FS_Start_Date__c
                    FROM PagesApi__Community_Group_Member__c
                    WHERE PagesApi__Contact__c IN :contactIds AND PagesApi__Community_Group__c IN :communityGroupIds
            ];


            for (PagesApi__Community_Group_Member__c currCGM : relevantCommunityGroupMembers) {
                contactIdToCGIdToCGM.put(String.valueOf(currCGM.PagesApi__Contact__c) + '' + String.valueOf(currCGM.PagesApi__Community_Group__c), currCGM);
            }

            List<CommunityGroupWrapper> communityGroupWrapperList = new List<CommunityGroupWrapper>();

            for (OrderApi__Sales_Order_Line__c currSalesOrderLine : relevantSalesOrderLines) {
                String contactIdSalesOrderIdToTermKey = String.valueOf(currSalesOrderLine.OrderApi__Contact__c) + ''
                        + String.valueOf(currSalesOrderLine.OrderApi__Sales_Order__c);
                OrderApi__Renewal__c relevantTerm = contactIdSalesOrderIdToTerm.get(contactIdSalesOrderIdToTermKey);
                // we should only look at the sales order lines that are also associated to terms. This if statement does this
                if (relevantTerm != null) {

                    String groupMemberKey = String.valueOf(currSalesOrderLine.OrderApi__Contact__c) + ''
                            + String.valueOf(currSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c);

                    PagesApi__Community_Group_Member__c groupMember = contactIdToCGIdToCGM.get(groupMemberKey);
                    communityGroupWrapperList.add(new CommunityGroupWrapper(relevantTerm, groupMember, currSalesOrderLine, currSalesOrderLine.OrderApi__Item__r.FS_Linked_Community_Group__c));
                }

            }

            if (communityGroupWrapperList.size() > 0) {
                Savepoint sp = Database.setSavepoint();
                // Creating Community Group member record
                try {

                    List<PagesApi__Community_Group_Member__c> groupMembersToUpsert = new List<PagesApi__Community_Group_Member__c>();
                    for (CommunityGroupWrapper currWrapper : communityGroupWrapperList) {
                        groupMembersToUpsert.add(currWrapper.buildCommunityGroupMember());
                    }
                    FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);
                    upsert groupMembersToUpsert; //NO PMD
                    // Creating Community Group member Term record
                    List<FS_Community_Group_Member_Term__c> communityTermsToInsert = new List<FS_Community_Group_Member_Term__c>();
                    for (CommunityGroupWrapper currWrapper : communityGroupWrapperList) {
                        communityTermsToInsert.add(currWrapper.createCommunityTerm());
                    }
                    insert communityTermsToInsert; //NO PMD


                    if(runningFromScheduledCreator) {
                        List<OrderApi__Renewal__c> termsToUpdate = new List<OrderApi__Renewal__c>();
                        for (OrderApi__Renewal__c currTerm : termsCreated) {
                            termsToUpdate.add(new OrderApi__Renewal__c(Id = currTerm.Id, FS_Retry_Creating_CGMT__c = null));
                        }
                        update termsToUpdate;
                    }

                } catch (Exception e) {
                    System.debug(System.LoggingLevel.ERROR, 'Exception caught');
                    System.debug(System.LoggingLevel.ERROR, e.getMessage());
                    System.debug(System.LoggingLevel.ERROR, e.getStackTraceString());
                    System.debug(System.LoggingLevel.ERROR, e.getLineNumber());
                    System.debug(System.LoggingLevel.ERROR, e.getCause());


                    Database.rollback(sp);
                    Framework.Log.debugException(e);

                    if (e.getMessage().contains(UNABLE_TO_LOCK_ROW)) {
                        retryCreatingCGMTAtAnotherTime(termsCreated);
                    } else {
                        Framework.Log.debugException(e);
                    }
                }
            }
        }
    }

    private static void retryCreatingCGMTAtAnotherTime(List<OrderApi__Renewal__c> termsCreated) {
        List<OrderApi__Renewal__c> termsToUpdate = new List<OrderApi__Renewal__c>();
        for(OrderApi__Renewal__c currTerm : termsCreated) {
            Integer retryCount = 0;
            if (currTerm.FS_Retry_Creating_CGMT__c != null) {
                retryCount = Integer.valueOf(currTerm.FS_Retry_Creating_CGMT__c) +  1;
            }

            termsToUpdate.add(new OrderApi__Renewal__c(Id = currTerm.Id, FS_Retry_Creating_CGMT__c = retryCount));

        }

        try {
            update termsToUpdate;
            FS_CGMTScheduledCreator.scheduledRetryJob();
        } catch (Exception e) {
            System.debug(System.LoggingLevel.ERROR, 'Exception caught');
            System.debug(System.LoggingLevel.ERROR, e.getMessage());
            System.debug(System.LoggingLevel.ERROR, e.getStackTraceString());
            Framework.Log.debugException(e);
        }
    }

    //Wrapper class to insert/update Community group member and its Term record
    public class CommunityGroupWrapper {
        public OrderApi__Renewal__c term;
        public PagesApi__Community_Group_Member__c communityGroupMember;
        public OrderApi__Sales_Order_Line__c salesOrderLine;
        public String communityGroupId;


        public CommunityGroupWrapper(OrderApi__Renewal__c term, PagesApi__Community_Group_Member__c communityGroupMember,
                OrderApi__Sales_Order_Line__c salesOrderLine, String communityGroupId) {
            this.term = term;
            this.communityGroupMember = communityGroupMember;
            this.salesOrderLine = salesOrderLine;
            this.communityGroupId = communityGroupId;
        }

        public PagesApi__Community_Group_Member__c buildCommunityGroupMember() {
            // if this community group member needs to be inserted
            if (communityGroupMember == null) {

                communityGroupMember = new PagesApi__Community_Group_Member__c (
                        FS_Start_Date__c = term.OrderApi__Term_Start_Date__c,
                        FS_End_Date__c = term.OrderApi__Term_End_Date__c,
                        FS_Grace_Period_End_Date__c = term.OrderApi__Grace_Period_End_Date__c,
                        PagesApi__Contact__c = term.OrderApi__Contact__c,
                        FS_Paid_Through_Date__c = term.OrderApi__Term_End_Date__c,
                        PagesApi__Community_Group__c = communityGroupId,
                        FS_Original_Join_Date__c = term.OrderApi__Term_Start_Date__c
                );
            } else {
                if (communityGroupMember.FS_Start_Date__c == null) {
                    communityGroupMember.FS_Start_Date__c = term.OrderApi__Term_Start_Date__c;
                }
            }

            return communityGroupMember;
        }

        public FS_Community_Group_Member_Term__c createCommunityTerm() {
//            if (communityGroupMember == null || communityGroupMember.Id == null) {
//                 throw new NullPointerException('communityGroupMember must be set. ' +
//                 'Be sure to call buildCommuntyGroupMember and insert/update ' +
//                  'those records before calling this one');
//            }
            FS_Community_Group_Member_Term__c communityTerm;
            if (salesOrderLine != null) {
                communityTerm = new FS_Community_Group_Member_Term__c(
                        FS_CGM_Term_Start_Date__c = term.OrderApi__Term_Start_Date__c,
                        FS_CGM_Term_End_Date__c = term.OrderApi__Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c = term.OrderApi__Grace_Period_End_Date__c,
                        FS_Community_Group_Member__c = communityGroupMember.Id,
                        FS_Term__c = term.Id,
                        FS_Sales_Order_Line__c = salesOrderLine.Id
                );
            } else {
                communityTerm = new FS_Community_Group_Member_Term__c(
                        FS_CGM_Term_Start_Date__c = term.OrderApi__Term_Start_Date__c,
                        FS_CGM_Term_End_Date__c = term.OrderApi__Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c = term.OrderApi__Grace_Period_End_Date__c,
                        FS_Community_Group_Member__c = communityGroupMember.Id,
                        FS_Term__c = term.Id
                );
            }
            return communityTerm;
        }

    }


}