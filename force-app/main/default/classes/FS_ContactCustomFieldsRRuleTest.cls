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
private without sharing class FS_ContactCustomFieldsRRuleTest {
    private static final Date TODAY_DATE = System.today();
    private static final String CONTACT_STRING = 'Contact';
    @TestSetup
    private static void install() {

        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_ContactCustomFieldsRoutingRule.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(OrderApi__Subscription__c.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);
        Framework.Config.push(regObj);

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule accountJoinDateUpdate = new Framework.RoutingRule();
        accountJoinDateUpdate.apexClass = FS_ContactCustomFieldsRoutingRule.class.getName();
        accountJoinDateUpdate.namespace = '';
        accountJoinDateUpdate.isEnabled = true;
        accountJoinDateUpdate.sObjectName = 'OrderApi__Subscription__c';
        accountJoinDateUpdate.executionOrder = 45;
        rules.add(accountJoinDateUpdate);
        Framework.Config.push(rules);

        //Insert account
        Account account = new Account();
        account.Name = 'TestAccount';
        insert account;

        //Insert contact
        List<Contact> contacts = new List<Contact>();
        Contact contact = new Contact(LastName = 'TestContact',Email = 'test1@gmail.com');
        contacts.add(contact);
        Contact contact2 = new Contact(LastName = 'TestingContact',Email = 'test@gmail.com');
        contact2.FS_Ind_Original_Join_Date__c = TODAY_DATE - 100;
        contacts.add(contact2);
        insert contacts;

        //Insert Business Group
        OrderApi__Business_Group__c busGroup = new OrderApi__Business_Group__c (OrderApi__Type__c = 'test',Name = 'Test');
        insert busGroup;

        //Insert ItemClass
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c();
        itemClass.Name = 'Test';
        itemClass.OrderApi__Business_Group__c = busGroup.Id;
        itemClass.OrderApi__Is_Subscription__c = true;
        itemClass.OrderApi__Is_Subscription__c = true;
        itemClass.FS_Is_Membership__c = true;
        insert itemClass;

        //Insert Item
        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();
        OrderApi__Item__c item = new OrderApi__Item__c ();
        item.Name = 'Test1';
        item.OrderApi__Item_Class__c = itemClass.Id;
        item.OrderApi__Is_Subscription__c = true;
        item.FS_Is_Membership__c = true;
        itemList.add(item);

        OrderApi__Item__c item1 = new OrderApi__Item__c ();
        item1.Name = 'TestUpgraded';
        item1.OrderApi__Item_Class__c = itemClass.Id;
        item1.OrderApi__Is_Subscription__c = true;
        item1.FS_Is_Membership__c = true;

        itemList.add(item1);
        insert itemList;

        //Insert SubscriptionPlan
        OrderApi__Subscription_Plan__c subscriptionPlan = new OrderApi__Subscription_Plan__c ();
        subscriptionPlan.Name = 'Test plan';
        subscriptionPlan.OrderApi__Type__c = 'Termed';
        subscriptionPlan.OrderApi__Initial_Term_Months__c = 12;
        subscriptionPlan.OrderApi__Renewal_Term_Months__c =12;
        subscriptionPlan.OrderApi__Is_Active__c = true;
        subscriptionPlan.OrderApi__Grace_Period__c = 0;
        insert subscriptionPlan;
    }

    @IsTest
    static void testBehavior() {
        Test.startTest();

        Account account = [SELECT Id FROM Account WHERE Name = 'TestAccount' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE Email = 'test1@gmail.com' LIMIT 1];
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'Test1' LIMIT 1];
        OrderApi__Subscription_Plan__c subscriptionPlan= [SELECT Id,Name FROM OrderApi__Subscription_Plan__c WHERE Name = 'Test plan'];

        //Insert subscription
        OrderApi__Subscription__c oSub= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,
                OrderApi__Account__c= account.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Status__c = 'Active',
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364)
        );

        insert oSub;

        OrderApi__Renewal__c term = new OrderApi__Renewal__c();
        term.OrderApi__Subscription__c = oSub.Id;
        term.OrderApi__Is_Active__c = true;
        term.OrderApi__Term_Start_Date__c = TODAY_DATE;
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(364);
        insert term;

        Test.stopTest();
        Contact conData = [SELECT Id,Name,FS_Ind_Original_Join_Date__c,FS_Individual_Membership__c,
                FS_Individual_Membership_Type__c,FS_Ind_Paid_Through_Date__c FROM Contact WHERE Id =: contact.Id];

        System.assertEquals(conData.FS_Ind_Original_Join_Date__c,TODAY_DATE);
        System.assertEquals(conData.FS_Individual_Membership__c,oSub.Id);
        System.assertEquals(conData.FS_Ind_Paid_Through_Date__c,oSub.OrderApi__Paid_Through_Date__c);

    }

    @IsTest
    static void renewExpiredMembership() {
        Test.startTest();

        Account account = [SELECT Id FROM Account WHERE Name = 'TestAccount' LIMIT 1];
        Contact contact = [SELECT Id,FS_Ind_Original_Join_Date__c FROM Contact WHERE Email = 'test1@gmail.com' LIMIT 1];
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'Test1' LIMIT 1];
        OrderApi__Subscription_Plan__c subscriptionPlan= [SELECT Id,Name FROM OrderApi__Subscription_Plan__c WHERE Name = 'Test plan'];

        contact.FS_Ind_Original_Join_Date__c = TODAY_DATE.addDays(354);
        update contact;

        //Insert subscription
        OrderApi__Subscription__c oSub= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364),
                OrderApi__Status__c = 'Active');

        insert oSub;

        OrderApi__Renewal__c term = new OrderApi__Renewal__c();
        term.OrderApi__Subscription__c = oSub.Id;
        term.OrderApi__Contact__c = contact.Id;
        term.OrderApi__Is_Active__c = true;
        term.OrderApi__Term_Start_Date__c = TODAY_DATE;
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(364);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(400);
        insert term;

        term.OrderApi__Term_Start_Date__c = TODAY_DATE.addDays(-350);
        term.OrderApi__Is_Active__c = false;
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(-150);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(-100);
        update term;

        oSub.OrderApi__Status__c = 'Expired';
        update oSub;

        OrderApi__Renewal__c activeTerm = new OrderApi__Renewal__c();
        activeTerm.OrderApi__Subscription__c = oSub.Id;
        activeTerm.OrderApi__Is_Active__c = true;
        activeTerm.OrderApi__Contact__c = contact.Id;
        activeTerm.OrderApi__Term_Start_Date__c = TODAY_DATE;
        activeTerm.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(365);
        activeTerm.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(425);
        insert activeTerm;
        oSub.OrderApi__Status__c = 'Active';
        oSub.OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(365);
        oSub.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(425);
        update oSub;

        Test.stopTest();

        Contact conData = [SELECT Id,Name,FS_Ind_Original_Join_Date__c,FS_Individual_Membership__c,
                FS_Individual_Membership_Type__c,FS_Ind_Paid_Through_Date__c,FS_Individual_Rejoin_Date__c
                FROM Contact WHERE Id =: contact.Id];

        System.assertEquals(conData.FS_Individual_Membership__c,oSub.Id);
        System.assertEquals(conData.FS_Individual_Rejoin_Date__c,TODAY_DATE);
        System.assertEquals(conData.FS_Ind_Paid_Through_Date__c,oSub.OrderApi__Paid_Through_Date__c);
    }

    @IsTest
    static void upgradedSubscription() {
        Test.startTest();

        Account account = [SELECT Id FROM Account WHERE Name = 'TestAccount' LIMIT 1];
        Contact contact = [SELECT Id,FS_Ind_Original_Join_Date__c FROM Contact WHERE Email = 'test1@gmail.com' LIMIT 1];
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'Test1' LIMIT 1];
        OrderApi__Item__c upgradedItem = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'TestUpgraded' LIMIT 1];
        OrderApi__Subscription_Plan__c subscriptionPlan= [SELECT Id,Name FROM OrderApi__Subscription_Plan__c WHERE Name = 'Test plan'];

        //Insert subscription
        OrderApi__Subscription__c oSub= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364),
                OrderApi__Status__c = 'Active');

        insert oSub;

        OrderApi__Renewal__c term = new OrderApi__Renewal__c();
        term.OrderApi__Subscription__c = oSub.Id;
        term.OrderApi__Is_Active__c = true;
        term.OrderApi__Term_Start_Date__c = TODAY_DATE.addDays(-100);
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(204);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(264);
        insert term;

        contact.FS_Ind_Original_Join_Date__c = TODAY_DATE.addDays(204);
        update contact;

        //Insert subscription
        OrderApi__Subscription__c oSub1= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = upgradedItem.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364),
                OrderApi__Status__c = 'Active');

        insert oSub1;

        OrderApi__Renewal__c term1 = new OrderApi__Renewal__c();
        term1.OrderApi__Subscription__c = oSub1.Id;
        term1.OrderApi__Is_Active__c = true;
        term1.OrderApi__Term_Start_Date__c = TODAY_DATE;
        term1.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(364);
        term1.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(424);
        insert term1;

        Test.stopTest();

        Contact conData = [SELECT Id,Name,FS_Ind_Original_Join_Date__c,FS_Individual_Membership__c,
                FS_Individual_Membership_Type__c,FS_Ind_Paid_Through_Date__c,FS_Individual_Rejoin_Date__c
        FROM Contact WHERE Id =: contact.Id];

        System.assertEquals(conData.FS_Individual_Membership__c,oSub.Id);
        System.assertEquals(conData.FS_Ind_Paid_Through_Date__c,oSub.OrderApi__Paid_Through_Date__c);

    }
    @IsTest
    static void membershipExpiryToActive() {
        Test.startTest();

        Account account = [SELECT Id FROM Account WHERE Name = 'TestAccount' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE Email = 'test@gmail.com' LIMIT 1];
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'Test1' LIMIT 1];
        OrderApi__Item__c upgradedItem = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'TestUpgraded' LIMIT 1];
        OrderApi__Subscription_Plan__c subscriptionPlan= [SELECT Id,Name FROM OrderApi__Subscription_Plan__c WHERE Name = 'Test plan'];

        //Insert subscription
        OrderApi__Subscription__c oSub= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(64),
                OrderApi__Status__c = 'Active');

        insert oSub;

        OrderApi__Renewal__c term = new OrderApi__Renewal__c();
        term.OrderApi__Subscription__c = oSub.Id;
        term.OrderApi__Is_Active__c = true;
        term.OrderApi__Term_Start_Date__c = TODAY_DATE.addDays(-360);
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(64);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(124);
        insert term;

        term.OrderApi__Is_Active__c = false;
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(-70);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(-10);
        update term;

        oSub.OrderApi__Status__c = 'Expired';
        update oSub;

        //Insert subscription
        OrderApi__Subscription__c oSub1= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = upgradedItem.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364),
                OrderApi__Activated_Date__c = TODAY_DATE,
                OrderApi__Status__c = 'Active');

        insert oSub1;

        OrderApi__Renewal__c term1 = new OrderApi__Renewal__c();
        term1.OrderApi__Subscription__c = oSub1.Id;
        term1.OrderApi__Is_Active__c = true;
        term1.OrderApi__Term_Start_Date__c = TODAY_DATE;
        term1.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(364);
        term1.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(424);
        insert term1;

        Test.stopTest();

        Contact conData = [SELECT Id,Name,FS_Ind_Original_Join_Date__c,FS_Individual_Membership__c,
                FS_Individual_Membership_Type__c,FS_Ind_Paid_Through_Date__c,FS_Individual_Rejoin_Date__c
        FROM Contact WHERE Id =: contact.Id];

        System.assertEquals(conData.FS_Individual_Membership__c,oSub1.Id);
        System.assertEquals(conData.FS_Individual_Rejoin_Date__c,oSub1.OrderApi__Activated_Date__c);
        System.assertEquals(conData.FS_Ind_Paid_Through_Date__c,oSub1.OrderApi__Paid_Through_Date__c);
    }

    @IsTest
    static void pendingMembership() {
        Test.startTest();

        Account account = [SELECT Id FROM Account WHERE Name = 'TestAccount' LIMIT 1];
        Contact contact = [SELECT Id FROM Contact WHERE Email = 'test@gmail.com' LIMIT 1];
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test' LIMIT 1];
        OrderApi__Item__c item = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'Test1' LIMIT 1];
        OrderApi__Item__c upgradedItem = [SELECT Id,Name FROM OrderApi__Item__c WHERE Name = 'TestUpgraded' LIMIT 1];
        OrderApi__Subscription_Plan__c subscriptionPlan= [SELECT Id,Name FROM OrderApi__Subscription_Plan__c WHERE Name = 'Test plan'];

        //Insert subscription
        OrderApi__Subscription__c oSub= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(64),
                OrderApi__Status__c = 'Active');

        insert oSub;

        OrderApi__Renewal__c term = new OrderApi__Renewal__c();
        term.OrderApi__Subscription__c = oSub.Id;
        term.OrderApi__Is_Active__c = true;
        term.OrderApi__Term_Start_Date__c = TODAY_DATE.addDays(-300);
        term.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(64);
        term.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(124);
        insert term;

        //Insert subscription
        OrderApi__Subscription__c oSub1= new OrderApi__Subscription__c(OrderApi__Contact__c=contact.Id ,OrderApi__Account__c= account.Id,
                OrderApi__Item__c = upgradedItem.Id,
                OrderApi__Business_Group__c= busGroup.Id,
                OrderApi__Entity__c = CONTACT_STRING,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Paid_Through_Date__c = TODAY_DATE.addDays(364),
                OrderApi__Activated_Date__c = TODAY_DATE,
                OrderApi__Status__c = 'Pending');

        insert oSub1;

        OrderApi__Renewal__c term1 = new OrderApi__Renewal__c();
        term1.OrderApi__Subscription__c = oSub1.Id;
        term1.OrderApi__Is_Active__c = true;
        term1.OrderApi__Term_Start_Date__c = TODAY_DATE;
        term1.OrderApi__Term_End_Date__c = TODAY_DATE.addDays(364);
        term1.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addDays(424);
        insert term1;

        Test.stopTest();

        Contact conData = [SELECT Id,Name,FS_Ind_Original_Join_Date__c,FS_Individual_Membership__c,
                FS_Individual_Membership_Type__c,FS_Ind_Paid_Through_Date__c,FS_Individual_Rejoin_Date__c
        FROM Contact WHERE Id =: contact.Id];
        System.assertEquals(conData.FS_Ind_Paid_Through_Date__c,oSub1.OrderApi__Paid_Through_Date__c);
    }
}