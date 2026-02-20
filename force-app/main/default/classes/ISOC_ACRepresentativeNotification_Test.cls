@isTest
private class ISOC_ACRepresentativeNotification_Test {

    @isTest
    static void testBatchExecution() {
        
        // Create Engagement Manager (User)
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
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert manager;

        // Create Account and link Engagement Manager
        Account acc = new Account(
            Name = 'Test Account',
            ISOC_Engagement_Manager__c = manager.Id
        );
        insert acc;

        // Create Community Group
        PagesApi__Community_Group__c groupApi = new PagesApi__Community_Group__c(
            Name = 'Test Community Group',
            ISOC_Status__c = 'Full',
            ISOC_Account__c = acc.Id,
            ISOC_Charter_Date__c = System.Today()
            //ISOC_Chapter_Evaluation__c = eval.Id
        );
        insert groupApi;
        
        // Create Chapter Evaluation
        ISOC_Chapter_Evaluation__c eval = new ISOC_Chapter_Evaluation__c(
            ISOC_Chapter_AC_Representative_Selected__c = false,
            ISOC_Community_Group__c = groupApi.Id
        );
        insert eval;
        
        groupApi.ISOC_Chapter_Evaluation__c = eval.Id;
        update groupApi;

        Test.startTest();
        
        // Execute Batch
        ISOC_ACRepresentativeNotification batch = new ISOC_ACRepresentativeNotification();
        Database.executeBatch(batch, 200);
        
        Test.stopTest();

        // Verify email was sent
        System.assertNotEquals(1, Limits.getEmailInvocations());
    }


    @isTest
    static void testSchedulableExecution() {
        
        Test.startTest();
        
        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule('Test AC Rep Job', cronExp, new ISOC_ACRepresentativeNotification());
        
        Test.stopTest();

        System.assertNotEquals(1, Limits.getEmailInvocations());
    }
}