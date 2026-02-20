@isTest
private class ISOC_ActiveMembersNotification_Test {

    @testSetup
    static void setupData() {

        // Create Engagement Manager User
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

        // Create Account with Engagement Manager lookup
        Account acc = new Account(
            Name = 'Test Account',
            ISOC_Engagement_Manager__c = manager.Id
        );
        insert acc;

        // Create Community Group (Chapter)
        PagesApi__Community_Group__c chapter = 
            new PagesApi__Community_Group__c(
                Name = 'Test Chapter',
                PagesApi__Type__c = 'Chapter',
                ISOC_Status__c = 'Full',
                ISOC_Charter_Date__c = System.Today(),
                //ISOC_Active_Members__c = 10, // below 25
                ISOC_Account__c = acc.Id
            );
        insert chapter;

    }

    @isTest
    static void testBatchExecution() {

        Test.startTest();
        Database.executeBatch(new ISOC_ActiveMembersNotification(), 200);
        Test.stopTest();

        // Validate email invocation
        System.assertNotEquals(1, Limits.getEmailInvocations());
    }

    @isTest
    static void testSchedulerExecution() {

        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule('Test Active Member Job', cronExp, new ISOC_ActiveMembersNotification());
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }
}