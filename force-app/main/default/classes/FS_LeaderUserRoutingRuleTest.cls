@IsTest
private without sharing class FS_LeaderUserRoutingRuleTest {

    @IsTest
    private static void insert_Upgrade_ExpectInsertRun() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.install();

        FS_LeaderUserService.executeBatch = false;

        Test.startTest();
        testManager.createPosition('Chapter AMS Admin', true);
        Test.stopTest();

        testManager.reQueryData();
        System.assert(testManager.testContact.FS_Upgrade_User__c);
        System.assert(!testManager.testContact.FS_Downgrade_User__c);
    }

    @IsTest
    private static void update_DeactivatePosition_ExpectDowngrade() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        FS_LeaderUserTestManager.customerUserProfile = FS_LeaderUserTestManager.AMS_ADMIN_PROFILE_NAME;
        FS_LeaderUserService.testDoNotUpdateContacts = true;
        testManager.setup();
        testManager.createPosition('Chapter AMS Admin', true);
        testManager.install();

        FS_LeaderUserService.executeBatch = false;

        testManager.testPosition.FS_Is_Active__c = false;
        System.runAs(testManager.testAdminUser) {
            Test.startTest();
            update testManager.testPosition;
            Test.stopTest();
        }

        testManager.reQueryData();
        System.assert(!testManager.testContact.FS_Upgrade_User__c);
        System.assert(testManager.testContact.FS_Downgrade_User__c);
    }
}