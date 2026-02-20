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

@IsTest
@SuppressWarnings('PMD.ApexDoc')
public class FS_SalesCloudFonTestUtils {

    public static final String OPPORTUNITY_STAGE_SETTING;
    public static final String OPPORTUNITY_STAGE_SETTING_NO_MATCHING;
    public static Boolean useOpportunityPrice = true;

    static {
        Schema.DescribeFieldResult fieldDescription = Opportunity.StageName.getDescribe();
        List<Schema.PicklistEntry> entries = fieldDescription.getPicklistValues();
        OPPORTUNITY_STAGE_SETTING_NO_MATCHING = entries.get(0).getValue(); 
        OPPORTUNITY_STAGE_SETTING = entries.get(1).getValue();
    }

    public static Contact createContact(String lastName, String emailId) {
        Contact contact = new Contact();
        contact.lastName = lastName;
        contact.email = emailId;
        return contact;
    }

    public static Account createAccount(String name) {
        Account acc = new Account();
        acc.Name = name;
        return acc;
    }

    public static OrderApi__Item__c createItem(String name, Id itemClassId, Decimal price) {
        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name = name;
        item.OrderApi__Item_Class__c = itemClassId;
        item.OrderApi__Price__c = price;
        return item;

    }

    public static OrderApi__Item_Class__c createItemClass(String name) {
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c ();
        itemClass.Name = name;
        return itemClass;
    }

    public static OrderApi__Sales_Order__c createSalesOrder(Id contactId, Id accountId, String postingEntity, String status) {
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c();
        salesOrder.OrderApi__Contact__c = contactId;
        salesOrder.OrderApi__Account__c = accountId;
        salesOrder.OrderApi__Entity__c = 'Account';
        salesOrder.OrderApi__Posting_Entity__c = postingEntity; //Receipt
        if (status == 'Open'){
            salesOrder.OrderApi__Is_Closed__c = false; //Open
        }
        return salesOrder;
    }

    public static OrderApi__Sales_Order_Line__c createSalesOrderLine(Id itemId, Id salesOrderId) {
        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c();
        salesOrderLine.OrderApi__Item__c = itemId;
        salesOrderLine.OrderApi__Sales_Order__c = salesOrderId;
        return salesOrderLine;
    }

    public static Opportunity createOpportunity(String name, Id accountId, Id pricebookId) {
        Schema.DescribeFieldResult fieldDescription = Opportunity.StageName.getDescribe();
        List<Schema.PicklistEntry> entries = fieldDescription.getPicklistValues();
        String firstStageName = entries.get(0).getValue();

        Opportunity opportunity = new Opportunity();
        opportunity.Name = name;
        opportunity.StageName = firstStageName;
        opportunity.CloseDate = Date.today().addDays(30);
        opportunity.AccountId = accountId;
        opportunity.Pricebook2Id = pricebookId;

        insert opportunity;
        return opportunity;
    }

    public static Product2 createProduct2(String name) {
        Product2 product2 = new Product2();
        product2.IsActive = true;
        product2.Name = name;

        insert product2;
        return product2;
    }

    public static PricebookEntry createPricebookEntry(Id pricebookId, Id productId, Decimal unitPrice) {
        PricebookEntry pricebookEntry = new PricebookEntry();
        pricebookEntry.Pricebook2Id = pricebookId;
        pricebookEntry.Product2Id = productId;
        pricebookEntry.UnitPrice = unitPrice;
        pricebookEntry.IsActive = true;

        insert pricebookEntry;
        return pricebookEntry;
    }

    public static OpportunityContactRole createOpportunityContactRole(Opportunity opportunity, Contact contact, Boolean isPrimary) {
        OpportunityContactRole opportunityContactRole = new OpportunityContactRole();
        opportunityContactRole.OpportunityId = opportunity.Id;
        opportunityContactRole.ContactId = contact.Id;
        opportunityContactRole.IsPrimary = isPrimary;

        insert opportunityContactRole;
        return opportunityContactRole;
    }

    public static OpportunityLineItem createOpportunityLineItem(Opportunity opportunity, Product2 product, Decimal salesPrice, Integer quantity) {
        OpportunityLineItem opportunityLineItem = new OpportunityLineItem();
        opportunityLineItem.OpportunityId = opportunity.Id;
        opportunityLineItem.Product2Id = product?.Id;
        opportunityLineItem.UnitPrice = salesPrice;
        opportunityLineItem.Quantity = quantity;

        insert opportunityLineItem;
        return opportunityLineItem;
    }

    public static void linkItemToProduct(OrderApi__Item__c item, Product2 product) {
        item.FS_Linked_Product__c = product.Id;
        update item;
    }

}