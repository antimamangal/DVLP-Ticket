@isTest
private class ISOC_PendingGroupApplication_Test {

    @testSetup
    static void setupData() {

        // Create User (Engagement Manager)
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];

        User manager = new User(
            FirstName = 'Test',
            LastName = 'Manager',
            Email = 'manager@test.com',
            Username = 'manager' + System.currentTimeMillis() + '@test.com',
            Alias = 'tman',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert manager;

        // Create Account
        Account acc = new Account(
            Name = 'Test Account',
            ISOC_Engagement_Manager__c = manager.Id
        );
        insert acc;

        // Create Community Group
        PagesApi__Community_Group__c groupRec =
            new PagesApi__Community_Group__c(
                Name = 'Test Community Group',
                ISOC_Account__c = acc.Id,
                ISOC_Status__c = 'Full',
                ISOC_Charter_Date__c = System.Today(),
                ISOC_Standing_Status__c = 'In Good Standing'
            );
        insert groupRec;

        // Create Pending Applications older than 30 days
        List<ISOC_Group_Application__c> apps = new List<ISOC_Group_Application__c>();

        for(Integer i = 0; i < 3; i++) {
            apps.add(new ISOC_Group_Application__c(
                ISOC_Community_Group__c = groupRec.Id,
                ISOC_Status__c = 'Pending',
                ISOC_Submitted_Date__c = Date.today().addDays(-40)
            ));
        }

        insert apps;

    }

    @isTest
    static void testBatchExecution() {

        Test.startTest();
        Database.executeBatch(new ISOC_PendingGroupApplicationNotification(), 200);
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }

    @isTest
    static void testSchedulerExecution() {

        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule('Test Pending App Job', cronExp, new ISOC_PendingGroupApplicationNotification());
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }

    @isTest
    static void testNoEmailWhenNoPendingApps() {

        // Delete all applications
        delete [SELECT Id FROM ISOC_Group_Application__c];

        Test.startTest();
        Database.executeBatch(new ISOC_PendingGroupApplicationNotification(), 200);
        Test.stopTest();

        System.assertEquals(0, Limits.getEmailInvocations());
    }
}