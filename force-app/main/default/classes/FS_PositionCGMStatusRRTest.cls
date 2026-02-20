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

/**
 * The scenarios in this class are convered by User Story 7 Scenarios 3, 4 and 5
 */
@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc')
@IsTest
public without sharing class FS_PositionCGMStatusRRTest {

    @TestSetup
    private static void setup(){
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        PagesApi.PackageScripts.install();

        new FS_Position_CGM_InstallationScripts().onInstall(null);

        Account acc = FS_PositionRoutingRuleTest.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = FS_PositionRoutingRuleTest.createContact('Test', 'Test@fs.com');
        con.AccountId = acc.Id;
        insert con;

        //Insert BusinessGroup
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        //Inserting site
        PagesApi__Site__c site = FS_PositionRoutingRuleTest.createCommunitySite(businessGroup);

        //Inserting CommunityGroup
        FS_PositionRoutingRuleTest.createCommunityGroup(site);
    }


    private static void initiatePositionToCGMapping() {
        FS_PositionForCGRoutingRule.setTestSettings(
                new List<FS_Community_Group_Position_Mapping__mdt>{
                        new FS_Community_Group_Position_Mapping__mdt(
                                MasterLabel = 'Leader',
                                Label = 'Leader',
                                FS_Community_Group_Field__c = 'PagesApi__Search_Results_Sort_Field__c'
                        ),
                        new FS_Community_Group_Position_Mapping__mdt(
                                MasterLabel = 'Manager',
                                Label = 'Manager',
                                FS_Community_Group_Field__c = 'PagesApi__Search_Results_Sort_Order__c'
                        )
                }
        );
    }

    // User Story 7 Scenario 3, Scenario 4, Scenario 5 Test 1
    @IsTest
    public static void inActiveCGM_insertPositionWithInactiveDates_ExpectNoCGMLink() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Deactivated',
                PagesApi__Is_Active__c = false
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Leader'
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT Id, FS_Positions__c, PagesApi__Role__c, PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id =: communityGroupMember.Id
        ];

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(false, communityGroupMemberAfterUpdate.PagesApi__Is_Active__c);
        System.assertEquals(false, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
    }

    // User Story 7 Scenario 3, Scenario 4, Scenario 5 Test 2
    @IsTest
    public static void inActiveCGM_insertPositionWithActiveStartDates_ExpectNoCGMLinkedFieldsFilledIn() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Deactivated',
                PagesApi__Is_Active__c = false
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Leader'
        );

        insert newPosition;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT Id, FS_Positions__c, PagesApi__Role__c, PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id =: communityGroupMember.Id
        ];

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(false, communityGroupMemberAfterUpdate.PagesApi__Is_Active__c);
        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
    }

    // User Story 7 Scenario 3, Scenario 4, Scenario 5 Test 3
    @IsTest
    public static void inActiveCGMActivePositions_UpdateCGMToActive_ExpectLinkedCGM() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Deactivated',
                PagesApi__Is_Active__c = false
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Leader'
        );

        insert newPosition;

        communityGroupMember.PagesApi__Is_Active__c = true;
        communityGroupMember.PagesApi__Status__c = 'Active';
        update communityGroupMember;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT Id, FS_Positions__c, PagesApi__Role__c, PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id =: communityGroupMember.Id
        ];

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(true, communityGroupMemberAfterUpdate.PagesApi__Is_Active__c);
        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals((String) communityGroupMember.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
    }

    // User Story 7 Scenario 3, Scenario 4, Scenario 5 Test 4
    @IsTest
    public static void activeCGMActivePositions_UpdateCGMToInActive_ExpectNoLinkedCGM() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Leader'
        );

        insert newPosition;

        communityGroupMember.PagesApi__Is_Active__c = false;
        communityGroupMember.PagesApi__Status__c = 'Deactivated';
        update communityGroupMember;

        FS_Position__c newPositionAfterInsert = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id
                LIMIT 1
        ];

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT Id, FS_Positions__c, PagesApi__Role__c, PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id =: communityGroupMember.Id
        ];

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(false, communityGroupMemberAfterUpdate.PagesApi__Is_Active__c);
        System.assertEquals(true, newPositionAfterInsert.FS_Is_Active__c);
        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
    }


    @IsTest
    public static void inActiveCGMBothActiveAndInActivePosWithInActiveDates_UpdateCGMToActive_ExpectOnlyOneCGMLink() {
        initiatePositionToCGMapping();
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Deactivated',
                PagesApi__Is_Active__c = false
        );
        insert communityGroupMember;

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(-5),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Leader'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(25),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Position__c = 'Manager'
        );

        insert new List<FS_Position__c>{
            newPosition, newPosition2
        };

        communityGroupMember.PagesApi__Is_Active__c = true;
        communityGroupMember.PagesApi__Status__c = 'Active';
        update communityGroupMember;

        List<FS_Position__c> positionsAfterQuery = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id OR Id = :newPosition2.Id
        ];

        FS_Position__c pos1AfterQuery;
        FS_Position__c pos2AfterQuery;
        for (FS_Position__c pos : positionsAfterQuery) {
            if (pos.Id == newPosition.Id) {
                pos1AfterQuery = pos;
            }

            if (pos.Id == newPosition2.Id) {
                pos2AfterQuery = pos;
            }
        }

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT Id, FS_Positions__c, PagesApi__Role__c, PagesApi__Is_Active__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id =: communityGroupMember.Id
        ];

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(true, communityGroupMemberAfterUpdate.PagesApi__Is_Active__c);
        System.assertEquals(false, pos1AfterQuery.FS_Is_Active__c);
        System.assertEquals(true, pos2AfterQuery.FS_Is_Active__c);
        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
        System.assertEquals(communityGroupMemberAfterUpdate.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);

    }


    @IsTest
    public static void twoActiveCGMs_AddActiveSamePositionInBothOneEndsFurtherInFuture_ExpectOnlyOneCGMLinkForOneInFuture() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];

        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );


        Contact contact2 = new Contact(FirstName = 'Test', LastName = 'Contact 2');
        insert contact2;

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = contact2.Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );
        insert new List<PagesApi__Community_Group_Member__c> {communityGroupMember1, communityGroupMember2};

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(25),
                FS_Community_Group_Member__c = communityGroupMember1.Id,
                FS_Position__c = 'Manager'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember2.Id,
                FS_Position__c = 'Manager'
        );

        insert new List<FS_Position__c>{
                newPosition, newPosition2
        };

        List<FS_Position__c> positionsAfterQuery = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id OR Id = :newPosition2.Id
        ];

        FS_Position__c pos1AfterQuery;
        FS_Position__c pos2AfterQuery;
        for (FS_Position__c pos : positionsAfterQuery) {
            if (pos.Id == newPosition.Id) {
                pos1AfterQuery = pos;
            }

            if (pos.Id == newPosition2.Id) {
                pos2AfterQuery = pos;
            }
        }


        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroup.Id
                LIMIT 1
        ];

        System.assertEquals(true, pos1AfterQuery.FS_Is_Active__c);
        System.assertEquals(true, pos2AfterQuery.FS_Is_Active__c);
        System.assertEquals(communityGroupMember1.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);

    }


    @IsTest
    public static void oneActiveOneInactiveCGMs_AddActiveSamePositionInBothInActiveCGMPositionEndsFurtherInFuture_ExpectOnlyOneCGMLinkForActiveCGM() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];

        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Deactivated',
                PagesApi__Is_Active__c = false
        );


        Contact contact2 = new Contact(FirstName = 'Test', LastName = 'Contact 2');
        insert contact2;

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = contact2.Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );
        insert new List<PagesApi__Community_Group_Member__c> {communityGroupMember1, communityGroupMember2};

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(25),
                FS_Community_Group_Member__c = communityGroupMember1.Id,
                FS_Position__c = 'Manager'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember2.Id,
                FS_Position__c = 'Manager'
        );

        insert new List<FS_Position__c>{
                newPosition, newPosition2
        };

        List<FS_Position__c> positionsAfterQuery = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id OR Id = :newPosition2.Id
        ];

        FS_Position__c pos1AfterQuery;
        FS_Position__c pos2AfterQuery;
        for (FS_Position__c pos : positionsAfterQuery) {
            if (pos.Id == newPosition.Id) {
                pos1AfterQuery = pos;
            }

            if (pos.Id == newPosition2.Id) {
                pos2AfterQuery = pos;
            }
        }


        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroup.Id
                LIMIT 1
        ];

        System.assertEquals(true, pos1AfterQuery.FS_Is_Active__c);
        System.assertEquals(true, pos2AfterQuery.FS_Is_Active__c);
        System.assertEquals(communityGroupMember2.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);

    }


    @IsTest
    public static void twoActiveCGMsWithActiveSamePositionInBothOneEndsFurtherInFuture_UpdateFutureCGMToInActive_ExpectOnlyOneCGMLinkForActiveCGM() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];

        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );


        Contact contact2 = new Contact(FirstName = 'Test', LastName = 'Contact 2');
        insert contact2;

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = contact2.Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );
        insert new List<PagesApi__Community_Group_Member__c> {communityGroupMember1, communityGroupMember2};

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(25),
                FS_Community_Group_Member__c = communityGroupMember1.Id,
                FS_Position__c = 'Manager'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember2.Id,
                FS_Position__c = 'Manager'
        );

        insert new List<FS_Position__c>{
                newPosition, newPosition2
        };

        communityGroupMember1.PagesApi__Status__c = 'Deactivated';
        communityGroupMember1.PagesApi__Is_Active__c = false;
        update communityGroupMember1;

        List<FS_Position__c> positionsAfterQuery = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id OR Id = :newPosition2.Id
        ];

        FS_Position__c pos1AfterQuery;
        FS_Position__c pos2AfterQuery;
        for (FS_Position__c pos : positionsAfterQuery) {
            if (pos.Id == newPosition.Id) {
                pos1AfterQuery = pos;
            }

            if (pos.Id == newPosition2.Id) {
                pos2AfterQuery = pos;
            }
        }


        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroup.Id
                LIMIT 1
        ];

        System.assertEquals(true, pos1AfterQuery.FS_Is_Active__c);
        System.assertEquals(true, pos2AfterQuery.FS_Is_Active__c);
        System.assertEquals(communityGroupMember2.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);

    }

    @IsTest
    public static void twoActiveCGMsWithActiveSamePositionInBothOneEndsFurtherInFuture_UpdateEarlierCGMToInActive_ExpectOnlyOneCGMLinkForActiveCGM() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group__c communityGroup = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1];

        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );


        Contact contact2 = new Contact(FirstName = 'Test', LastName = 'Contact 2');
        insert contact2;

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = communityGroup.Id,
                PagesApi__Contact__c = contact2.Id,
                PagesApi__Status__c = 'Active',
                PagesApi__Is_Active__c = true
        );
        insert new List<PagesApi__Community_Group_Member__c> {communityGroupMember1, communityGroupMember2};

        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(25),
                FS_Community_Group_Member__c = communityGroupMember1.Id,
                FS_Position__c = 'Manager'
        );

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-10),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember2.Id,
                FS_Position__c = 'Manager'
        );

        insert new List<FS_Position__c>{
                newPosition, newPosition2
        };

        communityGroupMember2.PagesApi__Status__c = 'Deactivated';
        communityGroupMember2.PagesApi__Is_Active__c = false;
        update communityGroupMember1;

        List<FS_Position__c> positionsAfterQuery = [
                SELECT FS_Community_Group_Member__c, FS_Community_Group_Type__c,
                        FS_Contact__c, FS_Community_Group__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE Id =: newPosition.Id OR Id = :newPosition2.Id
        ];

        FS_Position__c pos1AfterQuery;
        FS_Position__c pos2AfterQuery;
        for (FS_Position__c pos : positionsAfterQuery) {
            if (pos.Id == newPosition.Id) {
                pos1AfterQuery = pos;
            }

            if (pos.Id == newPosition2.Id) {
                pos2AfterQuery = pos;
            }
        }


        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroup.Id
                LIMIT 1
        ];

        System.assertEquals(true, pos1AfterQuery.FS_Is_Active__c);
        System.assertEquals(true, pos2AfterQuery.FS_Is_Active__c);
        System.assertEquals(communityGroupMember1.Id, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);

    }
}