@IsTest
private without sharing class FS_LeaderUserServiceTest {

    @IsTest
    private static void register_NewPosition_ExpectPositionRegistered() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        FS_LeaderUserService leaderUserService = new FS_LeaderUserService();

        Test.startTest();
        leaderUserService.register(testManager.testPosition, null);
        Test.stopTest();

        System.assertEquals(testManager.testPosition.Id, leaderUserService.changePositionMapByContactId.get(testManager.testContact.Id).Id);
    }

    @IsTest
    private static void prepare_Upgrade_ExpectMembersDeactivated() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        System.runAs(testManager.testAdminUser) {
            testManager.testContact.FS_Original_Account__c = null;
            update testManager.testContact;
        }

        FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
        leaderUserService.register(testManager.testPosition, null);

        System.runAs(testManager.testAdminUser) {
            Test.startTest();
            leaderUserService.prepare();
            Test.stopTest();
        }

        testManager.reQueryData();

        System.assertEquals(testManager.testCommunityGroup.ISOC_Account__c, testManager.testContact.AccountId);
        System.assertEquals(true, testManager.testContact.FS_Upgrade_User__c);
        System.assertEquals(false, testManager.testContact.FS_Downgrade_User__c);
        System.assertEquals(false, testManager.testContact.FS_Leader_To_AMS_Admin__c);
        System.assertEquals(false, testManager.testContact.FS_AMS_Admin_To_Leader__c);
    }

    @IsTest
    private static void markContactsForUpgradeDowngrade_Upgrade_ExpectContactUpgraded() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.positionToUpgradeList.add(testManager.testPosition);

            Test.startTest();
            leaderUserService.markContactsForUpgradeDowngrade();
            Test.stopTest();

            testManager.reQueryData();

            System.assertEquals(true, testManager.testContact.FS_Upgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Downgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Leader_To_AMS_Admin__c);
            System.assertEquals(false, testManager.testContact.FS_AMS_Admin_To_Leader__c);
        }
    }

    @IsTest
    private static void markContactsForUpgradeDowngrade_UpgradeAMS_ExpectContactUpgraded() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.positionToUpgradeAMSList.add(testManager.testPosition);

            Test.startTest();
            leaderUserService.markContactsForUpgradeDowngrade();
            Test.stopTest();

            testManager.reQueryData();

            System.assertEquals(true, testManager.testContact.FS_Upgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Downgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Leader_To_AMS_Admin__c);
            System.assertEquals(false, testManager.testContact.FS_AMS_Admin_To_Leader__c);
        }
    }

    @IsTest
    private static void markContactsForUpgradeDowngrade_UpgradeFromAMS_ExpectContactUpgraded() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.positionAMSAdminToLeaderList.add(testManager.testPosition);

            Test.startTest();
            leaderUserService.markContactsForUpgradeDowngrade();
            Test.stopTest();

            testManager.reQueryData();

            System.assertEquals(false, testManager.testContact.FS_Upgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Downgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Leader_To_AMS_Admin__c);
            System.assertEquals(true, testManager.testContact.FS_AMS_Admin_To_Leader__c);
        }
    }

    @IsTest
    private static void markContactsForUpgradeDowngrade_Downgrade_ExpectContactUpgraded() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.positionToDowngradeList.add(testManager.testPosition);

            Test.startTest();
            leaderUserService.markContactsForUpgradeDowngrade();
            Test.stopTest();

            testManager.reQueryData();

            System.assertEquals(false, testManager.testContact.FS_Upgrade_User__c);
            System.assertEquals(true, testManager.testContact.FS_Downgrade_User__c);
            System.assertEquals(false, testManager.testContact.FS_Leader_To_AMS_Admin__c);
            System.assertEquals(false, testManager.testContact.FS_AMS_Admin_To_Leader__c);
        }
    }

    @IsTest
    private static void updateContactPendingActions_newPositionActive_ExpectContactToHavePendingActions() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_Position__c pos = new FS_Position__c(
                    FS_Position__c = 'Communication Officer',
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position_Start_Date__c = System.today(),
                    FS_Position_End_Date__c = System.today().addDays(2)
            );
            Test.startTest();
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.updateContactPendingActions(new List<FS_Position__c>{pos}, false);
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals('Grant Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }

    @IsTest
    private static void updateContactPendingActions_NewPosNotActive_ExpectContactToHaveNoPendingActions() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_Position__c pos = new FS_Position__c(
                    FS_Position__c = 'Communication Officer',
                    FS_Is_Active__c = false,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position_Start_Date__c = System.today().addDays(-1),
                    FS_Position_End_Date__c = System.today().addDays(-2)
            );
            Test.startTest();
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.updateContactPendingActions(new List<FS_Position__c>{pos}, false);
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals(null, testManager.testContact.ISOC_Pending_Actions__c);
        }
    }

    @IsTest
    private static void updateContactPendingActions_ActivePosDeleted_ExpectContactToHaveNoPendingActions() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_Position__c pos = new FS_Position__c(
                    FS_Position__c = 'Communication Officer',
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position_Start_Date__c = System.today().addDays(-1),
                    FS_Position_End_Date__c = System.today().addDays(3)
            );
            Test.startTest();
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.updateContactPendingActions(new List<FS_Position__c>{pos}, true);
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals('Remove Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }
    @IsTest
    private static void updateContactPendingActions_NewAndOldPosNowNotActive_ExpectContactToHaveRemovePendingActions() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();

        System.runAs(new User(Id = UserInfo.getUserId())) {
            FS_Position__c oldPos = new FS_Position__c(
                    FS_Position__c = 'Communication Officer',
                    FS_Is_Active__c = true,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position_Start_Date__c = System.today(),
                    FS_Position_End_Date__c = System.today().addDays(2)
            );
            FS_Position__c newPos = new FS_Position__c(
                    FS_Position__c = 'Communication Officer',
                    FS_Is_Active__c = false,
                    FS_Contact__c = testManager.testContact.Id,
                    FS_Position_Start_Date__c = System.today().addDays(-1),
                    FS_Position_End_Date__c = System.today().addDays(-2)
            );
            Test.startTest();
            FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
            leaderUserService.updateContactPendingActions(new List<FS_Position__c>{newPos}, new List<FS_Position__c>{oldPos});
            Test.stopTest();

            testManager.reQueryData();
            System.assertEquals('Remove Chapter Distributed Marketing Permissions', testManager.testContact.ISOC_Pending_Actions__c);
        }
    }
}