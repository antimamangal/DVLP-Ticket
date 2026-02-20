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
private without sharing class FS_AccountingBatchRoutingRuleTest {
    private static final String OPEN_STRING = 'Open';
    private static final String RECEIPT_STRING = 'Receipt';
    private static final String TEST1_STRING = 'Test1';
    private static final String TEST2_STRING = 'Test2';
    private static final String DONATIONS_ITEM_CLASS = 'Donations Item Class';
    private static final String CONTACT_NAME_STRING = 'TContact';
    private static final String ACCOUNT_NAME_STRING = 'TestAccount';
    private static final String PAYMENT_TYPE = 'Check';
    private static final String PAYMENT_GATEWAY_STRING = 'Test';

    @TestSetup
    private static void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_AccountingBatchRoutingRule.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = 'OrderApi__Receipt__c';
        routingRule.executionOrder = 55;
        rules.add(routingRule);
        Framework.Config.push(rules);


        Account ac = new Account();
        ac.Name = ACCOUNT_NAME_STRING;
        insert ac;

        Contact con = new Contact();
        con.LastName = CONTACT_NAME_STRING;
        con.AccountId = ac.Id;
        insert con;

        List<OrderApi__Business_Group__c> bsGroupsList = new List<OrderApi__Business_Group__c>();
        OrderApi__Business_Group__c busGroupCOMPANY = new OrderApi__Business_Group__c(Name = TEST1_STRING);
        bsGroupsList.add(busGroupCOMPANY);

        OrderApi__Business_Group__c busGroupFOUNDATION = new OrderApi__Business_Group__c(Name = TEST2_STRING);
        bsGroupsList.add(busGroupFOUNDATION);
        insert bsGroupsList;

        OrderApi__Payment_Gateway__c paymentGateway = new OrderApi__Payment_Gateway__c(OrderApi__Business_Group__c = busGroupCOMPANY.Id, Name = PAYMENT_GATEWAY_STRING);
        insert paymentGateway;

        // see https://salesforce.stackexchange.com/questions/38447/determine-custom-profile
        PermissionSet customPermissionSet = [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE AND Profile.UserLicense.Name = 'Customer Community Login'
                LIMIT 1
        ];

        User newUser = new User(
                LastName = con.LastName,
                Username = CONTACT_NAME_STRING + '@email.com',
                Email = CONTACT_NAME_STRING + '@email.com',
                Alias = CONTACT_NAME_STRING,
                CommunityNickname = 'adminusr',
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'ISO-8859-1',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                IsActive = true,
                ProfileId = customPermissionSet.ProfileId
        );
        insert newUser;
    }

    @IsTest
    public static void testCompanyBusinessGroupScenario_ExpectBatchCreate() {
        List<FS_Accounting_Batch_Settings__mdt> automaticPortalBatchSettings = overrideMetadataSettingsPortalBatching();
        FS_AccountingBatchRoutingRule.getTestSettings(automaticPortalBatchSettings);

        OrderApi__Business_Group__c busGroup = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name = :TEST1_STRING];
        OrderApi__Item_Class__c itemClass = createItemClass('Test', busGroup.Id);
        insert itemClass;

        OrderApi__Item__c item = createItem(busGroup.Id, itemClass.Id);
        insert item;

        OrderApi__Payment_Gateway__c paymentGateWay = [SELECT Id FROM OrderApi__Payment_Gateway__c WHERE Name = :PAYMENT_GATEWAY_STRING];

        Contact testContact = [SELECT Id FROM Contact WHERE LastName = :CONTACT_NAME_STRING];
        Account testAccount = [SELECT Id FROM Account WHERE Name = :ACCOUNT_NAME_STRING];

        User testUser = [SELECT Id FROM User WHERE LastName = :CONTACT_NAME_STRING];

        Test.startTest();
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = testAccount.Id,
                OrderApi__Contact__c = testContact.Id,
                OrderApi__Entity__c = FS_AccountingBatchRoutingRule.CONTACT_STRING,
                OrderApi__Status__c = OPEN_STRING,
                OrderApi__Posting_Entity__c = RECEIPT_STRING,
                OrderApi__Business_Group__c = busGroup.Id
        );
        insert salesOrder;

        OrderApi__Sales_Order_Line__c sOrderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Quantity__c = 1,
                OrderApi__Total__c = 120.00
        );
        insert sOrderLine;

        OrderApi__Receipt__c receipt = new OrderApi__Receipt__c(
                OrderApi__Entity__c = FS_AccountingBatchRoutingRule.CONTACT_STRING,
                OrderApi__Business_Group__c = busGroup.Id,
                OrderApi__Contact__c = testContact.Id,
                OrderApi__Is_Posted__c = false,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Is_Refund__c = false,
                OrderApi__Date__c = System.today(),
                OrderApi__Payment_Type__c = PAYMENT_TYPE,
                OrderApi__Payment_Gateway__c = paymentGateWay.Id
        );
        insert receipt;


        System.runAs(testUser) {

            salesOrder.OrderApi__Is_Closed__c = true;
            salesOrder.OrderApi__Is_Posted__c = true;
            update salesOrder;

            receipt.OrderApi__Is_Posted__c = true;
            receipt.OrderApi__Posted_Date__c = System.today();
            update receipt;
        }
        Test.stopTest();
        List<OrderApi__Batch__c> batches = [SELECT Id, Name, OrderApi__Actual_Count__c, OrderApi__Actual_Amount__c,OrderApi__Is_Closed__c FROM OrderApi__Batch__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        System.assertNotEquals(batches, null);
        System.assertEquals(1, batches.size());
        System.assertEquals(1, batches[0].OrderApi__Actual_Count__c);

        List<OrderApi__Receipt__c> receipts = [SELECT Id, OrderApi__Batch__c, OrderApi__Applied_Amount__c FROM OrderApi__Receipt__c];
        System.assertNotEquals(receipts, null);
        System.assertEquals(1, receipts.size());
        System.assertEquals(receipts[0].OrderApi__Batch__c, batches[0].Id);
        System.assertEquals(receipts[0].OrderApi__Applied_Amount__c, batches[0].OrderApi__Actual_Amount__c);
    }

    @IsTest
    public static void testFoundationBusinessGroupScenario_ExpectBatchCreate() {
        List<FS_Accounting_Batch_Settings__mdt> automaticPortalBatchSettings = overrideMetadataSettingsPortalBatching();
        FS_AccountingBatchRoutingRule.getTestSettings(automaticPortalBatchSettings);
        OrderApi__Business_Group__c busGroup = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name = :TEST1_STRING];
        OrderApi__Item_Class__c itemClass = createItemClass(DONATIONS_ITEM_CLASS, busGroup.Id);
        insert itemClass;
        OrderApi__Payment_Gateway__c paymentGateWay = [SELECT Id FROM OrderApi__Payment_Gateway__c WHERE Name = :PAYMENT_GATEWAY_STRING];

        OrderApi__Item__c item = createItem(busGroup.Id, itemClass.Id);
        insert item;

        Contact testContact = [SELECT Id FROM Contact WHERE LastName = :CONTACT_NAME_STRING];
        Account testAccount = [SELECT Id FROM Account WHERE Name = :ACCOUNT_NAME_STRING];
        User testUser = [SELECT Id FROM User WHERE LastName = :CONTACT_NAME_STRING];


        Test.startTest();
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = testAccount.Id,
                OrderApi__Contact__c = testContact.Id,
                OrderApi__Entity__c = FS_AccountingBatchRoutingRule.CONTACT_STRING,
                OrderApi__Status__c = OPEN_STRING,
                OrderApi__Posting_Entity__c = RECEIPT_STRING,
                OrderApi__Business_Group__c = busGroup.Id
        );
        insert salesOrder;

        OrderApi__Sales_Order_Line__c sOrderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Quantity__c = 1,
                OrderApi__Total__c = 120.00
        );
        insert sOrderLine;

        OrderApi__Receipt__c receipt = new OrderApi__Receipt__c(
                OrderApi__Entity__c = FS_AccountingBatchRoutingRule.CONTACT_STRING,
                OrderApi__Business_Group__c = busGroup.Id,
                OrderApi__Contact__c = testContact.Id,
                OrderApi__Is_Posted__c = false,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Is_Refund__c = false,
                OrderApi__Date__c = System.today(),
                OrderApi__Payment_Type__c = PAYMENT_TYPE,
                OrderApi__Payment_Gateway__c = paymentGateWay.Id
        );
        insert receipt;

        System.runAs(testUser) {

            salesOrder.OrderApi__Is_Closed__c = true;
            salesOrder.OrderApi__Is_Posted__c = true;
            update salesOrder;

            receipt.OrderApi__Is_Posted__c = true;
            receipt.OrderApi__Posted_Date__c = System.today();
            update receipt;
        }
        Test.stopTest();

        List<OrderApi__Batch__c> batches = [SELECT Id, Name, OrderApi__Actual_Count__c, OrderApi__Actual_Amount__c FROM OrderApi__Batch__c WHERE OrderApi__Business_Group__c = :busGroup.Id AND OrderApi__Is_Closed__c = FALSE];
        System.assertNotEquals(batches, null);
        System.assertEquals(1, batches.size());
        System.assertEquals(1, batches[0].OrderApi__Actual_Count__c);

        List<OrderApi__Receipt__c> receipts = [SELECT Id, OrderApi__Batch__c, OrderApi__Applied_Amount__c FROM OrderApi__Receipt__c];
        System.assertNotEquals(receipts, null);
        System.assertEquals(1, receipts.size());
        System.assertEquals(receipts[0].OrderApi__Batch__c, batches[0].Id);
        System.assertEquals(receipts[0].OrderApi__Applied_Amount__c, batches[0].OrderApi__Actual_Amount__c);
    }
    private static List<FS_Accounting_Batch_Settings__mdt> overrideMetadataSettingsPortalBatching() {

        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>();
        OrderApi__Business_Group__c busGroup = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name = :TEST1_STRING];
        User testUser = [SELECT Id,ProfileId FROM User WHERE LastName = :CONTACT_NAME_STRING];
        OrderApi__Payment_Gateway__c paymentGateWay = [SELECT Id FROM OrderApi__Payment_Gateway__c WHERE Name = :'Test'];
        settings.addAll(setupTestRegSettings('Portal International Association DDMMYY', busGroup.Id, '16:30', paymentGateWay.Id, 'Check', testUser.ProfileId, 'America/New_York'));

        return settings;

    }
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<FS_Accounting_Batch_Settings__mdt> setupTestRegSettings(String nameFormat, Id businessGroupId, String cutOffTime, String paymentGatewayRecordId, String paymentType, String userProfileId, String timeZone) {
        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>{
                new FS_Accounting_Batch_Settings__mdt(
                        FS_Batch_Name_Format__c = nameFormat,
                        FS_Business_Group_Id__c = businessGroupId,
                        FS_Cutoff_Time__c = cutOffTime,
                        FS_Payment_Gateway_Record_Id__c = paymentGatewayRecordId,
                        FS_Payment_Type__c = paymentType,
                        FS_User_Profile_Id__c = userProfileId,
                        FS_Timezone__c = timeZone

                )

        };
        return settings;

    }
    @IsTest
    private static void testCreateBatchName_differentNameFormats_EnsureMMDDYYorYYYYCaseSensitiveReplaced() {
        DateTime myDateTime = DateTime.newInstanceGmt(1987, 1, 14, 23, 0, 3);
        String result1 = FS_AccountingBatchRoutingRule.createBatchName('SF Dev MM-YY-DD', myDateTime);
        String result2 = FS_AccountingBatchRoutingRule.createBatchName('SF Dev MM-DD-YYYY', myDateTime);
        String result3 = FS_AccountingBatchRoutingRule.createBatchName('SF Dev MM-dd-YYYY', myDateTime);
        String result4 = FS_AccountingBatchRoutingRule.createBatchName('SF Dev MM:DD:yy', myDateTime);
        String result5 = FS_AccountingBatchRoutingRule.createBatchName('SF Dev MMmmDDddYYYYyy', myDateTime);

        System.assertEquals('SF Dev 01-87-14', result1);
        System.assertEquals('SF Dev 01-14-1987', result2);
        System.assertEquals('SF Dev 01-dd-1987', result3);
        System.assertEquals('SF Dev 01:14:yy', result4);
        System.assertEquals('SF Dev 01mm14dd1987yy', result5);
    }

    @IsTest
    private static void getBatchNamesMap_BeforeCutoff_ExpectBatchToday() {
        OrderApi__Business_Group__c bg = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name = :TEST1_STRING];
        // for simplicity in this test we are viewing local time as GMT
        Datetime localTime = Datetime.newInstanceGmt(2021, 4, 15, 12, 0, 0);
        List<FS_Accounting_Batch_Settings__mdt> setting = setupTestRegSettings('Portal Test MMDDYYYY', bg.Id, '19:30', '', '', UserInfo.getProfileId(), 'America/New_York');
        Map<Id, String> batchNamesMap = new Map<Id, String>();
        FS_AccountingBatchRoutingRule.getBatchNamesMap(setting, batchNamesMap, localTime);
        String batchName = batchNamesMap.get(bg.Id);
        System.assert(batchName == 'Portal Test 04152021');
    }

    @IsTest
    private static void getBatchNamesMap_AfterCutoff_ExpectBatchTomorrow() {
        OrderApi__Business_Group__c bg = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name = :TEST1_STRING];

        // for simplicity in this test we are viewing local time as GMT
        Datetime localTime = Datetime.newInstanceGmt(2021, 4, 15, 18, 0, 0);
        // 18:00 GMT is 14:00 or 13:00 in Eastern Time.

        List<FS_Accounting_Batch_Settings__mdt> setting = setupTestRegSettings('Portal Test MM-DD-YYYY', bg.Id, '12:30', '', '', UserInfo.getProfileId(), 'America/New_York');
        Map<Id, String> batchNamesMap = new Map<Id, String>();

        FS_AccountingBatchRoutingRule.getBatchNamesMap(setting, batchNamesMap, localTime);

        String batchName = batchNamesMap.get(bg.Id);

        // this should be a day in the future
        System.assert(batchName == 'Portal Test 04-16-2021', 'Expected Portal Test 04-16-2021. Received: ' + batchName);

    }

    private static OrderApi__Item_Class__c createItemClass(String name, Id busGroupId) {
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(
                Name = name,
                OrderApi__Business_Group__c = busGroupId,
                OrderApi__Is_Subscription__c = false);
        return itemClass;
    }

    private static OrderApi__Item__c createItem(Id busGroupId, Id itemClassId) {
        OrderApi__Item__c item = new OrderApi__Item__c(
                Name = 'Test',
                OrderApi__Business_Group__c = busGroupId,
                OrderApi__Item_Class__c = itemClassId,
                OrderApi__Is_Subscription__c = false,
                OrderApi__Is_Active__c = true,
                OrderApi__Price__c = 120.00);
        return item;
    }
}