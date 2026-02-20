/**
 * Created by bdogan on 5/3/24.
 */

@IsTest
public without sharing class ISOC_LimitChapterLeaderPositionRRTest {
    private static final String COMMUNITY_GROUP_ABC = 'Community Group ABC';
    private static final String COMMUNITY_GROUP_XYZ = 'Community Group XYZ';
    private static final String TEST_CONTACT1_NAME = 'TestContact1';
    private static final String TEST_CONTACT2_NAME = 'TestContact2';
    private static final String TEST_CONTACT3_NAME = 'TestContact3';
    private static final String POSITION_OFFICER = 'Officer';
    private static final String POSITION_BOARD_MEMBER = 'Chapter Board Member';

    @TestSetup
    private static void makeData() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        // Register FS_Financial_Period__c object
        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_Position.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(FS_Position__c.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);
        Framework.Config.push(regObjs);

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = ISOC_LimitChapterLeaderPositionRR.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = FS_Position__c.getSObjectType().getDescribe().getName();
        routingRule.executionOrder = 20;
        rules.add(routingRule);
        Framework.Config.push(rules);

        Account account = new Account(Name = 'TestAccount');
        insert account;

        List<Contact> contactList = new List<Contact>{
                new Contact(FirstName = 'Test', LastName = TEST_CONTACT1_NAME, Email = 'Test@fs.com', MailingCountry = 'United States'),
                new Contact(FirstName = 'Test', LastName = TEST_CONTACT2_NAME, Email = 'Test@fs.com', MailingCountry = 'United States'),
                new Contact(FirstName = 'Test', LastName = TEST_CONTACT3_NAME, Email = 'Test@fs.com', MailingCountry = 'United States')
        };
        insert contactList;

        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        PagesApi__Site__c site = new PagesApi__Site__c(Name = 'Test Site', OrderApi__Business_Group__c = businessGroup.Id);
        insert site;

        List<PagesApi__Community_Group__c> communityGroups = new List<PagesApi__Community_Group__c>();
        communityGroups.add(createCommunityGroup(COMMUNITY_GROUP_ABC, site.Id));
        communityGroups.add(createCommunityGroup(COMMUNITY_GROUP_XYZ, site.Id));
        insert communityGroups;
    }

    @IsTest
    private static void testCommunityGroupMemberLimit_AddPositionWithoutOverlapping_ExpectNoErrors() {
        ISOC_LimitChapterLeaderPositionRR.setPositionNameLimitMap(getTestPositionNamePositionLimitMap());

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME)
        );
        insert communityGroupMember;

        Test.startTest();
        FS_Position__c newPosition = createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMember, POSITION_OFFICER);
        insert newPosition;
        Test.stopTest();

        Assert.isTrue(!newPosition.hasErrors());
    }

    @IsTest
    private static void testCommunityGroupMemberLimit_AddPositionWithOverlapping_ExpectValidationError() {
        ISOC_LimitChapterLeaderPositionRR.setPositionNameLimitMap(getTestPositionNamePositionLimitMap());

        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME)
        );
        insert communityGroupMember;

        String errorMessage = '';
        try {
            Test.startTest();
            List<FS_Position__c> positionList = new List<FS_Position__c>{
                    createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMember, POSITION_OFFICER),
                    createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMember, POSITION_OFFICER)
            };
            insert positionList;
            Test.stopTest();
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }

        Assert.isTrue(errorMessage.contains(System.Label.ISOC_Limit_Leadership_Overlap_Error));
    } 

    @IsTest
    private static void testCommunityGroupMemberLimit_AddPositionInDifferentCommunities_ExpectNoErrors() {
        ISOC_LimitChapterLeaderPositionRR.setPositionNameLimitMap(getTestPositionNamePositionLimitMap());

        List<PagesApi__Community_Group_Member__c> communityGroupMembers = new List<PagesApi__Community_Group_Member__c>{
                new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME)),
                new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_XYZ),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME))
        };
        insert communityGroupMembers;

        String errorMessage = '';
        List<FS_Position__c> positionList = new List<FS_Position__c>{
                createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[0], POSITION_OFFICER),
                createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[1], POSITION_OFFICER)
        };

        try {
            Test.startTest();
            insert positionList;
            Test.stopTest();
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }

        Assert.isTrue(!positionList[0].hasErrors());
        Assert.isTrue(!positionList[1].hasErrors());
        //Assert.isTrue(String.isEmpty(errorMessage));
    }

    @IsTest
    private static void testCommunityLevelLimit_AddPositionBelowMaxLimit_ExpectNoErrors() {
        ISOC_LimitChapterLeaderPositionRR.setPositionNameLimitMap(getTestPositionNamePositionLimitMap());

        List<PagesApi__Community_Group_Member__c> communityGroupMembers = new List<PagesApi__Community_Group_Member__c>{
                new PagesApi__Community_Group_Member__c(
                        PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME)
                ),
                new PagesApi__Community_Group_Member__c(
                        PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT2_NAME)
                )
        };
        insert communityGroupMembers;

        Test.startTest();
        List<FS_Position__c> positionList = new List<FS_Position__c>{
                createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[0], POSITION_OFFICER),
                createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[1], POSITION_OFFICER)
        };
        insert positionList;
        Test.stopTest();

        Assert.isTrue(!positionList[0].hasErrors());
        Assert.isTrue(!positionList[1].hasErrors());
    }

    @IsTest
    private static void testCommunityLevelLimit_AddPositionAboveMaxLimit_ExpectValidationError() {
        ISOC_LimitChapterLeaderPositionRR.setPositionNameLimitMap(getTestPositionNamePositionLimitMap());

        List<PagesApi__Community_Group_Member__c> communityGroupMembers = new List<PagesApi__Community_Group_Member__c>{
                new PagesApi__Community_Group_Member__c(
                        PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT1_NAME)
                ),
                new PagesApi__Community_Group_Member__c(
                        PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT2_NAME)
                ),
                new PagesApi__Community_Group_Member__c(
                        PagesApi__Community_Group__c = getCommunityGroupId(COMMUNITY_GROUP_ABC),
                        PagesApi__Contact__c = getContactId(TEST_CONTACT3_NAME)
                )
        };
        insert communityGroupMembers;

        String errorMessage = '';
        try {
            Test.startTest();
            List<FS_Position__c> positionList = new List<FS_Position__c>{
                    createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[0], POSITION_BOARD_MEMBER),
                    createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[1], POSITION_BOARD_MEMBER),
                    createPosition(Date.today().addDays(-5), Date.today().addDays(5), communityGroupMembers[2], POSITION_BOARD_MEMBER)
            };
            insert positionList;
            Test.stopTest();
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }

        Assert.isTrue(errorMessage.contains(System.Label.ISOC_Limit_Leadership_Position_Error));
    }

    private static PagesApi__Community_Group__c createCommunityGroup(String groupName, Id siteId) {
        PagesApi__Community_Group__c communityGroup = new PagesApi__Community_Group__c(
                Name = groupName,
                PagesApi__Enable_Members__c = true,
                PagesApi__Privacy_Setting__c = 'Public',
                PagesApi__Is_Published__c = true,
                PagesApi__Site__c = siteId,
                PagesApi__Type__c = 'Chapter');
        return communityGroup;
    }

    private static FS_Position__c createPosition(Date startDate, Date endDate, PagesApi__Community_Group_Member__c communityGroupMember, String position) {
        FS_Position__c newPosition = new FS_Position__c(
                FS_Position_Start_Date__c = startDate,
                FS_Position_End_Date__c = endDate,
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Position__c = position
        );
        return newPosition;
    }

    private static Id getCommunityGroupId(String communityGroupName) {
        PagesApi__Community_Group__c communityGroup = [
                SELECT Id, Name
                FROM PagesApi__Community_Group__c
                WHERE Name = :communityGroupName
        ];
        return communityGroup.Id;
    }

    private static Id getContactId(String contactLastName) {
        Contact contact = [
                SELECT Id, Name
                FROM Contact
                WHERE LastName = :contactLastName
        ];
        return contact.Id;
    }

    private static Map<String, Integer> getTestPositionNamePositionLimitMap() {
        Map<String, Integer> positionNamePositionLimitMap = new Map<String, Integer>{
                ISOC_LimitChapterLeaderPositionRRTest.POSITION_OFFICER => 2,
                ISOC_LimitChapterLeaderPositionRRTest.POSITION_BOARD_MEMBER => 2
        };
        return positionNamePositionLimitMap;
    }
}