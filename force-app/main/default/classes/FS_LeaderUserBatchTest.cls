@IsTest
private without sharing class FS_LeaderUserBatchTest {

    @IsTest
    private static void execute_Upgrade_ExpectCommunityUserDeactivated() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);
        testManager.markUserForUpgrade();

        FS_LeaderUserBatch.executeReactivationQueueable = false;
        FS_LeaderUserBatch leaderUserBatch = new FS_LeaderUserBatch();
        leaderUserBatch.start(null);

        List<Contact> contactBatch = [
                SELECT Id
                FROM Contact
                WHERE (FS_Upgrade_User__c = TRUE OR FS_Downgrade_User__c = TRUE OR FS_Leader_To_AMS_Admin__c = TRUE OR FS_AMS_Admin_To_Leader__c = TRUE)
        ];

        Test.startTest();
        leaderUserBatch.execute(null, contactBatch);
        Test.stopTest();

        testManager.reQueryData();

        System.assert(!testManager.testUser.IsActive);
    }

    @IsTest private static void execute_PendingActionGrantPermission_ExpectUserGrantedPermission() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Communication Officer', true);
        testManager.markUserForPendingAction('Grant Chapter Distributed Marketing Permissions');

        FS_LeaderUserBatch.executeReactivationQueueable = false;
        FS_LeaderUserBatch leaderUserBatch = new FS_LeaderUserBatch();
        leaderUserBatch.start(null);

        List<Contact> contactBatch = [
                SELECT Id
                FROM Contact
                WHERE ISOC_Pending_Actions__c != NULL
        ];

        Test.startTest();
        leaderUserBatch.execute(null, contactBatch);
        Test.stopTest();
        
        testManager.reQueryData();

        System.assertNotEquals(null, leaderUserBatch.contactToResetMap.get(testManager.testContact.Id));
    }

    @IsTest
    private static void execute_PendingActionRemovePermission_ExpectUserNoPermission() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Communication Officer', true);
        testManager.markUserForPendingAction('Remove Chapter Distributed Marketing Permissions');
        PermissionSetGroup psg = [SELECT Id FROM PermissionSetGroup WHERE MasterLabel = 'Chapter Distributed Marketing'];

        FS_LeaderUserBatch.executeReactivationQueueable = false;
        FS_LeaderUserBatch leaderUserBatch = new FS_LeaderUserBatch();
        leaderUserBatch.start(null);

        List<Contact> contactBatch = [
                SELECT Id
                FROM Contact
                WHERE ISOC_Pending_Actions__c != NULL
        ];

        Test.startTest();
        leaderUserBatch.execute(null, contactBatch);
        Test.stopTest();

        testManager.reQueryData();

        System.assertNotEquals(null, leaderUserBatch.contactToResetMap.get(testManager.testContact.Id));
    }

    @IsTest
    private static void execute_Upgrade_ExpectLeaderUpdatedToAMSAdmin() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createPosition('Officer', true);
        testManager.markLeaderForUpgrade();

        FS_LeaderUserBatch.executeReactivationQueueable = false;
        FS_LeaderUserBatch leaderUserBatch = new FS_LeaderUserBatch();
        leaderUserBatch.start(null);

        List<Contact> contactBatch = [
                SELECT Id
                FROM Contact
                WHERE (FS_Upgrade_User__c = TRUE OR FS_Downgrade_User__c = TRUE OR FS_Leader_To_AMS_Admin__c = TRUE OR FS_AMS_Admin_To_Leader__c = TRUE)
        ];


        Test.startTest();
        leaderUserBatch.execute(null, contactBatch);
        Test.stopTest();

        testManager.reQueryData();

        System.assertNotEquals(null, leaderUserBatch.contactToResetMap.get(testManager.testContact.Id));
    }

    @IsTest
    private static void finish_ExistingContacts_ScheduleJob() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();

        FS_LeaderUserBatch.executeReactivationQueueable = false;
        FS_LeaderUserBatch leaderUserBatch = new FS_LeaderUserBatch();
        leaderUserBatch.start(null);

        leaderUserBatch.contactToResetMap = new Map<Id, Contact> {
                testManager.testContact.Id => testManager.testContact
        };

        Test.startTest();
        System.runAs(testManager.testAdminUser) {
            leaderUserBatch.finish(null);
        }
        Test.stopTest();

        CronTrigger job = [
                SELECT Id
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :leaderUserBatch.jobName
        ];

        System.assertNotEquals(null, job);
    }
}