@isTest
public class ISOC_DVUnBlockUserTest {
    
    final static String FEDERATION_ID = '87d349ed-44d7-43e1-9a83-5f2406dee5bd';
    
    @isTest
    static void getUserDataTest() {
        
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
      	/* getUser: test contact with a user record */
        Map<String, Object> test = new Map<String, Object>(); 
        test = ISOC_DVUnBlockUser.getUser(con.Id);
    	system.assertequals(test.size(),1);
        
        /* getUser: test contact without a user record */
        Contact con2 = new Contact (FirstName = 'Lucy', LastName = 'Lawless2', Email = 'lucy.lawless2@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con2; 
        
        test = ISOC_DVUnBlockUser.getUser(con2.Id);
    	system.assertequals(test.size(),1);
        
        /* getData: test contact without a user record */
        test = ISOC_DVUnBlockUser.getData(con2.Id);
    	system.assertequals(test.size(),1);
        
        /* getData: test contact with a user record and without a federation ID */
        Contact con3 = new Contact (FirstName = 'Lucy', LastName = 'Lawless3', Email = 'lucy.lawless3@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con3;
        
        User usr3 = new User (
            FirstName = 'Lucy', LastName = 'Lawless3', Email = 'lucy.lawless3@hello.com', Username = con3.Email + System.currentTimeMillis(), 
            Alias = 'lucy.l3',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con3.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '');
    	list<User> usrList3 = new list<User>();
        usrList3.add(usr3); 
       	insert usrList3;

        test = ISOC_DVUnBlockUser.getData(con3.Id);
    	system.assertequals(test.size(),1);
        
        /* getData: test contact with a user record and a federation ID */
		test = ISOC_DVUnBlockUser.getData(con.Id);
        system.assertequals(test.size(),1);
    }
    
    
    @isTest
    static void getUnBlockedUserTest_Pass(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
        makeCallOutTest_Pass();
        System.assertEquals(
            'Success',
            ISOC_DVUnBlockUser.getUnBlockedUser(true, usr.FederationIdentifier)
        );
    }
    
    
    @isTest
    static void getUnBlockedUserTest_Fail(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
        makeCallOutTest_Fail();
        System.assertEquals(
            'Failed',
            ISOC_DVUnBlockUser.getUnBlockedUser(false, usr.FederationIdentifier)
        );
    }
    
    
    @isTest
    static void getUnBlockedUserTest_Error(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
        makeCallOutTest_Error();
        System.assertEquals(
            'Error',
            ISOC_DVUnBlockUser.getUnBlockedUser(true, usr.FederationIdentifier)
        );
    }
    
    
    @isTest
    static void makeCallOutTest_Pass(){

        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);

        String testBodyString = JSON.serialize(testBody);
        String endpoint = System.Label.ISOC_DataVault_UnblockUserEndpoint;
         
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(200, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            ISOC_DVUnBlockUser.makeCallOut(true, FEDERATION_ID, endpoint, 200);
        Test.stopTest();
    }
    
    
    @isTest
    static void makeCallOutTest_Error(){

        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);

        String testBodyString = JSON.serialize(testBody);
        String endpoint = System.Label.ISOC_DataVault_UnblockUserEndpoint;
         
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            ISOC_DVUnBlockUser.makeCallOut(true, FEDERATION_ID, endpoint, 400);
        Test.stopTest();
    }
    
    
    @isTest
    static void makeCallOutTest_Fail(){

        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);

        String testBodyString = JSON.serialize(testBody);
        String endpoint = System.Label.ISOC_DataVault_UnblockUserEndpoint;
         
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(200, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            ISOC_DVUnBlockUser.makeCallOut(false, FEDERATION_ID, endpoint, 200);
        Test.stopTest();
    }
    
    
   @isTest
    static void updateLoginTest_Pass() {
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
        UserLogin usl = [SELECT Id, UserId, IsFrozen from UserLogin WHERE UserId = :usr.Id LIMIT 1];
		ISOC_DVUnBlockUser.updateLogin(true, usl);
    } 
    
    
    @isTest
    static void updateLoginTest_Fail() {
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US');
        insert con;  
       
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', Username = con.Email + System.currentTimeMillis(), 
            Alias = 'lucy.law',
            ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Fonteva Customer Community Login'
                ]
                ?.Id,
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = con.Id,
                LocaleSidKey = 'en_US',
        		FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz');
    	list<User> usrList = new list<User>();
        usrList.add(usr);
        insert usrList;
        
        UserLogin usl = [SELECT Id, UserId from UserLogin WHERE UserId = :usr.Id LIMIT 1];
        ISOC_DVUnBlockUser.updateLogin(false, usl);
    }
}