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
private class FS_CommunityGroupMembersBatchTest {

    private static final Date TODAY_DATE = System.today();
    public static final String COMMUNITY_GROUP_NAME_STRING = 'fusionSpan Council';

    @TestSetup
    private static void insertRecords() {

        //Insert Account
        Account acc = FS_CGMTestUtils.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = FS_CGMTestUtils.createContact('Test', 'Test@fs.com');
        con.AccountId = acc.Id;
        insert con;

        //Insert BusinessGroup
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        //Inserting site
        PagesApi__Site__c site = FS_CGMTestUtils.createCommunitySite(businessGroup);

        //Inserting CommunityGroup
        PagesApi__Community_Group__c communityGroup = FS_CGMTestUtils.createCommunityGroup(site);

        //Inserting CommunityGroup Member
        PagesApi__Community_Group_Member__c communityGroupMember = FS_CGMTestUtils.createCommGroupMember(communityGroup, con, acc);

        //Inserting CommunityGroup Member Term
        FS_CGMTestUtils.createCGMTerm(communityGroupMember.Id, TODAY_DATE, TODAY_DATE.addYears(1), TODAY_DATE.addYears(1).addMonths(1));
    }

    //User Story 4 Scenario 1 Test Case 1
    @IsTest
    private static void testActiveCGM_WithGracePeriodEndDateLessThanTodayWithIsActiveFieldTrue_ExpectCGMTIsActiveFieldUpdatesToFalse() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(1).addYears(-1);
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }

    //User Story 4 Scenario 1 Test Case 2
    @IsTest
    private static void testActiveCGM_WithGracePeriodEndDateEqualToTodayWithIsActiveFieldTrue_ExpectCGMTIsActiveFieldUpdatesToTrue() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }

    //User Story 4 Scenario 1 Test Case 3
    @IsTest
    private static void testActiveCGM_WithGracePeriodEndDateGreaterThanTodayWithIsActiveFieldTrue_ExpectCGMTIsActiveFieldUpdatesToTrue() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2).addYears(1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(1).addYears(1);
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }

    //User Story 4 Scenario 1 Test Case 4
    @IsTest
    private static void testDeactivatedCGM_WithGracePeriodEndDateLessThanTodayWithIsActiveFieldFalse_ExpectNoChangesInCGMAndCGMT() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMember.FS_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMember.FS_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMember.FS_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        update communityGroupMember;

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addYears(-1).addMonths(1);
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(false);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }

    //User Story 4 Scenario 1 Test Case 5
    @IsTest
    private static void testDeactivatedCGM_WithGracePeriodEndDateEqualsToTodayWithIsActiveFieldFalse_ExpectNoChangesInCGMAndCGMT() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMember.FS_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        communityGroupMember.FS_End_Date__c = TODAY_DATE.addMonths(-1);
        communityGroupMember.FS_Grace_Period_End_Date__c = TODAY_DATE;
        update communityGroupMember;

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1).addMonths(-1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }

    //User Story 4 Scenario 1 Test Case 6
    @IsTest
    private static void testDeactivatedCGM_WithGracePeriodEndDateGreaterThanTodayWithIsActiveFieldFalse_ExpectNoChangesInCGMAndCGMT() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];


        communityGroupMember.FS_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMember.FS_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMember.FS_Grace_Period_End_Date__c = TODAY_DATE.addMonths(1).addYears(-1);
        update communityGroupMember;

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(1).addYears(-1);
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch sched = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
    }
    //User Story 5 Scenario 1 Test Case 1
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateGreaterThanTodayWithIsActiveFieldFalse_ExpectCGMTIsActiveFieldUpdatesToTrue() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMember.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2).addYears(1);
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberRecord = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberRecord.FS_Start_Date__c, updatedCommunityGroupMemberTerm.FS_CGM_Term_Start_Date__c);
        System.assertEquals(communityGroupMemberRecord.FS_End_Date__c, updatedCommunityGroupMemberTerm.FS_CGM_Term_End_Date__c);
        System.assertEquals(communityGroupMemberRecord.FS_Grace_Period_End_Date__c, updatedCommunityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberRecord.PagesApi__Status__c, 'Active');

    }
    //User Story 5 Scenario 1 Test Case 2
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateGreaterThanTodayWithIsActiveFieldTrue_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addDays(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2).addYears(1);
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
    //User Story 5 Scenario 1 Test Case 3
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateLessThanTodayWithIsActiveFieldFalse_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2).addYears(-1);
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
    //User Story 5 Scenario 1 Test Case 4
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateGreaterThanTodayWithIsActiveFieldFalse_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(2);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addMonths(2).addYears(2);
        communityGroupMemberTerm.FS_Is_Active__c = false;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(false, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
    //User Story 5 Scenario 1 Test Case 5
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateEqualToTodayWithIsActiveFieldTrue_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addMonths(-2);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE;
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
    //User Story 5 Scenario 1 Test Case 6
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateGreaterThanTodayAndStartDateLessThanTodayWithIsActiveFieldTrue_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-2);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(2);
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
    //User Story 5 Scenario 1 Test Case 7
    @IsTest
    private static void testOnCGM_WithGracePeriodEndDateGreaterThanTodayAndStartDateLessThanTodayAndTermEndDateEqualToTodayWithIsActiveFieldTrue_ExpectNoChangesOnCGMTAndCGM() {

        PagesApi__Community_Group__c communityGroup = [SELECT Id, Name FROM PagesApi__Community_Group__c WHERE Name = :COMMUNITY_GROUP_NAME_STRING LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMemberBeforeRunTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        FS_Community_Group_Member_Term__c communityGroupMemberTerm = [
                SELECT Id,FS_CGM_Term_Start_Date__c,FS_CGM_Term_End_Date__c,
                        FS_CGM_Term_Grace_Period_End_Date__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c = :communityGroupMemberBeforeRunTheBatchJob.Id
                LIMIT 1
        ];

        communityGroupMemberTerm.FS_CGM_Term_Start_Date__c = TODAY_DATE.addYears(-1);
        communityGroupMemberTerm.FS_CGM_Term_End_Date__c = TODAY_DATE;
        communityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c = TODAY_DATE.addDays(2);
        communityGroupMemberTerm.FS_Is_Active__c = true;
        update communityGroupMemberTerm;

        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_CommunityGroupMembersBatch scheduledJob = new FS_CommunityGroupMembersBatch(true);
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, scheduledJob);
        scheduledJob.execute(null);
        Test.stopTest();

        FS_Community_Group_Member_Term__c updatedCommunityGroupMemberTerm = [SELECT Id,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c WHERE Id = :communityGroupMemberTerm.Id];
        System.assertEquals(true, updatedCommunityGroupMemberTerm.FS_Is_Active__c);
        PagesApi__Community_Group_Member__c communityGroupMemberAfterRunningTheBatchJob = [SELECT Id,FS_Start_Date__c,FS_End_Date__c,FS_Grace_Period_End_Date__c,PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Community_Group__c = :communityGroup.Id LIMIT 1];
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Start_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Start_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.FS_Grace_Period_End_Date__c, communityGroupMemberBeforeRunTheBatchJob.FS_Grace_Period_End_Date__c);
        System.assertEquals(communityGroupMemberAfterRunningTheBatchJob.PagesApi__Status__c, communityGroupMemberBeforeRunTheBatchJob.PagesApi__Status__c);

    }
}