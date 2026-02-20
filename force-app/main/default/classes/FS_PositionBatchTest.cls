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

@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.AvoidGlobalModifier')
@IsTest
public without sharing class FS_PositionBatchTest {
    @TestSetup
    static void makeData(){
        Account acc = FS_PositionRoutingRuleTest.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = FS_PositionRoutingRuleTest.createContact('Test', 'Test@fs.com');
        con.AccountId = acc.Id;
        con.FirstName = 'Test First Name';
        con.LastName = 'Test Last Name';
        con.Email = 't.f@test.off';
        con.MailingCountry = 'United States';
        insert con;

        //Insert BusinessGroup
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        //Inserting site
        PagesApi__Site__c site = FS_PositionRoutingRuleTest.createCommunitySite(businessGroup);

        //Inserting CommunityGroup
        PagesApi__Community_Group__c cgRecord = FS_PositionRoutingRuleTest.createCommunityGroup(site);

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
            PagesApi__Community_Group__c = cgRecord.Id,
            PagesApi__Contact__c = con.Id
        );
        insert communityGroupMember;
    }

    @IsTest
    public static void activePositionsWithPassedEndDates_RunBatchJob_ExpectInActivePositions() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-1),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-1),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition2;

        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(2, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
    }


    @IsTest
    public static void activePositionAndInActiveBothActiveFlag_RunBatchJob_ExpectActiveAndInactivePosition() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-1),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(2),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition2;

        System.assertEquals([SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE].size(), 2);
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        List<FS_Position__c> activePositions = [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE];
        System.assertEquals(1, activePositions.size());
        System.assertEquals(newPosition2.Id, activePositions[0].Id);
    }

    @IsTest
    public static void activePositionsWithFutureStartDate_RunBatchJob_ExpectInActivePositions() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(5),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(6),
                FS_Position_End_Date__c = Date.today().addDays(15),
                FS_Is_Active__c = true,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition2;

        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(2, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
    }

    @IsTest
    public static void inActivePositionsWithCurrentStartDate_RunBatchJob_ExpectActivePositions() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-1),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Is_Active__c = false,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(15),
                FS_Is_Active__c = false,
                FS_Community_Group__c = cgRecord.Id,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group_Type__c = 'Chapter',
                FS_Position__c = 'Officer'
        );
        insert newPosition2;

        System.assertEquals(2, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
    }

    @IsTest
    public static void oneHundredInActivePositionsWithCurrentStartDate_RunBatchJob_ExpectActivePositions() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        List<FS_Position__c> positionsToInsert = new List<FS_Position__c>();
        for (Integer i = 0; i < 100; i++) {
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today().addDays(-1),
                    FS_Position_End_Date__c = Date.today().addDays(10),
                    FS_Is_Active__c = false,
                    FS_Community_Group__c = cgRecord.Id,
                    FS_Community_Group_Member__c = communityGroupMember.Id,
                    FS_Community_Group_Type__c = 'Chapter',
                    FS_Position__c = 'Officer'
            );
            positionsToInsert.add(newPosition);
        }

        insert positionsToInsert;

        System.assertEquals(100, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE].size());
    }

    @IsTest
    public static void oneHundredActivePositionsWithPastDate_RunBatchJob_ExpectInActivePositions() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        List<FS_Position__c> positionsToInsert = new List<FS_Position__c>();
        for (Integer i = 0; i < 100; i++) {
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today().addDays(-10),
                    FS_Position_End_Date__c = Date.today().addDays(-1),
                    FS_Is_Active__c = true,
                    FS_Community_Group__c = cgRecord.Id,
                    FS_Community_Group_Member__c = communityGroupMember.Id,
                    FS_Community_Group_Type__c = 'Chapter',
                    FS_Position__c = 'Officer'
            );
            positionsToInsert.add(newPosition);
        }

        insert positionsToInsert;

        System.assertEquals(100, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE].size());
    }

    @IsTest
    public static void oneHundredActiveOnePastDateHundredInactionPositionsWithCurrent_RunBatchJob_ExpectCorrectPositionFlag() {

        PagesApi__Community_Group__c cgRecord = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];
        PagesApi__Community_Group_Member__c communityGroupMember = [SELECT Id FROM PagesApi__Community_Group_Member__c LIMIT 1];

        List<FS_Position__c> activePosWithPastDates = new List<FS_Position__c>();
        for (Integer i = 0; i < 100; i++) {
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today().addDays(-10),
                    FS_Position_End_Date__c = Date.today().addDays(-1),
                    FS_Is_Active__c = true,
                    FS_Community_Group__c = cgRecord.Id,
                    FS_Community_Group_Member__c = communityGroupMember.Id,
                    FS_Community_Group_Type__c = 'Chapter',
                    FS_Position__c = 'Officer'
            );
            activePosWithPastDates.add(newPosition);
        }
        insert activePosWithPastDates;

        List<FS_Position__c> inactivePositionsWithCurrentDates = new List<FS_Position__c>();
        for (Integer i = 0; i < 100; i++) {
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today().addDays(-10),
                    FS_Position_End_Date__c = Date.today().addDays(10),
                    FS_Is_Active__c = false,
                    FS_Community_Group__c = cgRecord.Id,
                    FS_Community_Group_Member__c = communityGroupMember.Id,
                    FS_Community_Group_Type__c = 'Chapter',
                    FS_Position__c = 'Officer'
            );
            inactivePositionsWithCurrentDates.add(newPosition);
        }

        insert inactivePositionsWithCurrentDates;

        System.assertEquals(100, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE AND Id IN :activePosWithPastDates].size());
        System.assertEquals(100, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE AND Id IN :inactivePositionsWithCurrentDates].size());
        Test.startTest();
        Datetime dt = Datetime.now().addMinutes(1);
        FS_PositionBatch sched = new FS_PositionBatch();
        String cronExp = '0 ' + dt.minute() + ' * ' + dt.day() + ' ' + dt.month() + ' ? ' + dt.year();
        System.schedule('Sample_Heading', cronExp, sched);
        sched.execute(null);
        Test.stopTest();
        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = TRUE AND Id IN :activePosWithPastDates].size());
        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE FS_Is_Active__c = FALSE AND Id IN :inactivePositionsWithCurrentDates].size());
    }

}