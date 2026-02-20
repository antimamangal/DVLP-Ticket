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
@SuppressWarnings('PMD.ApexDoc')
@IsTest
private class FS_SalesOrderRoutingRuleTest {
    private static final Date TODAY_DATE = System.today();

    @TestSetup
    private static void install() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        new FS_CGM_Term_InstallationScripts().onInstall(null);

        // ensure no terms are created unless we explicitly create them ourselves
        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);

        //Inserting Account
        Account acc = new Account(Name = 'Test');
        insert acc;

        //Inserting Contact
        Contact con = new Contact(FirstName = 'Contact', LastName = 'Test', Email = 'test@fusionspan.com', AccountId = acc.Id);
        insert con;

        //Inserting Business Group
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'test');
        insert businessGroup;

        //Inserting Community Group
        PagesApi__Community_Group__c communityGroup = new PagesApi__Community_Group__c(Name = 'Test Group',
                PagesApi__Type__c = 'Section');
        insert communityGroup;

        //Inserting Community Group2
        PagesApi__Community_Group__c communityGroup2 = new PagesApi__Community_Group__c(Name = 'Test Sub Group',
                PagesApi__Type__c = 'Section');
        insert communityGroup2;

        //Inserting item class
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(Name = 'Test Item Class', OrderApi__Is_Subscription__c = true, FS_Is_Membership__c = true);
        insert itemClass;

        //Inserting Membership Item
        OrderApi__Item__c item = new OrderApi__Item__c(Name = 'Test Item', OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Is_Subscription__c = true, OrderApi__Price__c = 1,
                OrderApi__Business_Group__c = businessGroup.Id, FS_Is_Membership__c = true);
        insert item;

        //Inserting Subscription Plan
        OrderApi__Subscription_Plan__c subPlan = new OrderApi__Subscription_Plan__c(Name = 'Test Sub Plan', OrderApi__Type__c = 'Termed',
                OrderApi__Grace_Period__c = 90, OrderApi__Initial_Term_Months__c = 12,
                OrderApi__Renewal_Term_Months__c = 12,
                OrderApi__Calendar_End_Day__c = '31',
                OrderApi__Calendar_End_Month__c = '12-Dec',
                OrderApi__Invoice_Days_Variable__c = 31,
                OrderApi__Bill_Cycle__c = 'AUTO', OrderApi__Business_Group__c = businessGroup.Id, OrderApi__Is_Active__c = true);
        insert subPlan;

        //Inserting Subscription Sub Plan
        OrderApi__Item_Subscription_Plan__c itemSubPlan = new OrderApi__Item_Subscription_Plan__c(OrderApi__Item__c = item.Id,
                OrderApi__Subscription_Plan__c = subPlan.Id,
                OrderApi__Is_Default__c = true);
        insert itemSubPlan;

        //Updating Item as Active
        item.OrderApi__Is_Active__c = true;
        update item;

        //Inserting  Section Item class
        OrderApi__Item_Class__c itemClass2 = new OrderApi__Item_Class__c(Name = 'Section Dues');
        insert itemClass2;

        //Inserting Section Item
        OrderApi__Item__c sectionItem = new OrderApi__Item__c(Name = 'Test Membership Section', OrderApi__Item_Class__c = itemClass2.Id,
                FS_Linked_Community_Group__c = communityGroup.Id, OrderApi__Is_Active__c = true, OrderApi__Business_Group__c = businessGroup.Id);
        insert sectionItem;
        //Inserting section Item2
        OrderApi__Item__c sectionItemOne = new OrderApi__Item__c(Name = 'TestSection', OrderApi__Item_Class__c = itemClass2.Id,
                FS_Linked_Community_Group__c = communityGroup2.Id, OrderApi__Is_Active__c = true, OrderApi__Business_Group__c = businessGroup.Id);
        insert sectionItemOne;

        //Inserting subscription
        OrderApi__Subscription__c sub = new OrderApi__Subscription__c(
                OrderApi__Item__c = itemSubPlan.OrderApi__Item__c, OrderApi__Is_Active__c = true, OrderApi__Contact__c = con.Id, OrderApi__Entity__c = 'Contact',
                OrderApi__Subscription_Plan__c = itemSubPlan.OrderApi__Subscription_Plan__c, OrderApi__Status__c = 'Active');
        insert sub;

        //Inserting Renewal Term
        OrderApi__Renewal__c termToUse = new OrderApi__Renewal__c(
                OrderApi__Term_Start_Date__c = TODAY_DATE, OrderApi__Term_End_Date__c = TODAY_DATE.addYears(1), OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3),
                OrderApi__Entity__c = 'Contact', OrderApi__Item__c = itemSubPlan.OrderApi__Item__c, OrderApi__Subscription_Plan__c = itemSubPlan.OrderApi__Subscription_Plan__c,
                OrderApi__Subscription__c = sub.Id, OrderApi__Contact__c = con.Id, OrderApi__Is_Active__c = true
        );
        insert termToUse;

        //Inserting Sales order
        OrderApi__Sales_Order__c so = new OrderApi__Sales_Order__c(
                OrderApi__Contact__c = con.Id, OrderApi__Entity__c = 'Contact', OrderApi__Is_Closed__c = false);
        insert so;

        //Inserting Sales order Line
        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = so.Id, OrderApi__Contact__c = con.Id,
                OrderApi__Item__c = sectionItem.Id);
        insert soLine;
    }
    //Scenario 2 test case1
    @IsTest
    private static void testUserNotHavingActiveMembership_CreateNewSOWithSectionItem_ExpectNoCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];

        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        termToUse.OrderApi__Term_Start_Date__c = TODAY_DATE.addYears(-2);
        termToUse.OrderApi__Term_End_Date__c = TODAY_DATE.addYears(-1);
        termToUse.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addMonths(-10);
        update termToUse;

        sub.OrderApi__Current_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        sub.OrderApi__Current_Term_End_Date__c = TODAY_DATE.addYears(-1);
        sub.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addMonths(-10);
        update sub;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTermsList = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c];
        System.assertEquals(communityGroupMemberTermsList.size(), 0);
    }
    //Scenario 2 Test case 2
    @IsTest
    private static void testUserNotHavingActiveMembership_CreateNewSOWithNonSectionItem_ExpectNoCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'Test Membership Section'];
        sectionItem.FS_Linked_Community_Group__c = null;
        update sectionItem;
        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        termToUse.OrderApi__Term_Start_Date__c = TODAY_DATE.addYears(-2);
        termToUse.OrderApi__Term_End_Date__c = TODAY_DATE.addYears(-1);
        termToUse.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addMonths(-10);
        update termToUse;

        sub.OrderApi__Current_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        sub.OrderApi__Current_Term_End_Date__c = TODAY_DATE.addYears(-1);
        sub.OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addMonths(-10);
        update sub;
        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTermsList = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c];
        System.assertEquals(communityGroupMemberTermsList.size(), 0);
    }
    //Scenario 3 Test case1
    @IsTest
    private static void testProcessingSectionSalesOrder_ExpectCGMCreated() {

        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'Test Membership Section'].Id, OrderApi__Sales_Order__c = so.Id,
                FS_Additional_Data__c = '{\"sectionCommittees\":[\"' + [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Sub Group'].Id + '\"]}');
        insert soLine;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertNotEquals(0, cgmList.size());
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].FS_End_Date__c);
    }
    //Scenario 3 test case 2
    @IsTest
    private static void testUserHavingActiveMembership_CreateNewSoWithNonSectionItem_ExpectNoCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'Test Membership Section'];
        sectionItem.FS_Linked_Community_Group__c = null;
        update sectionItem;
        Test.startTest();

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];
        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTermsList = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c];
        System.assertEquals(communityGroupMemberTermsList.size(), 0);
    }
    //Scenario 3 test case 3
    @IsTest
    private static void testUserHavingActiveMembershipWithTwoTerms_CreateNewSOWithSectionItem_ExpectCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item_Subscription_Plan__c itemSubPlan = [SELECT Id,OrderApi__Item__c,OrderApi__Subscription_Plan__c FROM OrderApi__Item_Subscription_Plan__c LIMIT 1];
        Test.startTest();
        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];
        OrderApi__Renewal__c futureTerm = new OrderApi__Renewal__c(
                OrderApi__Term_Start_Date__c = TODAY_DATE.addYears(1), OrderApi__Term_End_Date__c = TODAY_DATE.addYears(2), OrderApi__Grace_Period_End_Date__c = TODAY_DATE.addYears(2).addMonths(3),
                OrderApi__Entity__c = 'Contact', OrderApi__Item__c = itemSubPlan.OrderApi__Item__c, OrderApi__Subscription_Plan__c = itemSubPlan.OrderApi__Subscription_Plan__c,
                OrderApi__Subscription__c = sub.Id, OrderApi__Contact__c = con.Id, OrderApi__Is_Active__c = false
        );
        insert futureTerm;
        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertNotEquals(0, cgmList.size());
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].FS_End_Date__c);
    }
    //Scenario 3 test case 4
    @IsTest
    private static void testUserHavingActiveMembership_CreateNewSoWithTwoSectionItems_ExpectOneCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItemOne = [SELECT Id,OrderApi__Item_Class__c,FS_Linked_Community_Group__c FROM OrderApi__Item__c WHERE Name = 'TestSection'];

        sectionItemOne.FS_Linked_Community_Group__c = null;
        update sectionItemOne;
        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();

        OrderApi__Sales_Order_Line__c soLineOne = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = so.Id, OrderApi__Contact__c = con.Id,
                OrderApi__Item__c = sectionItemOne.Id);
        soLineList.add(soLineOne);
        insert soLineList;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 1);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].FS_End_Date__c);
    }
    ////Scenario 3 test case 5
    @IsTest
    private static void testUserHavingActiveMembership_CreateNewSoWithTwoSectionItems_ExpectTwoCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItemOne = [SELECT Id,OrderApi__Item_Class__c,FS_Linked_Community_Group__c FROM OrderApi__Item__c WHERE Name = 'TestSection'];

        Test.startTest();
        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];
        List<OrderApi__Sales_Order_Line__c> soLineList = new List<OrderApi__Sales_Order_Line__c>();

        OrderApi__Sales_Order_Line__c soLineOne = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = so.Id, OrderApi__Contact__c = con.Id,
                OrderApi__Item__c = sectionItemOne.Id);
        soLineList.add(soLineOne);
        insert soLineList;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;
        Test.stopTest();

        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 2);
        for (PagesApi__Community_Group_Member__c communityGroupMember : cgmList) {
            System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, communityGroupMember.FS_Start_Date__c);
            System.assertEquals(termToUse.OrderApi__Term_End_Date__c, communityGroupMember.FS_End_Date__c);
            for (FS_Community_Group_Member_Term__c communityGroupMemberTerm : communityGroupMember.Community_Group_Member_Terms__r) {
                System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, communityGroupMemberTerm.FS_CGM_Term_Start_Date__c);
                System.assertEquals(termToUse.OrderApi__Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_End_Date__c);
                System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

            }
        }

    }
    ////Scenario 4 test case 1
    @IsTest
    private static void testProcessingSectionSalesOrderWithExistingCGM_ExpectCGMTCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        Test.startTest();
        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        PagesApi__Community_Group_Member__c member = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Group'].Id, PagesApi__Contact__c = con.Id, PagesApi__Is_Active__c = true,
                FS_Start_Date__c = TODAY_DATE, FS_End_Date__c = TODAY_DATE.addYears(1), FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2)
        );
        insert member;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 1);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_End_Date__c, cgmList[0].FS_End_Date__c);
    }
    ////Scenario 4 test case 2
    @IsTest
    private static void testUserHavingActiveMembershipAndCGM_CreateNewSOWithDifferentSectionItem_ExpectOneCGMCreated() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE FS_Linked_Community_Group__r.Name = 'Test Sub Group'];
        Test.startTest();
        OrderApi__Subscription__c sub = [SELECT Id,OrderApi__Current_Term_Start_Date__c,OrderApi__Current_Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];


        PagesApi__Community_Group_Member__c member = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Group'].Id, PagesApi__Contact__c = con.Id, PagesApi__Is_Active__c = true,
                FS_Start_Date__c = TODAY_DATE, FS_End_Date__c = TODAY_DATE.addYears(1), FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2)
        );
        insert member;

        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = so.Id, OrderApi__Contact__c = con.Id,
                OrderApi__Item__c = sectionItem.Id);
        insert soLine;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 2);
        for (PagesApi__Community_Group_Member__c communityGroupMember : cgmList) {
            System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, communityGroupMember.FS_Start_Date__c);
            System.assertEquals(termToUse.OrderApi__Term_End_Date__c, communityGroupMember.FS_End_Date__c);
            for (FS_Community_Group_Member_Term__c communityGroupMemberTerm : communityGroupMember.Community_Group_Member_Terms__r) {
                System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, communityGroupMemberTerm.FS_CGM_Term_Start_Date__c);
                System.assertEquals(termToUse.OrderApi__Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_End_Date__c);
                System.assertEquals(termToUse.OrderApi__Grace_Period_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

            }
        }
    }

    //User Story 8 Scenario 1
    @IsTest
    private static void testProcessingSectionSalesOrder_ExpectCGMCreated_NumberOfDays() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE FS_Linked_Community_Group__r.Name = 'Test Group'];
        sectionItem.FS_Community_Group_Member_End_Date_Type__c = 'Number of Days';
        sectionItem.FS_Community_Group_Member_Number_of_Days__c = 400;
        update sectionItem;
        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'Test Membership Section'].Id, OrderApi__Sales_Order__c = so.Id,
                FS_Additional_Data__c = '{\"sectionCommittees\":[\"' + [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Sub Group'].Id + '\"]}');
        insert soLine;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertNotEquals(0, cgmList.size());
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c + 400, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c + 400, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c + 400, cgmList[0].FS_End_Date__c);
    }

    //User Story 8 Scenario 2
    @IsTest
    private static void testProcessingSectionSalesOrderWithExistingCGM_ExpectCGMTCreated_NumberOfDays() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE FS_Linked_Community_Group__r.Name = 'Test Group'];
        sectionItem.FS_Community_Group_Member_End_Date_Type__c = 'Number of Days';
        sectionItem.FS_Community_Group_Member_Number_of_Days__c = 400;
        update sectionItem;
        Test.startTest();

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        PagesApi__Community_Group_Member__c member = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Group'].Id, PagesApi__Contact__c = con.Id, PagesApi__Is_Active__c = true,
                FS_Start_Date__c = TODAY_DATE, FS_End_Date__c = TODAY_DATE.addYears(1), FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2)
        );
        insert member;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT PagesApi__Status__c, FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 1);
        System.assertEquals(cgmList[0].Community_Group_Member_Terms__r.size(), 1);
        System.assertEquals('Active', cgmList[0].PagesApi__Status__c);
        System.assertEquals(Date.today(), cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(Date.today() + 400, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(Date.today() + 400, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(Date.today(), cgmList[0].FS_Start_Date__c);
        System.assertEquals(Date.today() + 400, cgmList[0].FS_End_Date__c);
        System.assertEquals(Date.today() + 400, cgmList[0].FS_Grace_Period_End_Date__c);
    }

    //User Story 8 Scenario 3
    @IsTest
    private static void testProcessingSectionSalesOrder_ExpectCGMCreated_SpecificDate() {
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE FS_Linked_Community_Group__r.Name = 'Test Group'];
        sectionItem.FS_Community_Group_Member_End_Date_Type__c = 'Specific Date';
        sectionItem.FS_Community_Group_Member_Specific_Date__c = Date.today() + 300;
        update sectionItem;
        Test.startTest();

        OrderApi__Subscription__c sub = [SELECT Id FROM OrderApi__Subscription__c sub WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Renewal__c termToUse = [SELECT Id,OrderApi__Term_Start_Date__c,OrderApi__Term_End_Date__c,OrderApi__Grace_Period_End_Date__c FROM OrderApi__Renewal__c WHERE OrderApi__Subscription__c = :sub.Id AND OrderApi__Term_End_Date__c = :TODAY_DATE.addYears(1)];

        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        OrderApi__Sales_Order_Line__c soLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item__c = [SELECT Id FROM OrderApi__Item__c WHERE Name = 'Test Membership Section'].Id, OrderApi__Sales_Order__c = so.Id,
                FS_Additional_Data__c = '{\"sectionCommittees\":[\"' + [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Sub Group'].Id + '\"]}');
        insert soLine;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertNotEquals(0, cgmList.size());
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(Date.today() + 300, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(Date.today() + 300, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(termToUse.OrderApi__Term_Start_Date__c, cgmList[0].FS_Start_Date__c);
        System.assertEquals(Date.today() + 300, cgmList[0].FS_End_Date__c);
        System.assertEquals(Date.today() + 300, cgmList[0].FS_Grace_Period_End_Date__c);
    }

    //User Story 8 Scenario 4
    @IsTest
    private static void testProcessingSectionSalesOrderWithExistingCGM_ExpectCGMTCreated_SpecificDate() {
        Date specificEndDate = Date.today() + 300;
        Contact con = [SELECT Id FROM Contact WHERE Email = 'test@fusionspan.com' LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE FS_Linked_Community_Group__r.Name = 'Test Group'];
        sectionItem.FS_Community_Group_Member_End_Date_Type__c = 'Specific Date';
        sectionItem.FS_Community_Group_Member_Specific_Date__c = specificEndDate;
        update sectionItem;
        Test.startTest();
        OrderApi__Sales_Order__c so = [SELECT Id,OrderApi__Is_Closed__c,OrderApi__Is_Posted__c FROM OrderApi__Sales_Order__c WHERE OrderApi__Contact__c = :con.Id LIMIT 1];

        PagesApi__Community_Group_Member__c member = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c WHERE Name = 'Test Group'].Id, PagesApi__Contact__c = con.Id, PagesApi__Is_Active__c = true,
                FS_Start_Date__c = TODAY_DATE, FS_End_Date__c = TODAY_DATE.addYears(1), FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2)
        );
        insert member;

        so.OrderApi__Is_Closed__c = true;
        so.OrderApi__Is_Posted__c = true;
        update so;

        Test.stopTest();
        List<PagesApi__Community_Group_Member__c> cgmList = [SELECT PagesApi__Status__c, FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c, (SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_Term__c,FS_CGM_Term_Grace_Period_End_Date__c FROM Community_Group_Member_Terms__r) FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgmList.size(), 1);
        System.assertEquals(1, cgmList[0].Community_Group_Member_Terms__r.size());
        System.assertEquals('Active', cgmList[0].PagesApi__Status__c);
        System.assertEquals(Date.today(), cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(specificEndDate, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(specificEndDate, cgmList[0].Community_Group_Member_Terms__r[0].FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(Date.today(), cgmList[0].FS_Start_Date__c);
        System.assertEquals(specificEndDate, cgmList[0].FS_End_Date__c);
        System.assertEquals(specificEndDate, cgmList[0].FS_Grace_Period_End_Date__c);
    }
}