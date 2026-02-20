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
 * @description Routing rule responsible for creating Sales Orders for Opportunities when a defined stage is reached.
 */
global without sharing class FS_CreateSOForOpportunityRoutingRule extends Framework.Domain {

    private static final String OPPORTUNITY_STAGE_SETTING = 'CreateSalesOrderOpStage';
    private static final String USE_OPPORTUNITY_PRICE_SETTING = 'UseOpportunityPrice';
    private static final String OPPORTUNITY_STAGE;
    private static final Boolean USE_OPPORTUNITY_PRICE;
    private static Set<Id> processedOpportunityIds = new Set<Id>();

    private static List<FS_Constants__mdt> settings = [
            SELECT MasterLabel, FS_Text_Value__c, FS_Checkbox_Value__c
            FROM FS_Constants__mdt
            WHERE MasterLabel = :OPPORTUNITY_STAGE_SETTING OR MasterLabel = :USE_OPPORTUNITY_PRICE_SETTING];

    static {
        if (Test.isRunningTest()) {
            OPPORTUNITY_STAGE = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
            USE_OPPORTUNITY_PRICE = FS_SalesCloudFonTestUtils.useOpportunityPrice;
        } else {
            for (FS_Constants__mdt setting : settings) {
                if (setting.MasterLabel == OPPORTUNITY_STAGE_SETTING) {
                    OPPORTUNITY_STAGE = setting.FS_Text_Value__c;
                } else if (setting.MasterLabel == USE_OPPORTUNITY_PRICE_SETTING) {
                    USE_OPPORTUNITY_PRICE = setting.FS_Checkbox_Value__c;
                }
            }
        }
    }

    /**
     * @param sObjectList
     */
    public FS_CreateSOForOpportunityRoutingRule(List<Opportunity> sObjectList) {
        super(sObjectList);
    }

    /**
     * @description Constructor
     */
    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_CreateSOForOpportunityRoutingRule(sObjectList);
        }
    }

    /**
     * @description before update method - drives all functionality
     *
     * @param existingRecords
     */
    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        //if custom metadata is not set, do nothing
        if (OPPORTUNITY_STAGE != null) {
            Map<Id, List<OpportunityLineItem>> opportunityToOppLineItemMap = getOpportunityToOppLineItemMap(existingRecords.keySet());
            Map<Id, Id> primaryContactMap = getPrimaryContactMap(existingRecords.keySet());
            Map<Id, Id> productToItemMap = getProductToItemMap(opportunityToOppLineItemMap);
            List<Opportunity> opportunitiesToBeProcessed = getOpportunitiesToBeProcessed((List<Opportunity>) records,
                    (Map<Id, Opportunity>) existingRecords, opportunityToOppLineItemMap, primaryContactMap);
            Map<Id, OrderApi__Sales_Order__c> oppIdToSalesOrderToBeInsertedMap =
                    createSalesOrders(opportunitiesToBeProcessed, primaryContactMap);

            if (!oppIdToSalesOrderToBeInsertedMap.values().isEmpty()) {
                insert oppIdToSalesOrderToBeInsertedMap.values();

                List<OrderApi__Sales_Order_Line__c> salesOrderLinesToBeInserted = createSalesOrderLines(opportunitiesToBeProcessed,
                        oppIdToSalesOrderToBeInsertedMap, opportunityToOppLineItemMap, productToItemMap);
                SObjectAccessDecision securityDecision = Security.stripInaccessible(
                        AccessType.CREATABLE, salesOrderLinesToBeInserted);
                insert securityDecision.getRecords();

                update markSalesOrdersClosedAndPending(oppIdToSalesOrderToBeInsertedMap.values());

                updateLinkedSalesOrderOnOpportunity(oppIdToSalesOrderToBeInsertedMap);
            }

        }
    }

    /**
     * @description
     *
     * @param opportunityIds
     *
     * @return map of OpportunityId => [OpportunityLineItems]
     */
    @TestVisible
    private Map<Id, List<OpportunityLineItem>> getOpportunityToOppLineItemMap(Set<Id> opportunityIds) {
        Map<Id, List<OpportunityLineItem>> opportunityLineItemMap = new Map<Id, List<OpportunityLineItem>>();
        List<OpportunityLineItem> allOpportunityLineItems = [
                SELECT Id, OpportunityId, Product2Id, Quantity, UnitPrice
                FROM OpportunityLineItem
                WHERE OpportunityId IN :opportunityIds AND Product2Id != NULL
                WITH SECURITY_ENFORCED
        ];

        for (OpportunityLineItem item : allOpportunityLineItems) {
            List<OpportunityLineItem> opportunityLineItems = opportunityLineItemMap.get(item.OpportunityId);
            if (opportunityLineItems == null) {
                opportunityLineItems = new List<OpportunityLineItem>();
                opportunityLineItemMap.put(item.OpportunityId, opportunityLineItems);
            }
            opportunityLineItems.add(item);
        }

        return opportunityLineItemMap;
    }

    /**
     * @description
     *
     * @param opportunityIds
     *
     * @return map of OpportunityId => Id of Primary Contact
     */
    @TestVisible
    private Map<Id, Id> getPrimaryContactMap(Set<Id> opportunityIds) {
        Map<Id, Id> primaryContactMap = new Map<Id, Id>();
        List<OpportunityContactRole> allContactRoles = [
                SELECT Id, OpportunityId, IsPrimary, ContactId
                FROM OpportunityContactRole
                WHERE OpportunityId IN :opportunityIds AND IsPrimary = TRUE
                WITH SECURITY_ENFORCED
        ];

        for (OpportunityContactRole role : allContactRoles) {
            primaryContactMap.put(role.OpportunityId, role.ContactId);
        }

        return primaryContactMap;
    }

    /**
     * @description
     *
     * @param opportunities
     * @param existingOpportunities
     * @param opportunityToOppLineItemMap
     * @param primaryContactMap
     *
     * @return list of Opportunities that match criteria to be processed
     */
    @TestVisible
    private List<Opportunity> getOpportunitiesToBeProcessed(List<Opportunity> opportunities,
            Map<Id, Opportunity> existingOpportunities, Map<Id, List<OpportunityLineItem>> opportunityToOppLineItemMap,
            Map<Id, Id> primaryContactMap) {
        List<Opportunity> opportunitiesToBeProcessed = new List<Opportunity>();

        //get opportunities that match criteria
        for (Opportunity opportunity : opportunities) {
            if (!processedOpportunityIds.contains(opportunity.Id)
                    && opportunity.StageName == OPPORTUNITY_STAGE
                    && opportunity.FS_Linked_Sales_Order__c == null
                    && existingOpportunities.get(opportunity.Id).StageName != OPPORTUNITY_STAGE
                    && opportunity.AccountId != null
                    && opportunityToOppLineItemMap.get(opportunity.Id) != null
                    && primaryContactMap.get(opportunity.Id) != null) {
                opportunitiesToBeProcessed.add(opportunity);
                processedOpportunityIds.add(opportunity.Id);
            }
        }

        return opportunitiesToBeProcessed;
    }

    /**
     * @description
     *
     * @param opportunities
     * @param primaryContactMap
     *
     * @return map of Opportunity Id => Sales Order to be inserted
     */
    @TestVisible
    private Map<Id, OrderApi__Sales_Order__c> createSalesOrders(List<Opportunity> opportunities, Map<Id, Id> primaryContactMap) {
        Map<Id, OrderApi__Sales_Order__c> salesOrdersMap = new Map<Id, OrderApi__Sales_Order__c>();

        for (Opportunity opportunity : Opportunities) {
            OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c();
            salesOrder.OrderApi__Account__c = opportunity.AccountId;
            salesOrder.OrderApi__Contact__c = primaryContactMap.get(opportunity.Id);
            salesOrder.OrderApi__Posting_Entity__c = 'Receipt';
            salesOrder.FS_Linked_Opportunity__c = opportunity.Id;
            salesOrdersMap.put(opportunity.Id, salesOrder);
        }

        return salesOrdersMap;
    }

    /**
     * @description
     *
     * @param opportunities
     * @param oppIdToSalesOrdersToBeInsertedMap
     * @param opportunityLineItemMap
     * @param productIdToItemMap
     *
     * @return list of Sales Order Lines to be inserted
     */
    @TestVisible
    private List<OrderApi__Sales_Order_Line__c> createSalesOrderLines(List<Opportunity> opportunities,
            Map<Id, OrderApi__Sales_Order__c> oppIdToSalesOrdersToBeInsertedMap,
            Map<Id, List<OpportunityLineItem>> opportunityLineItemMap, Map<Id, Id> productIdToItemMap) {
        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();

        for (Opportunity opportunity : opportunities) {
            for (OpportunityLineItem lineItem : opportunityLineItemMap.get(opportunity.Id)) {
                OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c();
                salesOrderLine.OrderApi__Sales_Order__c = oppIdToSalesOrdersToBeInsertedMap.get(opportunity.Id).Id;
                salesOrderLine.OrderApi__Item__c = productIdToItemMap.get(lineItem.Product2Id);
                salesOrderLine.OrderApi__Quantity__c = lineItem.Quantity;
                if (USE_OPPORTUNITY_PRICE != null && USE_OPPORTUNITY_PRICE) {
                    salesOrderLine.OrderApi__Price_Override__c = true;
                    salesOrderLine.OrderApi__Sale_Price__c = lineItem.UnitPrice;
                }
                salesOrderLines.add(salesOrderLine);
            }
        }

        return salesOrderLines;
    }

    /**
     * @description
     *
     * @param opportunityToOppLineItemMap
     *
     * @return map of Product2 Id => Product2's first related Item Id
     */
    @TestVisible
    private Map<Id, Id> getProductToItemMap(Map<Id, List<OpportunityLineItem>> opportunityToOppLineItemMap) {
        Map<Id, Id> productToItemMap = new Map<Id, Id>();
        Set<Id> productIdSet = new Set<Id>();

        for (List<OpportunityLineItem> opportunityList : opportunityToOppLineItemMap.values()) {
            for (OpportunityLineItem opportunityLineItem : opportunityList) {
                productIdSet.add(opportunityLineItem.Product2Id);
            }
        }

        List<Product2> products = [SELECT Id, (SELECT Id FROM Items__r) FROM Product2 WHERE Id IN :productIdSet WITH SECURITY_ENFORCED];

        for (Product2 product2 : products) {
            if (!product2.Items__r.isEmpty()) {
                productToItemMap.put(product2.Id, product2.Items__r[0].Id);
            }
        }

        return productToItemMap;
    }

    /**
     * @description
     *
     * @param salesOrders
     *
     * @return list of Sales Orders to be updated marked closed and posted
     */
    @TestVisible
    private List<OrderApi__Sales_Order__c> markSalesOrdersClosedAndPending (List<OrderApi__Sales_Order__c> salesOrders) {
        List<OrderApi__Sales_Order__c> updatedSalesOrders = new List<OrderApi__Sales_Order__c>();
        for (OrderApi__Sales_Order__c so : salesOrders) {
            updatedSalesOrders.add(new OrderApi__Sales_Order__c(
                    Id = so.Id,
                    OrderApi__Posting_Status__c = 'Pending',
                    OrderApi__Is_Closed__c = true
            ));
        }

        return updatedSalesOrders;
    }

    /**
     * @description
     *
     * @param oppIdToSOMap
     */
    @TestVisible
    private void updateLinkedSalesOrderOnOpportunity(Map<Id, OrderApi__Sales_Order__c> oppIdToSOMap) {
        for (Opportunity opportunity : (List<Opportunity>) records) {
            if (oppIdToSOMap.containsKey(opportunity.Id)) {
                opportunity.FS_Linked_Sales_Order__c = oppIdToSOMap.get(opportunity.Id).Id;
            }
        }
    }

}