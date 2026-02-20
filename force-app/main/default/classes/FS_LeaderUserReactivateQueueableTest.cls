@IsTest
private without sharing class FS_LeaderUserReactivateQueueableTest {

    @IsTest
    private static void execute_InsertUserRecords_ExpectUserRecordInserted() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setupNoUser();
        testManager.createPosition('Chapter AMS Admin', true);
        testManager.createBadgeType();
        testManager.reQueryPosition();

        System.runAs(testManager.testAdminUser) {
            testManager.testContact.AccountId = testManager.testCGAccount.Id;
            update testManager.testContact;
        }

        FS_LeaderUserReactivateQueueable reactivateQueueable = new FS_LeaderUserReactivateQueueable(
                new List<User> { testManager.testUser },
                new Map<Id, User> { testManager.testContact.Id => testManager.testUser }
        );

        reactivateQueueable.accountIdByContactIdMap = new Map<Id, Id> {
            testManager.testContact.Id => testManager.testCGAccount.Id
        };

        reactivateQueueable.communityGroupByAccountIdMap = new Map<Id, PagesApi__Community_Group__c> {
            testManager.testCGAccount.Id => testManager.testCommunityGroup
        };

        FS_LeaderUserReactivateQueueable.forceDSA = true;

        Test.startTest();
        reactivateQueueable.execute(null);
        Test.stopTest();

        System.assertEquals(1, reactivateQueueable.insertedUserList.size());
    }

}