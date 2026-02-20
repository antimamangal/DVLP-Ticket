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
public without sharing class FS_PositionRoutingRuleTest {
    @TestSetup
    private static void makeData(){
        Framework.Installer.install();

        new FS_Position_CGM_InstallationScripts().onInstall(null);

        Account acc = createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = createContact('Test', 'Test@fs.com');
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
        PagesApi__Site__c site = createCommunitySite(businessGroup);

        //Inserting CommunityGroup
        createCommunityGroup(site);
    }

    // User Story 2 Scenario 1 Test 1
    @IsTest
    public static void positionInsertion_ActivePosition_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 2 Scenario 1 Test 2
    @IsTest
    public static void positionInsertion_ActivePositionTodaysDate_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );
        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 2 Scenario 1 Test 3
    @IsTest
    public static void positionInsertion_2ActivePositions_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        insert new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin, Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 2 Scenario 1 Test 4
    @IsTest
    public static void positionInsertion_InActivePositionEndDateToday_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today(),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Member', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals(null, newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 2 Scenario 1 Test 5 & User Story 2 Scenario 2 Test 1
    @IsTest
    public static void positionInsertion_InActivePositionEndDateInPast_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Member', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals(null, newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 2 Scenario 2 Test 2
    @IsTest
    public static void positionInsertion_InActivePositionEndDateInFuture_ExpectActiveFlagAndPositionInfoOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(10),
                FS_Position_End_Date__c = Date.today().addDays(15),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Member', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals(null, newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 1 Test 1
    @IsTest
    public static void positionInsertion_2ActivePositionsHigherPriorityAddedFirst_ExpectSortedPositionsCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        insert new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin, Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 1 Test 2
    @IsTest
    public static void positionInsertion_2ActivePositionsLowerPriorityAddedFist_ExpectSortedPositionsCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        insert new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin, Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 1 Test 3
    @IsTest
    public static void positionInsertion_2SameActivePositionsAdded_ExpectOnePositionOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(15),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        insert new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 1 Test 4
    @IsTest
    public static void positionInsertion_OneLowerPriorityActiveOneHigherPriorityInactive_ExpectLowerPriorityOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-2),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin',
                FS_Is_Active__c = false
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 2 Test 1
    @IsTest
    public static void positionUpdatesOneLowerPriorityInActiveOneHigherPriorityActive_UpdateLowerPriorityToActive_ExpectBothOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-2),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        newPosition2.FS_Position_End_Date__c = Date.today().addDays(10); // make it active
        update newPosition2;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin, Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 2 Test 2
    @IsTest
    public static void positionUpdatesOneHigherPriorityInActiveOneLowerPriorityActive_UpdateHigherPriorityToActive_ExpectBothOnCGM() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(0),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-2),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin',
                FS_Is_Active__c = false
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        newPosition2.FS_Position_End_Date__c = Date.today().addDays(10); // make it active
        update newPosition2;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin, Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 3 and Scenario 4 Test 1 - Deletion
    @IsTest
    public static void positionDeletionOneHigherPriorityActiveOneLowerPriorityActive_DeleteBoth_ExpectCGMPositionFieldsBlank() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader
        List<FS_Position__c> toInsert = new List<FS_Position__c> {newPosition, newPosition2};
        insert toInsert;

        delete toInsert;

        PagesApi__Community_Group_Member__c queriedMember = [SELECT Id, PagesApi__Role__c, FS_Positions__c
        FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupMember.Id];

        System.assertEquals(0, [SELECT Id FROM FS_Position__c WHERE Id =: newPosition.Id LIMIT 1].size());
        System.assertEquals('Member', queriedMember.PagesApi__Role__c);
        System.assertEquals(null, queriedMember.FS_Positions__c);
    }

    // User Story 3 Scenario 3 and Scenario 4 Test 2 - Deletion
    @IsTest
    public static void positionDeleteOneHigherPriorityActiveOneLowerPriorityActive_DeleteHigher_ExpectCGMPositionFieldsLower() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        delete newPosition;


        List<FS_Position__c> positionsQueried = [
                SELECT Id, FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
        ];

        System.assertEquals(1, positionsQueried.size());

        FS_Position__c newPositionAfterInsert = positionsQueried[0];

        System.assertEquals(newPosition2.Id, newPositionAfterInsert.Id);
        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 3 and Scenario 4 Test 3 - Deletion
    @IsTest
    public static void positionDeletesOneHigherPriorityActiveOneLowerPriorityActive_DeleteLower_ExpectCGMPositionFieldsHigher() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        delete newPosition2;

        List<FS_Position__c> positionsQueried = [
                SELECT Id, FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
        ];

        System.assertEquals(1, positionsQueried.size());

        FS_Position__c newPositionAfterInsert = positionsQueried[0];

        System.assertEquals(newPosition.Id, newPositionAfterInsert.Id);
        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    @IsTest
    public static void testPositionAndCGMOnInsert() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
            PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
            PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id//,
            //PagesApi__Role__c = 

        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
            FS_Position_Start_Date__c = Date.today().addDays(-5),
            FS_Position_End_Date__c = Date.today().addDays(5),
            FS_Community_Group_Member__c = communityGroupMember.Id,
            FS_Position__c = 'Officer'
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
            SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c, FS_Contact__c, FS_Community_Group__c
            FROM FS_Position__c
            WHERE Id =: newPosition.Id
            LIMIT 1
        ];

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
            SELECT Id, FS_Positions__c, PagesApi__Role__c
            FROM PagesApi__Community_Group_Member__c
            WHERE Id =: communityGroupMember.Id
        ];

        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', communityGroupMemberAfterUpdate.PagesApi__Role__c);
        System.assertEquals('Officer', communityGroupMemberAfterUpdate.FS_Positions__c);
    }



    // User Story 3 Scenario 3 and Scenario 4 Test 1
    @IsTest
    public static void positionUpdatesOneHigherPriorityActiveOneLowerPriorityActive_UpdateBothToInactive_ExpectCGMPositionFieldsBlank() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        newPosition.FS_Position_End_Date__c = Date.today().addDays(-1); // make it inactive
        newPosition2.FS_Position_End_Date__c = Date.today().addDays(-1); // make it inactive
        update new List<FS_Position__c> {newPosition, newPosition2};

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Member', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals(null, newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 3 and Scenario 4 Test 2
    @IsTest
    public static void positionUpdatesOneHigherPriorityActiveOneLowerPriorityActive_UpdateHigherToInactive_ExpectCGMPositionFieldsLower() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        newPosition.FS_Position_End_Date__c = Date.today().addDays(-1); // make it inactive
        update newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Officer', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    // User Story 3 Scenario 3 and Scenario 4 Test 3
    @IsTest
    public static void positionUpdatesOneHigherPriorityActiveOneLowerPriorityActive_UpdateLowerToInactive_ExpectCGMPositionFieldsHigher() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-4),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Chapter AMS Admin'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Officer'
        );

        //'Manager, Leader

        insert new List<FS_Position__c> {newPosition, newPosition2};

        newPosition2.FS_Position_End_Date__c = Date.today().addDays(-1); // make it inactive
        update newPosition2;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Is_Active__c, FS_Community_Group_Member__c,
                        FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c,
                        FS_Community_Group_Member__r.FS_Positions__c,
                        FS_Community_Group_Member__r.PagesApi__Role__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals('Chapter', newPositionAfterInsert.FS_Community_Group_Type__c);
        System.assertEquals(communityGroupMember.PagesApi__Contact__c, newPositionAfterInsert.FS_Contact__c);
        System.assertEquals(communityGroupMember.PagesApi__Community_Group__c, newPositionAfterInsert.FS_Community_Group__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.PagesApi__Role__c);
        System.assertEquals('Chapter AMS Admin', newPositionAfterInsert.FS_Community_Group_Member__r.FS_Positions__c);
    }

    @IsTest
    public static void insert_insertActivePosition_ExpectGrantPermissionInPendingActions() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
            testManager.setup();
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today(),
                    FS_Position_End_Date__c = Date.today().addDays(5),
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position__c = 'Communication Officer'
            );

            Test.startTest();
            insert newPosition;
            Test.stopTest();
            testManager.reQueryData();
            System.assertEquals('Grant Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }

    @IsTest
    private static void update_PositionNowDeactive_ExpectRemovePermissionInPendingActions() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
            testManager.setup();
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today(),
                    FS_Position_End_Date__c = Date.today().addDays(5),
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position__c = 'Communication Officer'
            );
            insert newPosition;

            Test.startTest();
            newPosition.FS_Position_End_Date__c = Date.today().addDays(-1);
            newPosition.FS_Position_Start_Date__c = Date.today().addDays(-2);
            newPosition.FS_Is_Active__c = false;
            update newPosition;
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals('Grant Chapter Distributed Marketing Permissions;Remove Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }

    @IsTest
    private static void delete_CommunicationOfficerPosition_ExpectRemovePermissionPendingActions() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
            testManager.setup();
            FS_Position__c newPosition = new FS_Position__c(
                    FS_Position_Start_Date__c = Date.today(),
                    FS_Position_End_Date__c = Date.today().addDays(5),
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position__c = 'Communication Officer'
            );
            insert newPosition;

            Test.startTest();
            delete newPosition;
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals('Grant Chapter Distributed Marketing Permissions;Remove Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }

    public static Account createAccount(String name) {
        Account acc = new Account();
        acc.Name = name;
        return acc;
    }

    public static Contact createContact(String lName, String emailId) {
        Contact oContact = new Contact();
        oContact.FirstName = lName;
        oContact.LastName = lName;
        oContact.Email = emailId;
        return oContact;
    }

    public static PagesApi__Site__c createCommunitySite(OrderApi__Business_Group__c busGroup) {

        PagesApi__Site__c site = new PagesApi__Site__c(
                Name = 'Test Site',
                OrderApi__Business_Group__c = busGroup.Id
        );

        insert site;
        return site;
    }

    public static PagesApi__Community_Group__c createCommunityGroup(PagesApi__Site__c site) {

        PagesApi__Community_Group__c communityGroup = new PagesApi__Community_Group__c(
            Name = 'Test Group',
            PagesApi__Enable_Members__c = true,
            PagesApi__Privacy_Setting__c = 'Public',
            PagesApi__Is_Published__c = true,
            PagesApi__Site__c = site.Id,
            PagesApi__Type__c = 'Chapter'
        );
        insert communityGroup;
        return communityGroup;
    }
}