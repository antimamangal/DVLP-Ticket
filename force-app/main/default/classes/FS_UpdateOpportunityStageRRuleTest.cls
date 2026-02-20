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
private class FS_UpdateOpportunityStageRRuleTest {

    @TestSetup
    static void install() {

        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();

        FS_OppInstallScripts installScripts = new FS_OppInstallScripts();
        installScripts.onInstall(null);

        Account acc = new Account(Name = 'TestAccount');
        insert acc;

        Contact con = new Contact(LastName = 'LastName', AccountId = acc.Id);
        insert con;

        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'test');
        insert businessGroup;

        List<OrderApi__Item_Class__c> itemClasses = new List<OrderApi__Item_Class__c>();
        OrderApi__Item_Class__c itemClass1 = new OrderApi__Item_Class__c(
                Name = 'Test Item Class',
                OrderApi__Is_Active__c = true,
                OrderApi__Business_Group__c = businessGroup.Id
        );
        itemClasses.add(itemClass1);
        insert itemClasses;
    }

    //User Story 3 scenario 1.1
    @IsTest
    private static void validateOpportunityStage_WhenSalesOrderInserted_ExpectOpportunityStageClosedWon_LinkedOpportunityNotBlank() {

        Contact con = [SELECT Id,Name FROM Contact WHERE LastName = :'LastName'];
        OrderApi__Item_Class__c itemCLass = [SELECT Id,Name FROM OrderApi__Item_Class__c WHERE Name = :'Test Item Class'];
        OrderApi__Business_Group__c businessGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :'test'];

        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();
        OrderApi__Item__c item1 = new OrderApi__Item__c(
                Name = 'Test Item',
                OrderApi__Item_Class__c = itemCLass.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Sold_By_Sales_Team__c = true
        );
        itemList.add(item1);
        insert itemList;

        Opportunity opportunity = new Opportunity(
                Name = 'Test opportunity',
                StageName = 'Qualification',
                CloseDate = System.today().addDays(30)
        );
        insert opportunity;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Linked_Opportunity__c = opportunity.Id
        );
        insert salesOrder;

        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = item1.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrderLines.add(salesOrderLine1);
        insert salesOrderLines;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        Opportunity opportunityRecord = [SELECT Id,StageName,FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test opportunity' ];
        System.assertEquals('Closed Won', opportunityRecord.StageName);
    }

    //User Story 3 scenario 1.2
    @IsTest
    private static void validateOpportunityStage_WhenSalesOrderInserted_ExpectOpportunityStageNotClosedWon_LinkedOpportunityNotBlank() {

        Contact con = [SELECT Id,Name FROM Contact WHERE LastName = :'LastName'];
        OrderApi__Item_Class__c itemCLass = [SELECT Id,Name FROM OrderApi__Item_Class__c WHERE Name = :'Test Item Class'];
        OrderApi__Business_Group__c businessGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :'test'];

        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();
        OrderApi__Item__c item1 = new OrderApi__Item__c(
                Name = 'Test Item',
                OrderApi__Item_Class__c = itemCLass.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Sold_By_Sales_Team__c = true
        );
        itemList.add(item1);
        insert itemList;

        Opportunity opportunity = new Opportunity(Name = 'Test opportunity',
                StageName = 'Qualification',
                CloseDate = System.today().addDays(30));
        insert opportunity;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Linked_Opportunity__c = opportunity.Id
        );
        insert salesOrder;

        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = item1.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Business_Group__c = businessGroup.Id
        );
        salesOrderLines.add(salesOrderLine1);
        insert salesOrderLines;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = false;
        update salesOrder;

        Opportunity opportunityRecord = [SELECT Id,StageName,FS_Linked_Sales_Order__c FROM Opportunity WHERE Name = 'Test opportunity' ];
        System.assertNotEquals('Closed Won', opportunityRecord.StageName);
    }

    //User Story 3 scenario 1.3
    @IsTest
    private static void validateOpportunityStage_WhenSalesOrderInserted_ExpectOpportunityStageNoClosedWon_PostedTrue_LinkedOpportunityBlank() {

        Contact con = [SELECT Id,Name FROM Contact WHERE LastName = :'LastName'];
        OrderApi__Item_Class__c itemCLass = [SELECT Id,Name FROM OrderApi__Item_Class__c WHERE Name = :'Test Item Class'];
        OrderApi__Business_Group__c businessGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :'test'];

        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();
        OrderApi__Item__c item1 = new OrderApi__Item__c(
                Name = 'Test Item',
                OrderApi__Item_Class__c = itemCLass.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Sold_By_Sales_Team__c = true
        );
        itemList.add(item1);
        insert itemList;

        Opportunity opportunity = new Opportunity(
                Name = 'Test opportunity',
                StageName = 'Qualification',
                CloseDate = System.today().addDays(30)
        );
        insert opportunity;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id,
                OrderApi__Business_Group__c = businessGroup.Id
        );
        insert salesOrder;

        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = item1.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrderLines.add(salesOrderLine1);
        insert salesOrderLines;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        List<Opportunity> opportunityRecords = [SELECT Id,StageName,FS_Linked_Sales_Order__c FROM Opportunity WHERE StageName = 'Closed Won'];
        System.assertEquals(0, opportunityRecords.size());
    }

    //User Story 3 scenario 1.4
    @IsTest
    private static void validateOpportunityStage_WhenSalesOrderInserted_ExpectOpportunityStageNoClosedWon_PostedFalse_LinkedOpportunityBlank() {

        Contact con = [SELECT Id,Name FROM Contact WHERE LastName = :'LastName'];
        OrderApi__Item_Class__c itemCLass = [SELECT Id,Name FROM OrderApi__Item_Class__c WHERE Name = :'Test Item Class'];
        OrderApi__Business_Group__c businessGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :'test'];

        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();
        OrderApi__Item__c item1 = new OrderApi__Item__c(
                Name = 'Test Item',
                OrderApi__Item_Class__c = itemCLass.Id,
                OrderApi__Business_Group__c = businessGroup.Id,
                FS_Sold_By_Sales_Team__c = true
        );
        itemList.add(item1);
        insert itemList;

        Opportunity opportunity = new Opportunity(
                Name = 'Test opportunity',
                StageName = 'Qualification',
                CloseDate = System.today().addDays(30)
        );
        insert opportunity;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id,
                OrderApi__Business_Group__c = businessGroup.Id
        );
        insert salesOrder;

        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = item1.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrderLines.add(salesOrderLine1);
        insert salesOrderLines;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = false;
        update salesOrder;

        List<Opportunity> opportunityRecords = [SELECT Id,StageName,FS_Linked_Sales_Order__c FROM Opportunity WHERE StageName = 'Closed Won'];
        System.assertEquals(0, opportunityRecords.size());
    }
}