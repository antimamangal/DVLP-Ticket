@IsTest
private without sharing class FS_LeaderGroupReactivationTest {

    @IsTest
    private static void execute_Upgrade_ExpectBadgeCreated() {
        FS_LeaderUserTestManager testManager = new FS_LeaderUserTestManager();
        testManager.setup();
        testManager.createBadgeType();

        System.runAs(testManager.testAdminUser) {
            testManager.testContact.FS_Upgrade_User__c = true;
            update testManager.testContact;
        }

        User u = [
                SELECT Contact.FS_Downgrade_User__c
                FROM User
                WHERE Id = :testManager.testUser.Id
        ];

        FS_LeaderGroupReactivateQueueable queueable = new FS_LeaderGroupReactivateQueueable(
                new List<User> { u }, new List<String>(),
                new Set<Id>()
        );

        Test.startTest();
        System.enqueueJob(queueable);
        Test.stopTest();

        testManager.reQueryData();
        List<OrderApi__Badge__c> testBadge = [SELECT OrderApi__Badge_Type__c, OrderApi__Contact__c FROM OrderApi__Badge__c];

        System.assert(checkForBadgeTypeAndContact(testBadge, testManager.testBadgeType.Id, testManager.testContact.Id));
    }

    private static Boolean checkForBadgeTypeAndContact(List<OrderApi__Badge__c> badgeList, Id badgeTypeId, Id contactId) {
        for (OrderApi__Badge__c badge : badgeList) {
            if (badge.OrderApi__Contact__c == contactId && badge.OrderApi__Badge_Type__c == badgeTypeId) {
                return true;
            }
        }
        return false;
    }

}