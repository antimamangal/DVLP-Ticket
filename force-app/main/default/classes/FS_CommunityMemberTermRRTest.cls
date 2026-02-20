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
private class FS_CommunityMemberTermRRTest {

    private static final Date TODAY_DATE = System.today();
    private static final String COMMUNITY_GROUP_NAME_STRING = 'fusionSpan Council';

    @TestSetup
    private static void setUpForTest() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        PagesApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        new FS_CGM_Term_InstallationScripts().onInstall(null);

        // ensure no terms are created unless we explicitly create them ourselves
        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);
        
        //Insert Account
        Account acc = FS_CGMTestUtils.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = FS_CGMTestUtils.createContact('Test', 'Test@fs.com');
        con.AccountId = acc.Id;
        insert con;

        //Insert Business Group
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        //Insert Site
        PagesApi__Site__c site = FS_CGMTestUtils.createCommunitySite(businessGroup);

        //Insert CommunityGroup
        PagesApi__Community_Group__c communityGroup = FS_CGMTestUtils.createCommunityGroup(site);

        //Insert CommunityGroup Member
        PagesApi__Community_Group_Member__c communityGroupMember = FS_CGMTestUtils.createCommGroupMember(communityGroup, con, null);

        //Insert CommunityGroup Member term
        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE, TODAY_DATE.addYears(1).addMonths(1), TODAY_DATE.addYears(1).addMonths(1));

        //Inserting Section Item class
        OrderApi__Item_Class__c sectionItemClass = FS_CGMTestUtils.createSectionItemClass(businessGroup);

        //Inserting Section Item
        FS_CGMTestUtils.createSectionItem(businessGroup, communityGroup,sectionItemClass);

    }

    //User story 2
    // Scenario 1 Test case1
    @IsTest
    private static void testOnActiveCGM_ModifyingTermStartDateEndDateGracePeriodEndDate_ExpectCGMDetailsMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-5);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
    }
    //Scenario 1 Test case 2
    @IsTest
    private static void testOnActiveCGM_ModifyingTermStartDateEndDateNoChangeGracePeriodEndDate_ExpectCGMDetailsMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-1);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
    }
    //Scenario 1 Test case 3
    @IsTest
    private static void testOnActiveCGM_ModifyingTermStartDateIsGreaterThanTheEndDate_ExpectShowErrorMessage() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];
        try {
            term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(1);
            term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-1);
            update term;
        } catch (Exception e) {
            System.assert(e.getMessage().contains('CGM Term End Date cannot be before the CGM Term Start Date'));
        }

    }
    //Scenario 1 Test case 4
    @IsTest
    private static void testOnActiveCGM_ModifyingTermEndDateIsGreaterThanTheGracePeriodEndDate_ExpectShowErrorMessage() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];
        try {
            term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(2);
            term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-2);
            update term;
        } catch (Exception e) {
            System.assert(e.getMessage().contains('CGM Term Grace Period End Date cannot be before CGM Term End Date'));
        }
    }
    //Scenario 2 Test case 1
    @IsTest
    private static void testOnActiveCGM_updatingTermStartDateEndDateGracePeriodEndDateToFutureAndIsActiveFieldAsFalse_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(4);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 2 Test case 2
    @IsTest
    private static void testOnActiveCGM_updatingTermStartDateEndDateGracePeriodEndDateToFutureAndIsActiveFieldAsTrue_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(4);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 2 Test case 3
    @IsTest
    private static void testOnActiveCGM_updatingTermStartDateToYesterDayEndDateToFutureAndIsActiveFieldAsFalse_ExpectCGMDetailsMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(4);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 2 Test case 4
    @IsTest
    private static void testOnActiveCGM_updatingTermStartDateToYesterDayEndDateToFutureAndIsActiveFieldAsTrue_ExpectCGMDetailsMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 3 Test case 1
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToTodayAndIsActiveFieldAsFalse_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-3);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 3 Test case 2
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToTodayAndIsActiveFieldAsTrue_ExpectCGMStatusActive() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-3);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 3 Test case 3
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToGreaterThanTodayAndIsActiveFieldAsFalse_ExpectCGMStatusActive() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(2);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 3 Test case 4
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToGreaterThanTodayAndIsActiveFieldAsTrue_ExpectCGMStatusActive() {


        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(2);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 4 Test case 1
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToLessThanTodayAndIsActiveFieldAsFalse_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 4 Test case 2
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToLessThanTodayAndIsActiveFieldAsTrue_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;


        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //Scenario 5 Test case 1
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateToTodayAndIsActiveFieldAsTrue_ExpectCGMStatusActive() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        term.FS_Is_Active__c = true;
        update term;
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
    }
    //Scenario 5 Test case 2
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateToTodayAndIsActiveFieldAsFalse_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        term.FS_Is_Active__c = false;
        update term;
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', activeCGM.PagesApi__Status__c);
        System.assertEquals(null, activeCGM.FS_Active_CGMT__c);
    }
    //Scenario 5 Test case 3
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateLessThanTheTodayAndIsActiveFieldAsFalse_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(2);
        term.FS_Is_Active__c = false;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', activeCGM.PagesApi__Status__c);
        System.assertEquals(null, activeCGM.FS_Active_CGMT__c);
    }
    //Scenario 5 Test case 4
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateLessThanTheTodayAndIsActiveFieldAsTrue_ExpectCGMDeactivated() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(2);
        term.FS_Is_Active__c = true;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', activeCGM.PagesApi__Status__c);
        System.assertEquals(null, activeCGM.FS_Active_CGMT__c);
    }

    //Scenario 5 Test case 5
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateGreaterThanTheTodayAndIsActiveFieldAsFalse_ExpectCGMStatusIsActive() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1);
        term.FS_Is_Active__c = false;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
    }
    //Scenario 5 Test case 6
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateGreaterThanTheTodayAndIsActiveFieldAsTrue_ExpectCGMStatusIsActive() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1);
        term.FS_Is_Active__c = true;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
    }

    //Scenario 6 Test case 1
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermGracePeriodEndDateToNull_ExpectCGMTGracePeriodEndDateUpdatedWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_CGM_Term_Grace_Period_End_Date__c = null;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c,FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

    }
    //Scenario 6 Test case 2
    @IsTest
    private static void testOnActiveCGM_updatingTermGracePeriodEndDateToNull_ExpectCGMTGracePeriodEndDateUpdatedWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Grace_Period_End_Date__c = null;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c,FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

    }
    //Scenario 6 Test case 3
    @IsTest
    private static void testOnDeactivatedCGM_InsertingTermWithGracePeriodEndDateToNull_ExpectCGMTGracePeriodEndDateUpdatedWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        FS_Community_Group_Member_Term__c newTerm = new FS_Community_Group_Member_Term__c(FS_CGM_Term_Start_Date__c = TODAY_DATE,
                FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1),
                FS_CGM_Term_Grace_Period_End_Date__c = null,
                FS_Community_Group_Member__c = updatedCommunityGroupMember.Id);
        insert newTerm;


        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c,FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newTerm.Id];
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

    }
    //Scenario 6 Test case 4
    @IsTest
    private static void testOnActiveCGM_InsertingTermWithGracePeriodEndDateToNull_ExpectCGMTGracePeriodEndDateUpdatedWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c newTerm = new FS_Community_Group_Member_Term__c(FS_CGM_Term_Start_Date__c = TODAY_DATE,
                FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1),
                FS_CGM_Term_Grace_Period_End_Date__c = null,
                FS_Community_Group_Member__c = communityGroupMember.Id);
        insert newTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c,FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newTerm.Id];
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);

    }
    //Scenario 7 Test case 1
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermStartDateToPastEndDateGracePeriodEndDateToFutureAndIsActiveFieldAsFalse_ExpectCGMDeatisMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);

    }
    //Scenario 7 Test case 2
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermStartDateToPastEndDateToYesterDayAndIsActiveFieldAsTrue_ExpectCGMDeatisMatchWithTermDetails() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-3);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);

    }
    //Scenario 8 Test case 1
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermEndDateGreaterThanTheCGPaidThroughDateAndIsActiveFieldAsFalse_ExpectCGMPaidThroughDateMatchWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE;
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_Paid_Through_Date__c);

    }
    //Scenario 8 Test case 2
    @IsTest
    private static void testOnDeactivatedCGM_updatingTermEndDateLessThanTheCGPaidThroughDate_ExpectNoChangesOnCGMPaidThroughDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);

        term.FS_Is_Active__c = false;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(false, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', activeCGM.PagesApi__Status__c);
        System.assertEquals(null, activeCGM.FS_Active_CGMT__c);
        System.assertEquals(updatedCommunityGroupMember.FS_Paid_Through_Date__c, activeCGM.FS_Paid_Through_Date__c);

    }
    //Scenario 8 Test case 3
    @IsTest
    private static void testOnActiveCGM_updatingTermEndDateLessThanTheCGPaidThroughDate_ExpectCGMPaidThroughDateMatchWithTermEndDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(2).addMonths(3);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_Paid_Through_Date__c);

    }
    //Scenario 8 Test case 4
    @IsTest
    private static void testOnActiveCGM_updatingTermEndDateLessThanTheCGPaidThroughDate_ExpectCGMNoChangesOnPaidThroughDate() {

        OrderApi__Business_Group__c busGroup = [SELECT Id FROM OrderApi__Business_Group__c WHERE Name = 'Test BG' LIMIT 1];
        PagesApi__Site__c site = [SELECT Id FROM PagesApi__Site__c WHERE OrderApi__Business_Group__c = :busGroup.Id];
        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c WHERE PagesApi__Site__c = :site.Id];

        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_Is_Active__c = true;
        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2);
        update term;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :term.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c activeCGM = [SELECT Id,FS_Start_Date__c,FS_Active_CGMT__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, activeCGM.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, activeCGM.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, activeCGM.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', activeCGM.PagesApi__Status__c);
        System.assertEquals(term.Id, activeCGM.FS_Active_CGMT__c);
        System.assertEquals(communityGroupMember.FS_Paid_Through_Date__c, activeCGM.FS_Paid_Through_Date__c);
    }

    //User story 3 Scenario 1 Test case1
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTermWithTermEndDateGreaterThanCGMPaidThroughDate_ExpectCGMPaidThroughDateEqualToTermEndDate() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update term;

        communityGroupMember.FS_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMember.FS_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMember.FS_Paid_Through_Date__c = TODAY_DATE.addYears(1);
        communityGroupMember.FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update communityGroupMember;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE, TODAY_DATE.addYears(1).addMonths(1), TODAY_DATE.addYears(1).addMonths(1));

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_Paid_Through_Date__c);
    }

    //Scenario 1 Test case 2
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTermWithTermEndDateLessThanOrEqualToCGMPaidThroughDate_ExpectNoChangesInCGMPaidThroughDate() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-1);
        update term;

        communityGroupMember.FS_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        communityGroupMember.FS_End_Date__c = TODAY_DATE.addMonths(-1);
        communityGroupMember.FS_Paid_Through_Date__c = TODAY_DATE.addMonths(-1);
        communityGroupMember.FS_Grace_Period_End_Date__c = TODAY_DATE.addDays(-1);
        update communityGroupMember;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addYears(-1).addMonths(-1), TODAY_DATE.addMonths(-1), TODAY_DATE.addMonths(1));

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMember.FS_Paid_Through_Date__c, updatedCommunityGroupMember.FS_Paid_Through_Date__c);
    }

    //Scenario 1 Test case 3
    @IsTest
    private static void testActiveCGM_CreateCGMTermWithTermEndDateLessThanOrEqualToCGMPaidThroughDate_ExpectNoChangesInCGMPaidThroughDate() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Status__c,PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE PagesApi__Community_Group__c = :communityGroup.Id
                LIMIT 1
        ];
        FS_Community_Group_Member_Term__c cgmTerm = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(1).addYears(1));

        PagesApi__Community_Group_Member__c communityGroupMemberResult = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals(false, newCGMTerm.FS_Is_Active__c);
        System.assertEquals(cgmTerm.FS_CGM_Term_Start_Date__c, communityGroupMember.FS_Start_Date__c);
        System.assertEquals(cgmTerm.FS_CGM_Term_End_Date__c, communityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, communityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', communityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMember.FS_Paid_Through_Date__c, communityGroupMemberResult.FS_Paid_Through_Date__c);
    }
    //Scenario 1 Test case 4
    @IsTest
    private static void testActiveCGM_CreateCGMTermWithTermEndDateGreaterThanCGMPaidThroughDate_ExpectCGMPaidThroughDateUpdatedWithNewCGMTermEndDate() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addMonths(5), TODAY_DATE.addMonths(5).addYears(1), TODAY_DATE.addMonths(6).addYears(1));

        PagesApi__Community_Group_Member__c communityGroupMemberResult = [
                SELECT Id,PagesApi__Status__c,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals(false, newCGMTerm.FS_Is_Active__c);
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_Start_Date__c, communityGroupMemberResult.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, communityGroupMemberResult.FS_End_Date__c);
        System.assertEquals('Active', communityGroupMemberResult.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, communityGroupMemberResult.FS_Paid_Through_Date__c);
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c, communityGroupMemberResult.FS_Grace_Period_End_Date__c);
    }

    //Scenario 2 Test case 1
    @IsTest
    private static void testActiveCGM_CreateCGMTermStartDateWithYesterdayDateWithIsActiveFalse_ExpectActiveCGMTAndCGMFieldsUpdatedWithNewCGMTermDates() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(-1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,
                        PagesApi__Is_Active__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
    }

    //Scenario 2 Test case 2
    @IsTest
    private static void testActiveCGM_CreateCGMTermStartDateWithYesterdayDateWithIsActiveTrue_ExpectActiveCGMTAndCGMFieldsUpdatedWithNewCGMTermDates() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(-1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = true;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(true, communityGroupMemberTerm.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,
                        PagesApi__Is_Active__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
    }

    //Scenario 2 Test case 3
    @IsTest
    private static void testActiveCGM_CreateCGMTTermStartDateWithTomorrowDateWithIsActiveFieldFalse_ExpectCGMTIsActiveFieldFalseAndNoChangesOnCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(false, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,FS_Active_CGMT__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(term.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(term.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(term.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(term.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }

    //Scenario 2 Test case 4
    @IsTest
    private static void testActiveCGM_CreateCGMTermStartDateTomorrowDateAndCGMTIsActiveFieldTrue_ExpectCGMTIsActiveIsFalse() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = true;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(false, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,
                        FS_Active_CGMT__c,PagesApi__Is_Active__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerm.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }

    //Scenario 2 Test case 5
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTTermStartDateTomorrowDateWithIsActiveFalse_ExpectCGMTIsActiveFalseAndActiveCGMTFieldIsNull() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update communityGroupMemberTerm;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = true;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }

    //Scenario 2 Test case 6
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTTermStartDateTomorrowDateWithIsActiveFieldTrue_ExpectCGMTIsActiveFieldFalseAndActiveCGMTFieldIsNull() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update communityGroupMemberTerm;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = true;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(false, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [
                SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,
                        FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id = :communityGroupMember.Id
        ];

        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals('Deactivated', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(null, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }

    //Scenario 2 Test case 7
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTTermStartDateYesterdayDateWithIsActiveFieldFalse_ExpectCGMTIsActiveFieldTrueAndActiveCGMFieldIsUpdated() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update term;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(-1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = false;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(true, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(newCGMTerm.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);

    }

    //Scenario 2 Test case 8
    @IsTest
    private static void testDeactivatedCGM_CreateCGMTTermStartDateYesterdayDateCGMTIsActiveFieldTrue_ExpectCGMTIsActiveFieldTrueAndActiveCGMFieldIsUpdated() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update term;

        FS_Community_Group_Member_Term__c newCGMTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE.addDays(-1), TODAY_DATE.addYears(1), TODAY_DATE.addMonths(2).addYears(1));
        newCGMTerm.FS_Is_Active__c = true;
        update newCGMTerm;

        FS_Community_Group_Member_Term__c communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :newCGMTerm.Id];
        System.assertEquals(true, communityGroupMemberTerms.FS_Is_Active__c);

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(newCGMTerm.FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(newCGMTerm.Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 1
    @IsTest
    private static void testOnActiveCGM_purchaseTheSameSectionItem_ExpectNewCGMTCreatedOnTheCGM() {
        Contact con =[SELECT Id FROM Contact WHERE LastName='Test' LIMIT 1];
        OrderApi__Business_Group__c busGroup =[SELECT Id FROM OrderApi__Business_Group__c WHERE Name='Test BG' LIMIT 1];
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE OrderApi__Business_Group__c =: busGroup.Id];
        OrderApi__Item_Class__c sectionItemClass =[SELECT Id FROM OrderApi__Item_Class__c WHERE OrderApi__Business_Group__c =: busGroup.Id];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2);
        update term;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = sectionItemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id
        );
        insert orderLine;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE,TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(3));

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 2
    @IsTest
    private static void testOnDeactivatedCGM_purchaseTheSameSectionItem_ExpectNewCGMTDetailsUpdatedOnTheCGM() {
        Contact con =[SELECT Id FROM Contact WHERE LastName='Test' LIMIT 1];
        OrderApi__Business_Group__c busGroup =[SELECT Id FROM OrderApi__Business_Group__c WHERE Name='Test BG' LIMIT 1];
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE OrderApi__Business_Group__c =: busGroup.Id];
        OrderApi__Item_Class__c sectionItemClass =[SELECT Id FROM OrderApi__Item_Class__c WHERE OrderApi__Business_Group__c =: busGroup.Id];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(2);
        update term;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = sectionItemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id
        );
        insert orderLine;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE,TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(3));

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 3
    @IsTest
    private static void testOnActiveCGMWithGracePeriodEndDateEqualToToday_purchaseTheSameSectionItem_ExpectNewCGMTDetailsUpdatedOnTheCGM() {
        Contact con =[SELECT Id FROM Contact WHERE LastName='Test' LIMIT 1];
        OrderApi__Business_Group__c busGroup =[SELECT Id FROM OrderApi__Business_Group__c WHERE Name='Test BG' LIMIT 1];
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];
        OrderApi__Item__c sectionItem = [SELECT Id FROM OrderApi__Item__c WHERE OrderApi__Business_Group__c =: busGroup.Id];
        OrderApi__Item_Class__c sectionItemClass =[SELECT Id FROM OrderApi__Item_Class__c WHERE OrderApi__Business_Group__c =: busGroup.Id];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c (
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id);
        insert salesOrder;
        OrderApi__Sales_Order_Line__c orderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = sectionItemClass.Id,
                OrderApi__Item__c = sectionItem.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Contact__c = con.Id
        );
        insert orderLine;

        salesOrder.OrderApi__Is_Closed__c = true;
        salesOrder.OrderApi__Is_Posted__c = true;
        update salesOrder;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE,TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(3));

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_End_Date__c DESC];

        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 4
    @IsTest
    private static void testOnActiveCGM_updateTheLatestCGMTStartDateToYesterday_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(30);
        update term;
        FS_Community_Group_Member_Term__c newTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE.addDays(5),TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(3));

        newTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-1);
        update newTerm;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 5
    @IsTest
    private static void testOnActiveCGM_updateTheLatestCGMTStartDateToToday_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(30);
        update term;
        FS_Community_Group_Member_Term__c newTerm = FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE.addDays(5),TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(3));

        newTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE;
        newTerm.FS_Is_Active__c = true;
        update newTerm;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 6
    @IsTest
    private static void testOnActiveCGM_updateThePastCGMTStartDateToToday_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-5);
        update term;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE.addDays(5),TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(1));

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE;
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        update term;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 7
    @IsTest
    private static void testOnActiveCGM_updateThePastCGMTEndDateToToday_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-5);
        update term;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE,TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(1));

        term.FS_CGM_Term_End_Date__c = TODAY_DATE;
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 8
    @IsTest
    private static void testOnActiveCGM_updateThePastCGMTEndDateToFutureDate_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-5);
        update term;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE.addDays(5),TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(1));

        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(2);
        update term;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 9
    @IsTest
    private static void testOnActiveCGM_updateThePastCGMTGracePeriodEndDateToFutureDate_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-5);
        update term;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE.addDays(5),TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(1));

        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1).addMonths(1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(1).addMonths(3);
        update term;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
    //User story 6 Scenario 1 Test case 10
    @IsTest
    private static void testOnActiveCGM_updateThePastCGMTEndDateToYesterday_ExpectLatestActiveCGMTDetailsUpdatedOnTheCGM() {
        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c term = [SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id LIMIT 1];

        term.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(-5);
        update term;

        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id,TODAY_DATE,TODAY_DATE.addYears(1),TODAY_DATE.addYears(1).addMonths(1));

        term.FS_CGM_Term_End_Date__c = TODAY_DATE.addDays(-1);
        term.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        update term;

        List<FS_Community_Group_Member_Term__c> communityGroupMemberTerms = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c = :communityGroupMember.Id ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC];
        System.assertEquals(2, communityGroupMemberTerms.size());

        PagesApi__Community_Group_Member__c updatedCommunityGroupMember = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Active_CGMT__c,FS_Paid_Through_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Is_Active__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];
        System.assertEquals('Active', updatedCommunityGroupMember.PagesApi__Status__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Start_Date__c, updatedCommunityGroupMember.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_End_Date__c, updatedCommunityGroupMember.FS_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].FS_CGM_Term_Grace_Period_End_Date__c, updatedCommunityGroupMember.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberTerms[0].Id, updatedCommunityGroupMember.FS_Active_CGMT__c);
    }
}