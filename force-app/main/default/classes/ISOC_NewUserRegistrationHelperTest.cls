@isTest
public with sharing class ISOC_NewUserRegistrationHelperTest {
    
    static final ISOC_Azure_ClientCredentials__mdt AZURE_CREDS = ISOC_SelfRegistrationCallout.AZURE_CREDS;
    static final String ACCESS_TOKEN = 'eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiIsIng1dCI6Ik5HVEZ2ZEstZnl0aEV1Q';
    static final String FEDERATION_ID = '87d349ed-44d7-43e1-9a83-5f2406dee5bd';
    static final String USER_EMAIL = 'testy.mctesterson@test.com';
    static final String COMM_USER_FN = 'Testy';
    static final String COMM_USER_LN = 'McTesterson';
    static final String DISPLAY_NAME = COMM_USER_FN + ' ' + COMM_USER_LN;
    static final string RETURN_URI = 'www.test.com';

    public static void dataSetup() {

        UserRole portalRole = [SELECT id, name FROM UserRole LIMIT 1];
        User usr = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND  IsActive = true LIMIT 1];
        
        System.RunAs(usr) {

            Account testAccount = new Account();
            testAccount.Name = 'Test Account';
            testAccount.BillingCity = 'Arlington';
            testAccount.BillingCountryCode = 'GB';
            testAccount.BillingStreet = '2711 Arlington St';
            testAccount.BillingPostalCode = '22201';
            insert testAccount;

            Contact testContact = new Contact();
            testContact.Accountid = testAccount.Id;
            testContact.LastName = 'Testy';
            testContact.FirstName = 'McTesterson';
            testContact.MailingCountryCode  = 'US';
            testContact.Email  = USER_EMAIL;
            insert testContact;

            User commUser = new User(
                ProfileId = [
                    SELECT Id
                    FROM Profile
                    WHERE Name = 'Customer Community Login User'
                ]
                ?.Id,
                FirstName = COMM_USER_FN,
                LastName = COMM_USER_LN,
                Email = USER_EMAIL,
                Username = USER_EMAIL + System.currentTimeMillis(),
                CompanyName = 'TEST',
                Title = 'title',
                Alias = 'auser',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ContactId = testContact.Id,
                LocaleSidKey = 'en_US'
            );
            insert commUser;
        }
    }

    @isTest
    static void createAzureB2CUserTest() {

        dataSetup();    
        
        String tokenEndPoint = 'https://login.microsoftonline.com/' + AZURE_CREDS.Tenant_ID__c + '/oauth2/v2.0/token';
        Map<String,String> testBodyGetToken = new Map<String,String>();
        testBodyGetToken.put('access_token',ACCESS_TOKEN);
        testBodyGetToken.put('token_type','Bearer');
        testBodyGetToken.put('expires_in','3599');
        testBodyGetToken.put('scope','https%3A%2F%2Fgraph.microsoft.com%2Fmail.read');
        testBodyGetToken.put('refresh_token','AwABAAAAvPM1KaPlrEqdFSBzjqfTGAMxZGUTdM0t4B4');
        testBodyGetToken.put('id_token','eyJ0eXAiOiJKV1QiLCJhbGciOiJub25lIn0.eyJhdWQiOiIyZDRkMTFhMi1mODE0LTQ2YTctOD');
        String testBodyGetTokenString = JSON.serialize(testBodyGetToken);
        
        String createUserEndpoint = 'https://graph.microsoft.com/v1.0/users/';
        Map<String,String> testBodyCreateUser = new Map<String,String>();
        testBodyCreateUser.put('id',FEDERATION_ID);
        testBodyCreateUser.put('displayName',DISPLAY_NAME);
        String testBodyCreateUserString = JSON.serialize(testBodyCreateUser);

  //      String updateUserEndpoint = 'https://graph.microsoft.com/v1.0/users/' + FEDERATION_ID + '/authentication/emailMethods';
  //      Map<String,String> testBodyUpdateMFA = new Map<String,String>();
  //      String testBodyUpdateMFAString = JSON.serialize(testBodyUpdateMFA);

        Test.startTest();

            ISOC_TestMockGenerator getTokenMock = new ISOC_TestMockGenerator(200, testBodyGetTokenString);
            ISOC_TestMockGenerator createUserMock = new ISOC_TestMockGenerator(201, testBodyCreateUserString);
   //         ISOC_TestMockGenerator updateUserMock = new ISOC_TestMockGenerator(201, testBodyUpdateMFAString);

            ISOC_TestMultiMockGenerator multiMock = new ISOC_TestMultiMockGenerator();
            multiMock.addCalloutMock(tokenEndPoint, getTokenMock);
            multiMock.addCalloutMock(createUserEndpoint, createUserMock);
     //       multiMock.addCalloutMock(updateUserEndpoint, updateUserMock);

            Test.setMock(HTTPCalloutMock.class, multiMock);

            ISOC_NewUserRegistrationHelper.testUrl = RETURN_URI;
            User commUser = [SELECT Id, Email, FirstName, LastName, ContactId, Contact.ISOC_Global_Member__c FROM User WHERE FirstName = :COMM_USER_FN LIMIT 1]; 
            String actualReturnUrl = ISOC_NewUserRegistrationHelper.createAzureB2CUser(commUser);

        Test.stopTest();

        System.assert(!String.isEmpty(actualReturnUrl), 'The return url should be set');
       // TM 06/09 System.assert(actualReturnUrl.contains(RETURN_URI), 'Return url should contain the expected return_uri');
        
    }

    @isTest
    static void createAzureUserFSTest() {
        
        dataSetup();
        
        String tokenEndPoint = 'https://login.microsoftonline.com/' + AZURE_CREDS.Tenant_ID__c + '/oauth2/v2.0/token';
        Map<String,String> testBodyGetToken = new Map<String,String>();
        testBodyGetToken.put('access_token',ACCESS_TOKEN);
        testBodyGetToken.put('token_type','Bearer');
        testBodyGetToken.put('expires_in','3599');
        testBodyGetToken.put('scope','https%3A%2F%2Fgraph.microsoft.com%2Fmail.read');
        testBodyGetToken.put('refresh_token','AwABAAAAvPM1KaPlrEqdFSBzjqfTGAMxZGUTdM0t4B4');
        testBodyGetToken.put('id_token','eyJ0eXAiOiJKV1QiLCJhbGciOiJub25lIn0.eyJhdWQiOiIyZDRkMTFhMi1mODE0LTQ2YTctOD');
        String testBodyGetTokenString = JSON.serialize(testBodyGetToken);
        
        String createUserEndpoint = 'https://graph.microsoft.com/v1.0/users/';
        Map<String,String> testBodyCreateUser = new Map<String,String>();
        testBodyCreateUser.put('id',FEDERATION_ID);
        testBodyCreateUser.put('displayName',DISPLAY_NAME);
        String testBodyCreateUserString = JSON.serialize(testBodyCreateUser);

   //     String updateUserEndpoint = 'https://graph.microsoft.com/v1.0/users/' + FEDERATION_ID + '/authentication/emailMethods';
   //     Map<String,String> testBodyUpdateMFA = new Map<String,String>();
    //    String testBodyUpdateMFAString = JSON.serialize(testBodyUpdateMFA);

        Test.startTest();

            ISOC_TestMockGenerator getTokenMock = new ISOC_TestMockGenerator(200, testBodyGetTokenString);
            ISOC_TestMockGenerator createUserMock = new ISOC_TestMockGenerator(201, testBodyCreateUserString);
   //         ISOC_TestMockGenerator updateUserMock = new ISOC_TestMockGenerator(201, testBodyUpdateMFAString);

            ISOC_TestMultiMockGenerator multiMock = new ISOC_TestMultiMockGenerator();
            multiMock.addCalloutMock(tokenEndPoint, getTokenMock);
            multiMock.addCalloutMock(createUserEndpoint, createUserMock);
    //        multiMock.addCalloutMock(updateUserEndpoint, updateUserMock);

            Test.setMock(HTTPCalloutMock.class, multiMock);

            ISOC_NewUserRegistrationHelper.testUrl = 'www.test.com';
            User commUser = [SELECT Id, Email, FirstName, LastName, ContactId, Contact.ISOC_Global_Member__c FROM User WHERE FirstName = :COMM_USER_FN LIMIT 1]; 
            Map<String,Object> actualResult = FS_NewUserRegistrationController.createAzureUser(commUser.Id);

        Test.stopTest();
		
        String actualReturnUrl = (String)actualResult.get('ReturnURL');
        System.assertNotEquals(null, actualReturnUrl, 'The return url should be set');
        // TM 06/09 System.assert(actualReturnUrl.contains(RETURN_URI),'Return url should contain the expected return_uri'); 
    }
    
}