/**
 * Created by Jason Cookman on 5/2/22.
 */
@IsTest
public without sharing class FS_CGMTScheduledCreatorTest {
    private static final String BUSINESS_GROUP_NAME_STRING = 'Test Business Group';
    private static final String COMM_GROUP_NAME_STRING = 'fusionSpan Council';
    private static final String CONTACT_LAST_NAME = 'TestContactFSTermRR';
    private static final String ACCOUNT_NAME = 'testAccountFSTermRR';
    private static final Date TODAY_DATE = System.today();

    @TestSetup
    private static void setUpForTest() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        new FS_CGM_Term_InstallationScripts().onInstall(null);

        // ensure no terms are created unless we explicitly create them ourselves
        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);

        createAccount(ACCOUNT_NAME);
        Contact con = createContact('Testing', CONTACT_LAST_NAME);
        OrderApi__Business_Group__c busGroup = createBusinessGroup();
        OrderApi__Payment_Terms__c paymentTerms = createPaymentTerms();
        OrderApi__Subscription_Plan__c subscriptionPlan = createSubscriptionPlan(paymentTerms, busGroup);
        PagesApi__Site__c site = createCommunitySite(busGroup);
        PagesApi__Community_Group__c commGroup = createCommunityGroup(site, COMM_GROUP_NAME_STRING);
        createSectionItem(busGroup, commGroup);
        OrderApi__Item_Class__c itemClass = createItemClass(busGroup);
        OrderApi__Item__c membershipItem = createSubscriptionItem(busGroup, itemClass);
        createSubscription(con, membershipItem, subscriptionPlan);
    }
