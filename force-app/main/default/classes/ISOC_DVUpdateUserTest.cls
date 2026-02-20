@istest
public class ISOC_DVUpdateUserTest {
   
    @isTest
    static void updateDataTest_Pass(){
        Integer x = 1, y;
        
        y = ISOC_DVUpdateUser.updateData(x);
        
        System.assertEquals(2,y,'calulated value of 2');
        System.debug('Hello World and addition is' + y);
    }
    
/*   TM Commented out 12/8/23 as the file is marked for deletion and no longer needed

       
    @isTest
    static void updateDataTest_Pass(){
        
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US', ISOC_Global_Member__c = true);
       // insert con;  
        list<Contact> conList = new list<Contact>();
        conList.add(con);
        insert conList;
           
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
        //20th
        List<String> ids = new List<String>();
        ids.add(usrList.get(0).ID);
        
        makeCallOutTest_Pass();
        ISOC_DVUpdateUser.updateData(ids);
    }

    
  /*  @isTest
    static void updateDataTest_Fail(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US', ISOC_Global_Member__c = true);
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
        ISOC_DVUpdateUser.updateData(usrList);
        
       // try {
                makeCallOutTest_Fail();
        		ISOC_DVUpdateUser.updateData(usrList);
                System.assert(false,'An exception should be thrown');
            }
            catch(Exception ex) {
                System.assert(ex instanceof ISOC_DVUpdateUserCallout.ISOC_DVUpdateUserCalloutException, 'Exception should be of correct type');
            }
    } 
    
    
    @isTest
    static void updateDataTest_Error(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US', ISOC_Global_Member__c = true);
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
        //20th
        List<String> ids = new List<String>();
        ids.add(usrList.get(0).ID);
        
        makeCallOutTest_Error();
        ISOC_DVUpdateUser.updateData(ids);
    }
    
    
   /* @isTest
    static void updateDataTest_NoContact(){
        // create account
        Account acc = new Account(Name = 'Lucy Lawless Person');
        insert acc;
        
        // create contact and user record
        Contact con = new Contact (FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless@hello.com', AccountId = acc.Id, MailingCountryCode = 'US', ISOC_Global_Member__c = true);
        insert con;  
           
        User usr = new User (
            FirstName = 'Lucy', LastName = 'Lawless', Email = 'lucy.lawless.y@hello.com', Username = 'lucy.lawless.y@hello.com' + System.currentTimeMillis(), 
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
        ISOC_DVUpdateUser.updateData(usrList);
    } 
    
    
    @isTest
    static void makeCallOutTest_Pass(){
        
        String FirstName = 'Lucy';
        String LastName = 'Lawless';
        String Email = 'lucy.lawless@hello.com';
        Boolean GlobalMember = true;
        String FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz';
        
        String testBodyString = JSON.serialize('{"FirstName":"'+FirstName+'",'+
                            '"LastName":"'+LastName+'",'+
                            '"Email":"'+Email+'",'+
                            '"ISOC_Global_Member__c":"'+GlobalMember+'",'+
                            '"FederationIdentifier":"'+FederationIdentifier+'"}');
         
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(200, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            ISOC_DVUpdateUserCallout.makeCallOut(FirstName, LastName, Email, GlobalMember, FederationIdentifier, 200);
       // 	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
      //  system.assertEquals(1, callouts, 'A callout should be made');
    }
    
    
    @isTest
    static void makeCallOutTest_Error(){
        
        String FirstName = 'Lucy';
        String LastName = 'Lawless';
        String Email = 'lucy.lawless@hello.com';
        Boolean GlobalMember = true;
        String FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz';
        
        String testBodyString = JSON.serialize('{"FirstName":"'+FirstName+'",'+
                            '"LastName":"'+LastName+'",'+
                            '"Email":"'+Email+'",'+
                            '"ISOC_Global_Member__c":"'+GlobalMember+'",'+
                            '"FederationIdentifier":"'+FederationIdentifier+'"}');
         
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            ISOC_DVUpdateUserCallout.makeCallOut(FirstName, LastName, Email, GlobalMember, FederationIdentifier, 400);
        //	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
      //  system.assertEquals(1, callouts, 'A callout should be made');
    }
    
    
 /*   @isTest
    static void makeCallOutTest_Fail(){

        String FirstName = 'Lucy';
        String LastName = 'Lawless';
        String Email = 'lucy.lawless@hello.com';
        Boolean GlobalMember = true;
        String FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz';
        
        Test.startTest();
        	Test.setMock(HttpCalloutMock.class, new UnauthorizedEndpointResponse());
        	ISOC_DVUpdateUserCallout.makeCallOut(FirstName, LastName, Email, GlobalMember, FederationIdentifier, 400);
        	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
       // system.assertEquals(0, callouts, 'No callouts should be made');
    } 

//    @TestVisible 
	class UnauthorizedEndpointResponse implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            CalloutException e = (CalloutException)CalloutException.class.newInstance();
            e.setMessage('Unauthorized endpoint, please check Setup->Security->Remote site settings.');
            throw e;
        }
    } */
}