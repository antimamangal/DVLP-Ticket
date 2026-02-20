@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_MPPSalesOrderLineRoutingRuleTest {
    @TestSetup
    private static void install() {
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule salesOrderLineRoutingRule = new Framework.RoutingRule();
        salesOrderLineRoutingRule.apexClass = FS_MPPSalesOrderLineRoutingRule.class.getName();
        salesOrderLineRoutingRule.namespace = ' ';
        salesOrderLineRoutingRule.isEnabled = true;
        salesOrderLineRoutingRule.sObjectName = SObjectType.OrderApi__Sales_Order_Line__c.getName();
        salesOrderLineRoutingRule.executionOrder = 0;
        rules.add(salesOrderLineRoutingRule);

        Framework.Config.push(rules);
    }

    //TODO: Figure out why this setup isnt working and Routing Rule not Firing by itself
    @IsTest
    private static void salesOrderLineRoutingRuleTest() {
        FS_Agreement__c tempAgree = new FS_Agreement__c();
        insert tempAgree;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c();
        insert salesOrder;

        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c(FS_Agreement__c = tempAgree.Id, OrderApi__Sales_Order__c = salesOrder.Id);
        insert salesOrderLine;

        List<OrderApi__Sales_Order_Line__c> salesOrderLineList = new List<OrderApi__Sales_Order_Line__c>();
        salesOrderLineList.add(salesOrderLine);

        FS_MPPSalesOrderLineRoutingRule fsSalesOrderLineRoutingRule = new FS_MPPSalesOrderLineRoutingRule(salesOrderLineList);
        FS_MPPSalesOrderLineRoutingRule.Constructor fscc = new FS_MPPSalesOrderLineRoutingRule.Constructor();
        fscc.construct(salesOrderLineList);

        Test.startTest();
        fsSalesOrderLineRoutingRule.afterDelete();
        delete salesOrderLineList;
        FS_Agreement__c[] noAgreement = [SELECT Id FROM FS_Agreement__c WHERE Id =: tempAgree.Id];

        System.assertEquals(noAgreement.size(), 0);
        Test.stopTest();
    }
}