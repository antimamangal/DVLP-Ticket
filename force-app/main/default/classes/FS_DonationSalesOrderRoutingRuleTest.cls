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
public class FS_DonationSalesOrderRoutingRuleTest {

    @TestSetup
    private static void install() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        new FS_CGM_Term_InstallationScripts().onInstall(null);
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule subscriptionRule = new Framework.RoutingRule();
        subscriptionRule.apexClass = FS_DonationSalesOrderRoutingRule.class.getName();
        subscriptionRule.namespace = ' ';
        subscriptionRule.isEnabled = true;
        subscriptionRule.sObjectName = 'OrderApi__Sales_Order__c';
        subscriptionRule.executionOrder = 0;
        rules.add(subscriptionRule);
        Framework.Config.push(rules);

        //Inserting Account
        Account acc = new Account(Name = 'Test');
        insert acc;

        //Inserting Contact
        Contact con = new Contact(FirstName = 'Contact', LastName = 'Test', Email = 'test@fusionspan.com', AccountId = acc.Id, MailingCountry = 'United States');
        insert con;

        //Inserting item class
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(Name = 'Test Item Class',OrderApi__Is_Contribution__c = true);
        insert itemClass;

        //Inserting Contribution Item
        OrderApi__Item__c item = new OrderApi__Item__c(Name = 'Test Item', OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Price__c = 1, OrderApi__Is_Contribution__c = true);
        insert item;

        //Updating Item as Active
        item.OrderApi__Is_Active__c = true;
        update item;

    }

    @IsTest
    private static void testCreateDonationRoutingRule_AddContributionItemToSOL_ExpectDonationCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id FROM OrderApi__Item__c WHERE OrderApi__Is_Contribution__c = TRUE][0];

        Test.startTest();
        // SO
        OrderApi__Sales_Order__c so = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id, OrderApi__Entity__c = 'Contact', OrderApi__Is_Closed__c = false);
        insert so;
        // SOL
        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = so.Id, OrderApi__Contact__c = con.Id,
                OrderApi__Item__c = item.Id);
        insert soLine;
        so.OrderApi__Is_Closed__c = true;
        update so;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<ISOC_Donation__c> donation = [SELECT Id FROM ISOC_Donation__c WHERE ISOC_Sales_Order_Line__c = :soLine.Id];
        System.assertEquals(donation.size(), 1);
    }
}