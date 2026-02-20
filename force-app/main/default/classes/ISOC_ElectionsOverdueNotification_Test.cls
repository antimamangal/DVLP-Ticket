@isTest
private class ISOC_ElectionsOverdueNotification_Test {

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

        // Create Account
        Account acc = new Account(
            Name = 'Test Account',
            ISOC_Engagement_Manager__c = manager.Id
        );
        insert acc;

        // Create Overdue Community Group
        PagesApi__Community_Group__c groupRec =
            new PagesApi__Community_Group__c(
                Name = 'Overdue Chapter',
                ISOC_Status__c = 'Full',
                ISOC_Charter_Date__c = System.Today(),
                ISOC_Next_Election_Date__c = Date.today().addDays(-10),
                ISOC_Account__c = acc.Id
            );
        insert groupRec;

    }

    @isTest
    static void testBatchExecution() {

        Test.startTest();
        Database.executeBatch(new ISOC_ElectionsOverdueNotification(), 200);
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }

    @isTest
    static void testSchedulerExecution() {

        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule(
            'Test Election Job',
            cronExp,
            new ISOC_ElectionsOverdueNotification()
        );
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }

    @isTest
    static void testNoEmailWhenNotOverdue() {

        // Delete existing record
        delete [SELECT Id FROM PagesApi__Community_Group__c];

        // Create future election record
        Account acc = [SELECT Id FROM Account LIMIT 1];

        PagesApi__Community_Group__c futureGroup =
            new PagesApi__Community_Group__c(
                Name = 'Future Chapter',
                ISOC_Status__c = 'Full',
                ISOC_Next_Election_Date__c = Date.today().addDays(10),
                ISOC_Account__c = acc.Id
            );
        insert futureGroup;

        Test.startTest();
        Database.executeBatch(new ISOC_ElectionsOverdueNotification(), 200);
        Test.stopTest();

        System.assertEquals(0, Limits.getEmailInvocations());
    }
}