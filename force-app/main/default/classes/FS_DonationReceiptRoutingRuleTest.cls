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
private class FS_DonationReceiptRoutingRuleTest {

    @IsTest
    private static void insertTransactionLine_DonationReady_ExpectDonationCreated() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();
        dataManager.install();

        Test.startTest();
        dataManager.createReceiptAndCloseSalesOrder();
        Test.stopTest();

        dataManager.reQueryData();

        System.assertEquals(dataManager.testAccount.Id, dataManager.testDonation.ISOC_Account__c);
        System.assertEquals(dataManager.testContact.Id, dataManager.testDonation.ISOC_Contact__c);
        System.assertEquals(dataManager.testSalesOrder.OrderApi__Entity__c, dataManager.testDonation.ISOC_Entity__c);
        System.assertEquals(dataManager.testSalesOrderLine.Id, dataManager.testDonation.ISOC_Sales_Order_Line__c);
        System.assertEquals(dataManager.testReceiptLineR.OrderApi__Total__c, dataManager.testDonation.ISOC_Amount__c);
        System.assertEquals(dataManager.testSalesOrder.OrderApi__Posted_Date__c, dataManager.testDonation.ISOC_Date__c);
        System.assertEquals(dataManager.testReceiptLine.Id, dataManager.testDonation.ISOC_Receipt_Line__c);
        System.assertEquals(dataManager.testReceiptLineR.Id, dataManager.testDonation.ISOC_Receipt_Line_R__c);
        System.assertNotEquals(null, dataManager.testDonation.ISOC_Transaction_Line__c);
    }

    private class TestDataManager {
        private Account testAccount;
        private Contact testContact;
        private OrderApi__Item_Class__c testItemClass;
        private OrderApi__Item__c testItem;
        private OrderApi__Price_Rule__c testPriceRule;
        private OrderApi__Sales_Order__c testSalesOrder;
        private OrderApi__Sales_Order_Line__c testSalesOrderLine;
        private OrderApi__Receipt_R__c testReceiptR;
        private OrderApi__Receipt_Line_R__c testReceiptLineR;
        private OrderApi__Receipt__c testReceipt;
        private OrderApi__Receipt_Line__c testReceiptLine;

        private ISOC_Donation__c testDonation;

        private void install() {
            Framework.Installer.install();
            PagesApi.PackageScripts.install();
            OrderApi.PackageScripts.install();
            EventApi.PackageScripts.install();

            Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
            Framework.RoutingRule subscriptionRule = new Framework.RoutingRule();
            subscriptionRule.apexClass = FS_DonationReceiptRoutingRule.class.getName();
            subscriptionRule.namespace = ' ';
            subscriptionRule.isEnabled = true;
            subscriptionRule.sObjectName = OrderApi__Transaction_Line__c.getSObjectType().getDescribe().name;
            subscriptionRule.executionOrder = 10;
            rules.add(subscriptionRule);
            Framework.Config.push(rules);
        }

        private void setup() {
            this.createAccount();
            this.createContact();
            this.createItemClass();
            this.createItem();
            this.createPriceRule();
            this.createSalesOrder();
        }

        private void createAccount() {
            this.testAccount = new Account(Name = 'Test');
            insert this.testAccount;
        }

        private void createContact() {
            this.testContact = new Contact(FirstName = 'Contact', LastName = 'Test', Email = 'test@fusionspan.com', AccountId = this.testAccount.Id, MailingCountry = 'United States');
            insert this.testContact;
        }

        private void createItemClass() {
            this.testItemClass = new OrderApi__Item_Class__c(
                    Name = 'Test Item Class',
                    OrderApi__Is_Contribution__c = true
            );
            insert this.testItemClass;
        }

        private void createItem() {
            this.testItem = new OrderApi__Item__c(
                    Name = 'Test Item',
                    OrderApi__Item_Class__c = this.testItemClass.Id,
                    OrderApi__Price__c = 1,
                    OrderApi__Is_Contribution__c = true
            );
            insert this.testItem;
        }

        private void createPriceRule() {
            this.testPriceRule = new OrderApi__Price_Rule__c(
                    OrderApi__Item__c = this.testItem.Id,
                    OrderApi__Price__c = 100
            );
            insert this.testPriceRule;
        }

        private void createSalesOrder() {
            this.testSalesOrder = new OrderApi__Sales_Order__c(
                    OrderApi__Contact__c = this.testContact.Id,
                    OrderApi__Entity__c = 'Contact',
                    OrderApi__Is_Closed__c = false,
                    OrderApi__Account__c = this.testAccount.Id
            );
            insert this.testSalesOrder;

            this.testSalesOrderLine = new OrderApi__Sales_Order_Line__c(
                    OrderApi__Sales_Order__c = this.testSalesOrder.Id,
                    OrderApi__Contact__c = this.testContact.Id,
                    OrderApi__Item__c = this.testItem.Id,
                    OrderApi__Account__c = this.testAccount.Id
            );
            insert this.testSalesOrderLine;
        }

        private void createReceiptAndCloseSalesOrder() {
            this.testReceiptR = new OrderApi__Receipt_R__c(
                    OrderApi__Total__c = 100
            );
            insert this.testReceiptR;

            this.testReceiptLineR = new OrderApi__Receipt_Line_R__c(
                    OrderApi__Receipt_R__c = this.testReceiptR.Id,
                    OrderApi__Total__c = 100
            );
            insert this.testReceiptLineR;

            this.testReceipt = new OrderApi__Receipt__c(
                    OrderApi__Total__c = 100,
                    OrderApi__Sales_Order__c = this.testSalesOrder.Id,
                    OrderApi__Receipt_R__c = this.testReceiptR.Id,
                    OrderApi__Account__c = this.testAccount.Id,
                    OrderApi__Contact__c = this.testContact.Id
            );
            insert this.testReceipt;

            this.testReceiptLine = new OrderApi__Receipt_Line__c(
                    OrderApi__Sales_Order_Line__c = this.testSalesOrderLine.Id,
                    OrderApi__Sales_Order__c = this.testSalesOrder.Id,
                    OrderApi__Sale_Price__c = 100,
                    OrderApi__Receipt__c = this.testReceipt.Id,
                    OrderApi__Receipt_Line_R__c = this.testReceiptLineR.Id,
                    OrderApi__Item__c = this.testItem.Id,
                    OrderApi__Contact__c = this.testContact.Id
            );
            insert this.testReceiptLine;

            this.testReceipt.OrderApi__Is_Posted__c = true;
            update this.testReceipt;

            this.testSalesOrder.OrderApi__Is_Closed__c = true;
            this.testSalesOrder.OrderApi__Is_Posted__c = true;
            update this.testSalesOrder;
        }

        private void reQueryData() {
            this.testDonation = [
                    SELECT ISOC_Account__c, ISOC_Entity__c,
                            ISOC_Contact__c, ISOC_Sales_Order_Line__c,
                            ISOC_Amount__c, ISOC_Date__c, ISOC_Receipt_Line__c,
                            ISOC_Receipt_Line_R__c, ISOC_Transaction_Line__c
                    FROM ISOC_Donation__c
            ];

            this.testSalesOrder = [
                    SELECT OrderApi__Entity__c, OrderApi__Posted_Date__c
                    FROM OrderApi__Sales_Order__c
            ];
        }
    }
}