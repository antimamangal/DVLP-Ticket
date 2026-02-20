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
public without sharing class FS_PositionForCGRoutingRuleTest {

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
        con.FirstName = 'Test First Name';
        con.Email = 'test@test.off';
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

    @IsTest 
    private static void onActiveCGM_InsertActivePositions_ExpectCGMLinked() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
            PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
            PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id//,
        );

        insert communityGroupMember;

        List<FS_Position__c> positions = new List<FS_Position__c>();
        FS_Position__c newPosition = new FS_Position__c(
            FS_Position_Start_Date__c = Date.today().addDays(-5),
            FS_Position_End_Date__c = Date.today().addDays(5),
            FS_Community_Group_Member__c = communityGroupMember.Id,
            FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
            FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
            FS_Community_Group_Type__c = 'Working Group',
            FS_Position__c = 'Chapter President/Leader/Chair',
            FS_Is_Active__c = true
        );
        positions.add(newPosition);

        FS_Position__c newPosition2 = new FS_Position__c(
            FS_Position_Start_Date__c = Date.today().addDays(-5),
            FS_Position_End_Date__c = Date.today().addDays(5),
            FS_Community_Group_Member__c = communityGroupMember.Id,
            FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
            FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
            FS_Community_Group_Type__c = 'Working Group',
            FS_Position__c = 'Officer',
            FS_Is_Active__c = true
        );
        positions.add(newPosition2);

        insert positions;

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT FS_Positions__c
                FROM PagesApi__Community_Group_Member__c
                WHERE PagesApi__Contact__c = :communityGroupMember.PagesApi__Contact__c
        ];

        System.assertEquals('Chapter President/Leader/Chair, Officer', communityGroupMemberAfterUpdate.FS_Positions__c);
    }

    @IsTest
    private static void onActiveCGM_InsertInActivePositions_ExpectNoCGMLinked() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id//,
        );

        insert communityGroupMember;

        List<FS_Position__c> positions = new List<FS_Position__c>();
        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-1),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
                FS_Community_Group_Type__c = 'Working Group',
                FS_Position__c = 'Chapter President/Leader/Chair',
                FS_Is_Active__c = false
        );
        positions.add(newPosition);

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-2),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
                FS_Community_Group_Type__c = 'Working Group',
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );
        positions.add(newPosition2);

        insert positions;

        PagesApi__Community_Group__c cgApterUpdate = [
                SELECT PagesApi__Search_Results_Sort_Field__c, PagesApi__Search_Results_Sort_Order__c
                FROM PagesApi__Community_Group__c
                WHERE Id =: communityGroupMember.PagesApi__Community_Group__c
                LIMIT 1
        ];

        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Field__c);
        System.assertEquals(null, cgApterUpdate.PagesApi__Search_Results_Sort_Order__c);
    }

    @IsTest
    private static void onActiveCGM_InsertOneActiveOneInactivePosition_ExpectOneCGMLinkedAndOneNonLinked() {
        initiatePositionToCGMapping();

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id//,
        );

        insert communityGroupMember;

        List<FS_Position__c> positions = new List<FS_Position__c>();
        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(10),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
                FS_Community_Group_Type__c = 'Working Group',
                FS_Position__c = 'Chapter President/Leader/Chair',
                FS_Is_Active__c = true
        );
        positions.add(newPosition);

        FS_Position__c newPosition2 = new FS_Position__c(
                FS_Position_Start_Date__c = Date.today().addDays(-5),
                FS_Position_End_Date__c = Date.today().addDays(-2),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Contact__c = communityGroupMember.PagesApi__Contact__c,
                FS_Community_Group_Type__c = 'Working Group',
                FS_Position__c = 'Officer',
                FS_Is_Active__c = false
        );
        positions.add(newPosition2);

        insert positions;

        PagesApi__Community_Group_Member__c communityGroupMemberAfterUpdate = [
                SELECT FS_Positions__c
                FROM PagesApi__Community_Group_Member__c
                WHERE PagesApi__Contact__c = :communityGroupMember.PagesApi__Contact__c
        ];

        System.assertEquals('Chapter President/Leader/Chair', communityGroupMemberAfterUpdate.FS_Positions__c);
    }
}