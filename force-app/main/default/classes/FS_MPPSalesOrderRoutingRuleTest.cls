@SuppressWarnings('PMD.ApexDoc')
@IsTest
public with sharing class FS_MPPSalesOrderRoutingRuleTest {
    @TestSetup
    private static void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_MPPSalesOrderRoutingRule.class.getName();
        routingRule.namespace = ' ';
        routingRule.isEnabled = true;
        routingRule.sObjectName = SObjectType.OrderApi__Sales_Order__c.getName();
        routingRule.executionOrder = 10;
        rules.add(routingRule);

        Framework.Config.push(rules);
    }

    //TODO: Figure out why this setup isnt working and Routing Rule not Firing by itself
    @IsTest
    private static void testAgreements() {
        PagesApi__Site__c tempSite = new PagesApi__Site__c(Name = 'test Site', PagesApi__Site_URL__c = 'testURL', PagesApi__Is_Default__c = true);
        insert tempSite;

        FS_Agreement__c tempAgree = new FS_Agreement__c();
        insert tempAgree;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c();

        List<OrderApi__Sales_Order__c> salesOrderList = new List<OrderApi__Sales_Order__c>();
        salesOrderList.add(salesOrder);
        FS_MPPSalesOrderRoutingRule fsSalesOrderRoutingRule = new FS_MPPSalesOrderRoutingRule(salesOrderList);
        FS_MPPSalesOrderRoutingRule.Constructor fscc = new FS_MPPSalesOrderRoutingRule.Constructor();
        fscc.construct(salesOrderList);

        insert salesOrder;

        fsSalesOrderRoutingRule.afterInsert();
        fsSalesOrderRoutingRule.beforeUpdate(new Map<Id, SObject>());

        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c(FS_Agreement__c = tempAgree.Id, OrderApi__Sales_Order__c = salesOrder.Id);
        insert salesOrderLine;
        Test.startTest();

        fsSalesOrderRoutingRule.beforeDelete();
        delete salesOrder;

        FS_Agreement__c[] noAgreement = [SELECT Id FROM FS_Agreement__c WHERE Id = :tempAgree.Id];

        System.assertEquals(0, noAgreement.size());

        Test.stopTest();
    }

    @IsTest
    private static void testSimpleIds() {
        PagesApi__Site__c tempSite = new PagesApi__Site__c(Name = 'test Site', PagesApi__Site_URL__c = 'testURL', PagesApi__Is_Default__c = true);
        insert tempSite;

        Account acc = new Account(Name = 'A Test Organization');
        insert acc;

        Contact con = new Contact(Title = 'Test Title', LastName = 'Last Name', FirstName = 'Fred', Email = 'testfsapex@fusionspan.com', Account = acc);
        insert con;

        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'test');
        insert businessGroup;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Is_Closed__c = false);

        List<OrderApi__Sales_Order__c> salesOrderList = new List<OrderApi__Sales_Order__c>();
        salesOrderList.add(salesOrder);
        FS_MPPSalesOrderRoutingRule fsSalesOrderRoutingRule = new FS_MPPSalesOrderRoutingRule(salesOrderList);
        FS_MPPSalesOrderRoutingRule.Constructor fscc = new FS_MPPSalesOrderRoutingRule.Constructor();
        fscc.construct(salesOrderList);

        insert salesOrder;
        Test.startTest();

        // Update sales Order to closed. Should add the FS_SimpleID
        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = false;
        fsSalesOrderRoutingRule.beforeUpdate(new Map<Id, SObject>());
        update salesOrder;

        Test.stopTest();
        OrderApi__Sales_Order__c salesOrderFromSF = [SELECT Id, FS_Simple_Id_External_Id__c FROM OrderApi__Sales_Order__c WHERE Id = :salesOrder.Id];
        System.assert(salesOrderFromSF.FS_Simple_Id_External_Id__c != null && salesOrderFromSF.FS_Simple_Id_External_Id__c.length() > 0,
                'Actual: ' + salesOrderFromSF.FS_Simple_Id_External_Id__c);
    }
}