//User story 1 Scenario 1 Test case 1
    @IsTest
    private static void testNewSubscriptionDeferred_ExpectCommGroupMemberAndTermCreated() {
        FS_TermRoutingRule.runDeferredJob = true; // this fires the FS_CGMTScheduledCreator class
        Account acc = getTestAccount();
        Contact con = getTestContact();
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :BUSINESS_GROUP_NAME_STRING];
        OrderApi__Subscription_Plan__c subscriptionPlan = [SELECT Id FROM OrderApi__Subscription_Plan__c WHERE Name = '1 Year' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id,OrderApi__Item_Class__c FROM OrderApi__Item__c WHERE Name = 'Test section Item' LIMIT 1];
        OrderApi__Item_Class__c itemClass = [SELECT Id FROM OrderApi__Item_Class__c WHERE Name = 'TestSubscription Item class' LIMIT 1];

        OrderApi__Item__c membershipItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'TestSubscription Item' LIMIT 1];

        createSubscriptionPlanItemLink(subscriptionPlan, membershipItem);

        //Create sales order for user to checkout
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        OrderApi__Sales_Order_Line__c orderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        soLineList.add(orderLine);
        soLineList.add(orderLine2);
        insert soLineList;

        Test.startTest();

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        Date today = Date.today();
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Contact__c = salesOrder.OrderApi__Contact__c,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id, OrderApi__Status__c = 'Active',
                OrderApi__Activated_Date__c = today,
                OrderApi__Account__c = acc.Id,
                OrderApi__Item_Class__c = itemClass.Id);

        insert sub;

        OrderApi__Renewal__c renewal = new OrderApi__Renewal__c(
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Term_Start_Date__c = Date.newInstance(today.year(), 1,1),
                OrderApi__Term_End_Date__c = Date.newInstance(today.year(), 12,31),
                OrderApi__Is_Active__c = true,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sales_Order_Line__c = orderLine2.Id,
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id
        );
        insert renewal;

        Database.executeBatch(new FS_CGMTScheduledCreator());


        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> membersList = [
                SELECT Id,PagesApi__Contact__c,PagesApi__Account__c
                FROM PagesApi__Community_Group_Member__c
        ];

        List<FS_Community_Group_Member_Term__c> termsList = [
                SELECT Id,FS_Community_Group_Member__c
                FROM FS_Community_Group_Member_Term__c
        ];

        List<OrderApi__Renewal__c> termsShouldConvert = [
                SELECT Id
                FROM OrderApi__Renewal__c
        ];
        System.assertEquals(1, termsList.size());
        System.assertEquals(1, membersList.size());
        System.assertNotEquals(termsShouldConvert.size(), 0);
        System.assertEquals(1, membersList.size());
        System.assertEquals(membersList[0].Id, termsList[0].FS_Community_Group_Member__c);
        System.assertEquals(con.Id, membersList[0].PagesApi__Contact__c);
    }
    //User story 1 Scenario 1 Test case 2
    @IsTest
    private static void testSubItemWithNonSectionItemDeferred_ExpectNoCGMCreated() {
        FS_TermRoutingRule.runDeferredJob = true; // this fires the FS_CGMTScheduledCreator class

        Account acc = getTestAccount();
        Contact con = getTestContact();
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :BUSINESS_GROUP_NAME_STRING];
        OrderApi__Subscription_Plan__c subscriptionPlan = [SELECT Id FROM OrderApi__Subscription_Plan__c WHERE Name = '1 Year' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id,OrderApi__Item_Class__c FROM OrderApi__Item__c WHERE Name = 'Test section Item' LIMIT 1];
        OrderApi__Item_Class__c itemClass = [SELECT Id FROM OrderApi__Item_Class__c WHERE Name = 'TestSubscription Item class' LIMIT 1];

        OrderApi__Item__c membershipItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'TestSubscription Item' LIMIT 1];

        createSubscriptionPlanItemLink(subscriptionPlan, membershipItem);
        //updating LinkedCommunityGroup member field on sectionItem = null
        sectionItem.FS_Linked_Community_Group__c = null;
        update sectionItem;

        //Create sales order for user to checkout
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        OrderApi__Sales_Order_Line__c orderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        soLineList.add(orderLine);
        soLineList.add(orderLine2);
        insert soLineList;

        Test.startTest();

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        Date today = Date.today();
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Contact__c = salesOrder.OrderApi__Contact__c,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id, OrderApi__Status__c = 'Active',
                OrderApi__Activated_Date__c = today,
                OrderApi__Account__c = acc.Id,
                OrderApi__Item_Class__c = itemClass.Id);

        insert sub;

        OrderApi__Renewal__c renewal = new OrderApi__Renewal__c(
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Term_Start_Date__c = Date.newInstance(today.year(), 1,1),
                OrderApi__Term_End_Date__c = Date.newInstance(today.year(), 12,31),
                OrderApi__Is_Active__c = true,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sales_Order_Line__c = orderLine2.Id,
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id
        );
        insert renewal;
        Database.executeBatch(new FS_CGMTScheduledCreator());

        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> membersList = [
                SELECT Id,PagesApi__Contact__c,PagesApi__Account__c
                FROM PagesApi__Community_Group_Member__c
        ];

        List<FS_Community_Group_Member_Term__c> termsList = [
                SELECT Id,FS_Community_Group_Member__c
                FROM FS_Community_Group_Member_Term__c
        ];

        List<OrderApi__Renewal__c> termsShouldConvert = [
                SELECT Id
                FROM OrderApi__Renewal__c
        ];

        System.assertNotEquals(termsShouldConvert.size(), 0);
        System.assertEquals(0, membersList.size());
        System.assertEquals(0, termsList.size());

    }
    //User story 1 Scenario 1 Test case 3
    @IsTest
    private static void testNonSubItemWithSectionItemDeferred_ExpectNoCGMCreated() {
        FS_TermRoutingRule.runDeferredJob = true; // this fires the FS_CGMTScheduledCreator class

        Account acc = getTestAccount();
        Contact con = getTestContact();
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :BUSINESS_GROUP_NAME_STRING];
        OrderApi__Subscription_Plan__c subscriptionPlan = [SELECT Id FROM OrderApi__Subscription_Plan__c WHERE Name = '1 Year' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id,OrderApi__Item_Class__c FROM OrderApi__Item__c WHERE Name = 'Test section Item' LIMIT 1];
        OrderApi__Item_Class__c itemClass = [SELECT Id FROM OrderApi__Item_Class__c WHERE Name = 'TestSubscription Item class' LIMIT 1];

        OrderApi__Item__c membershipItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'TestSubscription Item' LIMIT 1];

        createSubscriptionPlanItemLink(subscriptionPlan, membershipItem);
        //updating FS_Is_Membership__c field on the Item Class to false
        itemClass.FS_Is_Membership__c = false;
        update itemClass;
        //updating FS_Is_Membership__c field on the Item to false
        membershipItem.FS_Is_Membership__c = false;
        update membershipItem;

        //Create sales order for user to checkout
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        OrderApi__Sales_Order_Line__c orderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        soLineList.add(orderLine);
        soLineList.add(orderLine2);
        insert soLineList;

        Test.startTest();

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        Date today = Date.today();
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Contact__c = salesOrder.OrderApi__Contact__c,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id, OrderApi__Status__c = 'Active',
                OrderApi__Activated_Date__c = today,
                OrderApi__Account__c = acc.Id,
                OrderApi__Item_Class__c = itemClass.Id);

        insert sub;

        OrderApi__Renewal__c renewal = new OrderApi__Renewal__c(
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Term_Start_Date__c = Date.newInstance(today.year(), 1,1),
                OrderApi__Term_End_Date__c = Date.newInstance(today.year(), 12,31),
                OrderApi__Is_Active__c = true,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sales_Order_Line__c = orderLine2.Id,
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id
        );
        insert renewal;
        Database.executeBatch(new FS_CGMTScheduledCreator());

        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> membersList = [
                SELECT Id,PagesApi__Contact__c,PagesApi__Account__c
                FROM PagesApi__Community_Group_Member__c
        ];

        List<FS_Community_Group_Member_Term__c> termsList = [
                SELECT Id,FS_Community_Group_Member__c
                FROM FS_Community_Group_Member_Term__c
        ];

        List<OrderApi__Renewal__c> termsShouldConvert = [
                SELECT Id
                FROM OrderApi__Renewal__c
        ];

        System.assertNotEquals(termsShouldConvert.size(), 0);
        System.assertEquals(0, membersList.size());
        System.assertEquals(0, termsList.size());
    }
    //User story 1 Scenario 1 Test case 4
    @IsTest
    private static void testNonSubItemWithNonSectionItemDeferred_ExpectNoCGMCreated() {
        FS_TermRoutingRule.runDeferredJob = true; // this fires the FS_CGMTScheduledCreator class

        Account acc = getTestAccount();
        Contact con = getTestContact();
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :BUSINESS_GROUP_NAME_STRING];
        OrderApi__Subscription_Plan__c subscriptionPlan = [SELECT Id FROM OrderApi__Subscription_Plan__c WHERE Name = '1 Year' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id,OrderApi__Item_Class__c FROM OrderApi__Item__c WHERE Name = 'Test section Item' LIMIT 1];
        OrderApi__Item_Class__c itemClass = [SELECT Id FROM OrderApi__Item_Class__c WHERE Name = 'TestSubscription Item class' LIMIT 1];

        OrderApi__Item__c membershipItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'TestSubscription Item' LIMIT 1];
        createSubscriptionPlanItemLink(subscriptionPlan, membershipItem);
        //updating FS_Is_Membership__c field on the Item Class to false
        itemClass.FS_Is_Membership__c = false;
        update itemClass;
        //updating FS_Is_Membership__c field on the Item to false
        membershipItem.FS_Is_Membership__c = false;
        update membershipItem;

        //updating LinkedCommunityGroup Field on the Section Item to null
        sectionItem.FS_Linked_Community_Group__c = null;
        update sectionItem;

        //Create sales order for user to checkout
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        OrderApi__Sales_Order_Line__c orderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id
        );
        soLineList.add(orderLine);
        soLineList.add(orderLine2);
        insert soLineList;

        Test.startTest();

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        Date today = Date.today();
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Contact__c = salesOrder.OrderApi__Contact__c,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id, OrderApi__Status__c = 'Active',
                OrderApi__Activated_Date__c = today,
                OrderApi__Account__c = acc.Id,
                OrderApi__Item_Class__c = itemClass.Id);

        insert sub;

        OrderApi__Renewal__c renewal = new OrderApi__Renewal__c(
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Term_Start_Date__c = Date.newInstance(today.year(), 1,1),
                OrderApi__Term_End_Date__c = Date.newInstance(today.year(), 12,31),
                OrderApi__Is_Active__c = true,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sales_Order_Line__c = orderLine2.Id,
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id
        );
        insert renewal;
        Database.executeBatch(new FS_CGMTScheduledCreator());

        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> membersList = [
                SELECT Id,PagesApi__Contact__c,PagesApi__Account__c
                FROM PagesApi__Community_Group_Member__c
        ];

        List<FS_Community_Group_Member_Term__c> termsList = [
                SELECT Id,FS_Community_Group_Member__c
                FROM FS_Community_Group_Member_Term__c
        ];

        List<OrderApi__Renewal__c> termsShouldConvert = [
                SELECT Id
                FROM OrderApi__Renewal__c
        ];

        System.assertNotEquals(termsShouldConvert.size(), 0);
        System.assertEquals(0, membersList.size());
        System.assertEquals(0, termsList.size());
    }
    //User story 1 Scenario 4 test case 3
    @IsTest
    private static void testUserHavingActiveMembershipAndCGMDeferred_CreateNewSOWithSameSectionItemAndMembership_ExpectOneNewCGMTCreated() {
        FS_TermRoutingRule.runDeferredJob = true; // this fires the FS_CGMTScheduledCreator class

        Contact con = getTestContact();
        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = :BUSINESS_GROUP_NAME_STRING];
        OrderApi__Subscription_Plan__c subscriptionPlan = [SELECT Id FROM OrderApi__Subscription_Plan__c WHERE Name = '1 Year' LIMIT 1];
        PagesApi__Community_Group__c commGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = :COMM_GROUP_NAME_STRING LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id,OrderApi__Item_Class__c FROM OrderApi__Item__c WHERE Name = 'Test section Item' LIMIT 1];
        OrderApi__Item_Class__c itemClass = [SELECT Id FROM OrderApi__Item_Class__c WHERE Name = 'TestSubscription Item class' LIMIT 1];

        OrderApi__Item__c membershipItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'TestSubscription Item' LIMIT 1];

        OrderApi__Subscription__c sub = [SELECT Id FROM OrderApi__Subscription__c WHERE OrderApi__Item__c = :membershipItem.Id LIMIT 1];
        Test.startTest();

        OrderApi__Renewal__c termToUse = new OrderApi__Renewal__c(
                OrderApi__Term_Start_Date__c = TODAY_DATE.addDays(-30), OrderApi__Term_End_Date__c = TODAY_DATE.addYears(1), OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addDays(10),
                OrderApi__Entity__c = 'Contact', OrderApi__Item__c = membershipItem.Id, OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Subscription__c = sub.Id, OrderApi__Contact__c = con.Id, OrderApi__Is_Active__c = true
        );
        insert termToUse;

        // ensure no terms are created unless we explicitly create them ourselves
        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);

        PagesApi__Community_Group_Member__c member = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = commGroup.Id, PagesApi__Contact__c = con.Id, PagesApi__Is_Active__c = true,
                FS_Start_Date__c = TODAY_DATE.addDays(-30), FS_End_Date__c = TODAY_DATE.addYears(1), FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(1)
        );
        insert member;
        FS_Community_Group_Member_Term__c cgmTerm = new FS_Community_Group_Member_Term__c(FS_Community_Group_Member__c = member.Id,
                FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-30), FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1),
                FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(1));
        insert cgmTerm;

        //Create sales order for user to checkout
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = sectionItem.OrderApi__Item_Class__c,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id
        );
        OrderApi__Sales_Order_Line__c orderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = membershipItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Renewal__c = true,
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Subscription_Start_Date__c = TODAY_DATE.addYears(1),
                OrderApi__Activation_Date__c = TODAY_DATE.addYears(1),
                OrderApi__End_Date__c = TODAY_DATE.addYears(2),
                OrderApi__Auto_Calculate_Activation_Date__c = true
        );
        soLineList.add(orderLine);
        soLineList.add(orderLine2);
        insert soLineList;

        Framework.Dispatcher.disableTriggerInContext.put('OrderApi__Sales_Order__c', true);
        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        OrderApi__Renewal__c membershipTerms = new OrderApi__Renewal__c(OrderApi__Term_Start_Date__c = TODAY_DATE,
                OrderApi__Term_End_Date__c = TODAY_DATE.addYears(1),
                OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(1),
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Subscription__c = sub.Id,
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Contact__c = con.Id, OrderApi__Is_Active__c = true);
        insert membershipTerms;
        Database.executeBatch(new FS_CGMTScheduledCreator());

        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r Order By FS_CGM_Term_Grace_Period_End_Date__c Desc) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 1);
        System.assertEquals(membershipTerms.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(membershipTerms.OrderApi__Term_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(membershipTerms.OrderApi__Grace_Period_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);



    }
    private static Contact createContact(String firstName, String lastName) {
        Contact con = new Contact(FirstName = firstName, LastName = lastName);
        insert con;
        return con;
    }

    private static Account createAccount(String nameString) {
        Account acc = new Account(Name = nameString);
        insert acc;
        return acc;
    }

    private static Account getTestAccount() {
        return [SELECT Id, Name FROM Account WHERE Name = :ACCOUNT_NAME];
    }

    private static Contact getTestContact() {
        return [SELECT Id, Name, FirstName, LastName FROM Contact WHERE LastName = :CONTACT_LAST_NAME];
    }
    private static OrderApi__Business_Group__c createBusinessGroup() {
        OrderApi__Business_Group__c busGroup = new OrderApi__Business_Group__c(Name = BUSINESS_GROUP_NAME_STRING);
        insert busGroup;
        return busGroup;
    }
    private static OrderApi__Item_Class__c createItemClass(OrderApi__Business_Group__c busGroup) {
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(Name = 'TestSubscription Item class',
                OrderApi__Business_Group__c = busGroup.Id, OrderApi__Is_Subscription__c = true, FS_Is_Membership__c = true);
        insert itemClass;
        return itemClass;
    }

    private static OrderApi__Payment_Terms__c createPaymentTerms() {
        OrderApi__Payment_Terms__c paymentTerms = new OrderApi__Payment_Terms__c(Name = 'Due on Receipt',
                OrderApi__Display_Name__c = 'Due at the time of Receipt',
                OrderApi__Display_Message__c = 'Please remit payment upon receipt of this invoice.',
                OrderApi__Variable__c = 0);
        insert paymentTerms;
        return paymentTerms;
    }

    private static OrderApi__Subscription_Plan__c createSubscriptionPlan(OrderApi__Payment_Terms__c paymentTerms, OrderApi__Business_Group__c busGroup) {
        OrderApi__Subscription_Plan__c subscriptionPlan = new OrderApi__Subscription_Plan__c(
                Name = '1 Year',
                OrderApi__Type__c = 'Termed', OrderApi__Grace_Period__c = 90, OrderApi__Initial_Term_Months__c = 12,
                OrderApi__Renewal_Term_Months__c = 12,
                OrderApi__Calendar_End_Day__c = '31',
                OrderApi__Calendar_End_Month__c = '12-Dec', OrderApi__Enable_Proration__c = true,
                OrderApi__Proration_Rule__c = 'Bi-Annually',
                OrderApi__Invoice_Days_Variable__c = 31, OrderApi__Auto_Renew_Option__c = 'Enabled',
                OrderApi__Payment_Terms__c = paymentTerms.Id, OrderApi__Bill_Cycle__c = 'AUTO',
                OrderApi__Business_Group__c = busGroup.Id, OrderApi__Is_Active__c = true
        );
        insert subscriptionPlan;
        return subscriptionPlan;
    }

    private static OrderApi__Item__c createSectionItem(OrderApi__Business_Group__c busGroup, PagesApi__Community_Group__c commGroup) {
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(Name = 'TestSection Item class',
                OrderApi__Business_Group__c = busGroup.Id);
        insert itemClass;
        OrderApi__Item__c item = new OrderApi__Item__c(Name = 'Test section Item',
                OrderApi__Business_Group__c = busGroup.Id,
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Is_Active__c = true, OrderApi__Price__c = 0,
                FS_Linked_Community_Group__c = commGroup.Id);
        insert item;
        return item;
    }
    private static PagesApi__Site__c createCommunitySite(OrderApi__Business_Group__c busGroup) {

        PagesApi__Site__c site = new PagesApi__Site__c(
                Name = 'Test Site',
                OrderApi__Business_Group__c = busGroup.Id
        );

        insert site;
        return site;
    }

    private static PagesApi__Community_Group_Member__c createCommGroupMember(PagesApi__Community_Group__c commGroup, Contact con, Account acc) {
        PagesApi__Community_Group_Member__c commGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = commGroup.Id,
                PagesApi__Contact__c = con.Id
        );
        insert commGroupMember;
        return commGroupMember;
    }
    private static PagesApi__Community_Group__c createCommunityGroup(PagesApi__Site__c site, String name) {

        PagesApi__Community_Group__c commGroup = new PagesApi__Community_Group__c(
                Name = name,
                PagesApi__Enable_Members__c = true,
                PagesApi__Privacy_Setting__c = 'Public',
                PagesApi__Is_Published__c = true,
                PagesApi__Site__c = site.Id
        );
        insert commGroup;
        return commGroup;
    }
    private static OrderApi__Item__c createSubscriptionItem(OrderApi__Business_Group__c busGroup, OrderApi__Item_Class__c itemClass) {

        OrderApi__Item__c item = new OrderApi__Item__c(Name = 'TestSubscription Item',
                OrderApi__Business_Group__c = busGroup.Id,
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Is_Active__c = false, OrderApi__Price__c = 0,
                OrderApi__Is_Subscription__c = true,
                FS_Is_Membership__c = true);
        insert item;
        return item;
    }

    private static OrderApi__Item_Subscription_Plan__c createSubscriptionPlanItemLink(OrderApi__Subscription_Plan__c subPlan, OrderApi__Item__c item) {

        OrderApi__Item_Subscription_Plan__c subPlanLink = new OrderApi__Item_Subscription_Plan__c(
                OrderApi__Subscription_Plan__c = subPlan.Id,
                OrderApi__Item__c = item.Id, OrderApi__Is_Default__c = true
        );
        insert subPlanLink;
        item.OrderApi__Is_Active__c = true;
        update item;
        return subPlanLink;
    }
    private static OrderApi__Subscription__c createSubscription(Contact con, OrderApi__Item__c membershipItem, OrderApi__Subscription_Plan__c subscriptionPlan) {
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Item__c = membershipItem.Id, OrderApi__Is_Active__c = true, OrderApi__Contact__c = con.Id, OrderApi__Entity__c = 'Contact',
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id, OrderApi__Status__c = 'Active');
        insert sub;
        return sub;
    }
}