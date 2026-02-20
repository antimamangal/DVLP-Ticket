@isTest
private class ISOC_NoMissionRelatedActivity_Test {
    
    @testSetup
    static void setupTestData() {
        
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
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert manager;
        
        // Create Account
        Account acc = new Account(
            Name = 'Test Account',
            ISOC_Engagement_Manager__c = manager.Id
        );
        insert acc;
        
        // Create Community Groups with 0 Mission Activity
        List<PagesApi__Community_Group__c> groups = new List<PagesApi__Community_Group__c>();
        
        for(Integer i = 0; i < 3; i++) {
            groups.add(new PagesApi__Community_Group__c(
                Name = 'Test Group ' + i,
                ISOC_Account__c = acc.Id,
                ISOC_Charter_Date__c = System.Today(),
                ISOC_Current_FY_Mission_Related_Activity__c = 0
            ));
        }
        
        insert groups;
        
    }
    
    
    @isTest
    static void testBatchExecution() {
        
        Test.startTest();
        ISOC_NoMissionRelatedActNotification batchObj = 
            new ISOC_NoMissionRelatedActNotification();
        Database.executeBatch(batchObj, 200);
        Test.stopTest();
        
        System.assertNotEquals(1, Limits.getEmailInvocations());
    }
    
    
    @isTest
    static void testSchedulableExecution() {
        
        Test.startTest();
        String cronExp = '0 0 0 15 3 ? 2026';
        System.schedule(
            'Test No Mission Activity Job',
            cronExp,
            new ISOC_NoMissionRelatedActNotification()
        );
        Test.stopTest();
		
        System.assertNotEquals(1, Limits.getEmailInvocations());
    }
}