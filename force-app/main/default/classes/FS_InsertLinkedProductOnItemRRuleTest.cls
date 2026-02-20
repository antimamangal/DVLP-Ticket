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
private class FS_InsertLinkedProductOnItemRRuleTest {
    @TestSetup
    private static void beforeUpdate(){

        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();

        FS_OppInstallScripts installScripts = new FS_OppInstallScripts();
        installScripts.onInstall(null);
    }

    //User Story 1 Scenario 1.1
    @IsTest
    private static void insertItem_SolddBySalesTeamTrue_ExpectProductCreated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=true;
        item.OrderApi__Price__c=100;
        item.OrderApi__Is_Active__c = true;
        insert item;

        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
       
        List<Product2> products = [SELECT Id,Name,Description,(SELECT Id,UnitPrice,Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
    
        System.assertEquals(1, products.size());
        System.assertEquals('Test item', products[0].Name);
        System.assertEquals(1, products[0].PricebookEntries.size());
        System.assertEquals(100, products[0].PricebookEntries[0].UnitPrice);
    }

    //User Story 1 Scenario 1.2
    @IsTest
    private static void insertItem_SolddBySalesTeamFalseAndUpdateToTrue_ExpectProductCreated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=false;
        item.OrderApi__Price__c=999;
        item.OrderApi__Is_Active__c = true;
        insert item;

        item.FS_Sold_By_Sales_Team__c = true;
        update item;
        
        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
        List<Product2> products = [SELECT Id,Name,Description,(SELECT Id,UnitPrice,Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        System.assertEquals(1, products.size());
        System.assertEquals('Test item', products[0].Name);
        System.assertEquals(1, products[0].PricebookEntries.size());
        System.assertEquals(999, products[0].PricebookEntries[0].UnitPrice);
    }

    //User Story 1 Scenario 1.3
    @IsTest
    private static void insertItem_SolddBySalesTeamFalse_ExpectNoProductCreated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=false;
        item.OrderApi__Price__c=100;
        item.OrderApi__Is_Active__c = true;
        insert item;

        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
       
        System.assertEquals(null, itemAfterUpdate.FS_Linked_Product__c);
    }

    //User Story 1 Scenario 2.1, 3.1
    @IsTest
    private static void updatingItem_LinkedProduct_ExpectProductUpdated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=true;
        item.OrderApi__Price__c=100;
        item.OrderApi__Is_Active__c = true;
        insert item;
        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
        List<Product2> products = [SELECT Id,Name,Description,(SELECT Id,UnitPrice,Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        System.assertEquals(1, products.size());
        System.assertEquals('Test item', products[0].Name);
        System.assertEquals(1, products[0].PricebookEntries.size());
        System.assertEquals(100, products[0].PricebookEntries[0].UnitPrice);
        
        item.Name = 'changed';
        item.OrderApi__Price__c=200;
        update item;
        
        products = [SELECT Id,Name,Description,(SELECT Id,UnitPrice,Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        
        System.assertEquals(1, products.size());
        System.assertEquals('changed', products[0].Name);
        System.assertEquals(1, products[0].PricebookEntries.size());
        System.assertEquals(200, products[0].PricebookEntries[0].UnitPrice);
       

    }

    //User Story 1 Scenario 2.2, 3.2
    @IsTest
    private static void updatingItem_NoLinkedProduct_ExpectNoProductCreated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=false;
        item.OrderApi__Price__c=100;
        item.OrderApi__Is_Active__c = true;
        insert item;

        item.Name = 'changed';
        item.OrderApi__Price__c=105;
        update item;

        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
       
        System.assertEquals(null, itemAfterUpdate.FS_Linked_Product__c);
    }


    //User Story 1 Scenario 4.1, 5.1
    @IsTest
    private static void updatingItem_IsActiveToTrue_ExpectProductCreated(){
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name='Test Class';
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c();
        item.Name='Test item';
        item.OrderApi__Item_Class__c=itemClass.Id;
        item.OrderApi__Line_Description__c='Test item';
        item.FS_Sold_By_Sales_Team__c=true;
        item.OrderApi__Price__c=100;
        item.OrderApi__Is_Active__c = true;
        insert item;
        OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
        List<Product2> products = [SELECT Id,Name,Description,(SELECT Id, UnitPrice, IsActive, Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        System.assertEquals(1, products.size());
        System.assertEquals('Test item', products[0].Name);
        System.assertEquals(1, products[0].PricebookEntries.size());
        System.assertEquals(100, products[0].PricebookEntries[0].UnitPrice);
        System.assertEquals(true, products[0].PricebookEntries[0].IsActive);

        item.OrderApi__Is_Active__c = false;
        update item;
        
        products = [SELECT Id,Name,Description,(SELECT Id, UnitPrice, IsActive, Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        System.assertEquals(false, products[0].PricebookEntries[0].IsActive);
        
        item.OrderApi__Is_Active__c = true;
        update item;
        
        products = [SELECT Id,Name,Description,(SELECT Id, UnitPrice, IsActive, Product2Id FROM PricebookEntries) FROM Product2 WHERE Id = :itemAfterUpdate.FS_Linked_Product__c ];
        
        System.assertEquals(true, products[0].PricebookEntries[0].IsActive);

    }


        //User Story 1 Scenario 4.2, 5.2
        @IsTest
        private static void updatingItem_ActiveStatusWhenSoldBySalesTeamFalse_ExpectNoProductCreated(){
            OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
            itemClass.Name='Test Class';
            insert itemClass;
    
            OrderApi__Item__c item = new OrderApi__Item__c();
            item.Name='Test item';
            item.OrderApi__Item_Class__c=itemClass.Id;
            item.OrderApi__Line_Description__c='Test item';
            item.FS_Sold_By_Sales_Team__c=false;
            item.OrderApi__Price__c=100;
            item.OrderApi__Is_Active__c = false;
            insert item;
            OrderApi__Item__c itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
            
            System.assertEquals(null, itemAfterUpdate.FS_Linked_Product__c);
    
            item.OrderApi__Is_Active__c = false;
            update item;
            
            itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
            List<Product2> products = [SELECT Id,Name,Description,(SELECT Id, UnitPrice, IsActive, Product2Id FROM PricebookEntries) FROM Product2];
            System.assertEquals(null, itemAfterUpdate.FS_Linked_Product__c);
            System.assertEquals(0, products.size());
            
            item.OrderApi__Is_Active__c = true;
            update item;
            
            itemAfterUpdate = [SELECT Id, FS_Linked_Product__c FROM OrderApi__Item__c WHERE Id =: item.Id];
            products = [SELECT Id,Name,Description,(SELECT Id, UnitPrice, IsActive, Product2Id FROM PricebookEntries) FROM Product2];
            System.assertEquals(null, itemAfterUpdate.FS_Linked_Product__c);
            System.assertEquals(0, products.size());
        }
}