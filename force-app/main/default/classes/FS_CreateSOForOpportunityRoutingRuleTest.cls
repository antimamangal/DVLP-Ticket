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
private class FS_CreateSOForOpportunityRoutingRuleTest {
    private static final Decimal PRODUCT_PRICE = 99;
    private static final Decimal ITEM_PRICE = 11;
    private static final Decimal ITEM2_PRICE = 88;
    @TestSetup
    private static void setUpForTest() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        PagesApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        FS_OppInstallScripts installScripts = new FS_OppInstallScripts();
        installScripts.onInstall(null);
    }

    @IsTest
    //User Story 2 Scenario 1.1
    private static void testOnValidOpportunity_useOpportunityPriceSetToTrue_MachingStage() {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());

        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
        System.assertEquals('Pending', salesOrdersAfter[0].OrderApi__Posting_Status__c);
        System.assert(salesOrdersAfter[0].OrderApi__Is_Closed__c);
        System.assertEquals(PRODUCT_PRICE, salesOrdersAfter[0].OrderApi__Total__c);
        System.assertEquals(ITEM_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(ITEM2_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }


    @IsTest
    //User Story 2 Scenario 1.2
    private static void test_OnValidOpportunity_useOpportunityPriceSetToTrue_NonMachingStage() {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;
        //Insert Account
        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        //Get Standard Pricebook
        Id standardPriceBookId = Test.getStandardPricebookId();

        //Insert Item Class
        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        //Insert Item
        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);
        
        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        List<OrderApi__Item__c> itemsForUpdate = new List<OrderApi__Item__c>();
        item.OrderApi__Price__c = 1;
        item2.OrderApi__Price__c = 2;
        itemsForUpdate.add(item);
        itemsForUpdate.add(item2);
        update itemsForUpdate;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING_NO_MATCHING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c FROM OrderApi__Sales_Order__c];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(0, salesOrdersAfter.size());
    }



    @IsTest
    //User Story 2 Scenario 1.3
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_UseOpportunityPriceFalse() {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = false;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
        System.assertEquals(2, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r.size());
        System.assertEquals(false, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Price_Override__c);
        System.assertEquals(false, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Price_Override__c);
        System.assertEquals(ITEM_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(ITEM2_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }



    @IsTest
    //User Story 2 Scenario 1.4
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_NoUseOpportunityPrice () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = null;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
     
        System.assertEquals(2, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r.size());
        System.assertEquals(false, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Price_Override__c);
        System.assertEquals(false, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Price_Override__c);
        System.assertEquals(ITEM_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(ITEM2_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }



    @IsTest
    //User Story 2 Scenario 1.5
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_UseOpportunityPriceTrue () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING_NO_MATCHING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(0, salesOrdersAfter.size());
    }





    @IsTest
    //User Story 2 Scenario 1.6
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_UseOpportunityPriceTrue_ExistingSalesOrder () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;
        OrderApi__Sales_Order__c newSO = new OrderApi__Sales_Order__c();
        insert newSO;
        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);
        opportunity.FS_Linked_Sales_Order__c = newSO.Id;
        update opportunity;        
       
        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];
        
        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(!salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
        System.assertEquals(newSO.Id, salesOrdersAfter[0].Id);
    }
    


    @IsTest
    //User Story 2 Scenario 1.7
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_UseOpportunityPrice_NoDuplicates () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING_NO_MATCHING;
        update opportunity;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
     
        System.assertEquals(2, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r.size());
        System.assertEquals(true, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Price_Override__c);
        System.assertEquals(true, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Price_Override__c);
        System.assertEquals(ITEM_PRICE + 10, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(ITEM2_PRICE + 10, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }



    @IsTest
    //User Story 2 Scenario 1.8
    private static void testOnValidOpportunity_MachingStage_NoPrimaryContact_UseOpportunityPriceTrue () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, false);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(0, salesOrdersAfter.size());
    }


    @IsTest
    // //User Story 2 Scenario 1.9
    private static void testOnValidOpportunity_MachingStage_PriceUpdate_UseOpportunityPrice_multipleContactRoles () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;
        List<Contact> contacts = new List<Contact>();
        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        Contact contact2 = FS_SalesCloudFonTestUtils.createContact('Test2', 'Test2@fs.com');
        Contact contact3 = FS_SalesCloudFonTestUtils.createContact('Test3', 'Test3@fs.com');
        contact.AccountId = acc.Id;
        contact2.AccountId = acc.Id;
        contact3.AccountId = acc.Id;
        contacts.add(contact);
        contacts.add(contact2);
        contacts.add(contact3);
        insert contacts;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, false);
        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact2, true);
        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact3, false);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items ORDER BY OrderApi__Price__c ASC];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        Integer runningPRice = 0;
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
     
        System.assertEquals(2, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r.size());
        System.assertEquals(true, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Price_Override__c); //invalid
        System.assertEquals(true, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Price_Override__c);
        System.assertEquals(21, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(98, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }


    
    @IsTest
    //User Story 2 Scenario 1.10
    private static void testOnValidOpportunity_MachingStage_PrimaryContact_UseOpportunityPriceTrue_NoOpportunityAccName () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', null, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, false);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(0, salesOrdersAfter.size());
    }


    @IsTest
    //User Story 2 Scenario 1.11
    private static void testOnValidOpportunity_MachingStage_PrimaryContact_UseOpportunityPriceTrue_NoLinkedCG () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<Product2> prods = new List<Product2>();
        Product2 prod1 = new Product2(
            Name = 'TestProduct1',
            IsActive = true
        );
        prods.add(prod1);
        Product2 prod2 = new Product2(
            Name = 'TestProduct2',
            IsActive = true
        );
        prods.add(prod2);
        insert prods;

        List<PricebookEntry> pricebookEntries = new List<PricebookEntry>();
        for (Integer i = 0; i < prods.size(); i++) {
            PricebookEntry pEntry = new PricebookEntry(
                UnitPrice = 10,
                Pricebook2Id = standardPriceBookId,
                Product2Id = prods[i].Id,
                IsActive = true
            );
            pricebookEntries.add(pEntry);
        }
        insert pricebookEntries;
        
        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, false);

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (Product2  it : prods) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.Id,
                    UnitPrice = 10,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];

        System.assertEquals(0, salesOrdersAfter.size());
    }


    @IsTest
    //User Story 2 Scenario 1.12
    private static void testOnValidOpportunity_MachingStage_PrimaryContact_UseOpportunityPriceTrue_DifferentItems () {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = true;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = 10,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = 10,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        
        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());
        for (OpportunityLineItem oli : oppLines) {
            oli.UnitPrice = oli.UnitPrice + 10;
        }
        update oppLines;
        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];

        System.assertEquals(1, salesOrdersAfter.size());
        System.assertEquals(20, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(20, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
    }


    @IsTest
    //User Story 2 Scenario 1.13
    private static void testOnValidOpportunity_useOpportunityPriceSetToFalse_MachingStage() {
        FS_SalesCloudFonTestUtils.useOpportunityPrice = false;

        Account acc = FS_SalesCloudFonTestUtils.createAccount('Test Account');
        insert acc;

        Contact contact = FS_SalesCloudFonTestUtils.createContact('Test', 'Test@fs.com');
        contact.AccountId = acc.Id;
        insert contact;

        Id standardPriceBookId = Test.getStandardPricebookId();

        OrderApi__Item_Class__c itemClass = FS_SalesCloudFonTestUtils.createItemClass('Test Item Class');
        insert itemClass;

        List<OrderApi__Item__c> items = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c(
            Name = 'Test Item 1',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );

        OrderApi__Item__c item2 = new OrderApi__Item__c(
            Name = 'Test Item 2',
            OrderApi__Item_Class__c = itemClass.Id,
            OrderApi__Price__c = ITEM2_PRICE,
            FS_Sold_By_Sales_Team__c=true
        );
        items.add(item);
        items.add(item2);
        insert items;

        Opportunity opportunity = FS_SalesCloudFonTestUtils.createOpportunity('Test Opp', acc.Id, standardPriceBookId);

        FS_SalesCloudFonTestUtils.createOpportunityContactRole(opportunity, contact, true);

        List<OrderApi__Item__c> itemAfterUpdate = [SELECT Id, Name, OrderApi__Price__c, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id IN: items];

        List<OpportunityLineItem> oppLines = new List<OpportunityLineItem>();
        for (OrderApi__Item__c  it : itemAfterUpdate) {
            oppLines.add(
                new OpportunityLineItem(
                    OpportunityId = opportunity.Id,
                    Product2Id = it.FS_Linked_Product__c,
                    UnitPrice = it.OrderApi__Price__c,
                    Quantity = 1
                )
            );
        }
        

        insert oppLines;

        Test.startTest();
        List<OrderApi__Sales_Order__c> salesOrdersBefore = [SELECT Id FROM OrderApi__Sales_Order__c];
        System.assert(salesOrdersBefore.isEmpty());

        opportunity.StageName = FS_SalesCloudFonTestUtils.OPPORTUNITY_STAGE_SETTING;
        update opportunity;
        Test.stopTest();
        List<OrderApi__Sales_Order__c> salesOrdersAfter = [
            SELECT Id, OrderApi__Posting_Status__c, OrderApi__Is_Closed__c, OrderApi__Total__c, (
                SELECT OrderApi__Sale_Price__c, OrderApi__Price_Override__c 
                FROM  OrderApi__Sales_Order_Lines__r 
                ORDER BY OrderApi__Sale_Price__c ASC
            )
            FROM OrderApi__Sales_Order__c
        ];
        Opportunity opportunityAfter = [SELECT Id, FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1][0];

        System.assertEquals(1, salesOrdersAfter.size());
        System.assertEquals('Pending', salesOrdersAfter[0].OrderApi__Posting_Status__c);
        System.assert(salesOrdersAfter[0].OrderApi__Is_Closed__c);
        System.assertEquals(PRODUCT_PRICE, salesOrdersAfter[0].OrderApi__Total__c);
        System.assertEquals(ITEM_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[0].OrderApi__Sale_Price__c);
        System.assertEquals(ITEM2_PRICE, salesOrdersAfter[0].OrderApi__Sales_Order_Lines__r[1].OrderApi__Sale_Price__c);
        System.assertEquals(opportunityAfter.FS_Linked_Sales_Order__c, salesOrdersAfter[0].Id);  
    }

}