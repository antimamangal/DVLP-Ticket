@isTest
public with sharing class ISOC_SelfRegistrationCalloutTest {
    
    final static String ACCESS_TOKEN = 'eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiIsIng1dCI6Ik5HVEZ2ZEstZnl0aEV1Q';
    final static String FEDERATION_ID = '87d349ed-44d7-43e1-9a83-5f2406dee5bd';
    final static String USER_EMAIL = 'testy.mctesterson@test.com';
    final static String COMM_USER_FN = 'Testy';
    final static String COMM_USER_LN = 'McTesterson';
    final static String DISPLAY_NAME = COMM_USER_FN + ' ' + COMM_USER_LN;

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
    static void getAzureB2CTokenTest_Pass(){
        
        Map<String,String> testBody = new Map<String,String>();
        testBody.put('access_token',ACCESS_TOKEN);
        testBody.put('token_type','Bearer');
        testBody.put('expires_in','3599');
        testBody.put('scope','https%3A%2F%2Fgraph.microsoft.com%2Fmail.read');
        testBody.put('refresh_token','AwABAAAAvPM1KaPlrEqdFSBzjqfTGAMxZGUTdM0t4B4');
        testBody.put('id_token','eyJ0eXAiOiJKV1QiLCJhbGciOiJub25lIn0.eyJhdWQiOiIyZDRkMTFhMi1mODE0LTQ2YTctOD');

        String testBodyString = JSON.serialize(testBody);
        String expectedTokenString = '';
        Test.startTest();
            ISOC_TestMockGenerator getTokenMock = new ISOC_TestMockGenerator(200, testBodyString);
            Test.setMock(HttpCalloutMock.class, getTokenMock);
            expectedTokenString = ISOC_SelfRegistrationCallout.getAzureB2CToken();
        Test.stopTest();
        
        SYstem.assertEquals(expectedTokenString, ACCESS_TOKEN, 'The access token sent in should be returned');
    }
    
    @isTest
    static void getAzureB2CTokenTest_Fail(){
        
        Map<String,String> testBody = new Map<String,String>();
        testBody.put('access_token',ACCESS_TOKEN);
        testBody.put('token_type','Bearer');
        testBody.put('expires_in','3599');
        testBody.put('scope','https%3A%2F%2Fgraph.microsoft.com%2Fmail.read');
        testBody.put('refresh_token','AwABAAAAvPM1KaPlrEqdFSBzjqfTGAMxZGUTdM0t4B4');
        testBody.put('id_token','eyJ0eXAiOiJKV1QiLCJhbGciOiJub25lIn0.eyJhdWQiOiIyZDRkMTFhMi1mODE0LTQ2YTctOD');

        String testBodyString = JSON.serialize(testBody);

        Test.startTest();
            ISOC_TestMockGenerator getTokenMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, getTokenMock);
            try {
                ISOC_SelfRegistrationCallout.getAzureB2CToken();
                System.assert(false,'An exception should be thrown');
            }
            catch(Exception ex) {
                System.assert(ex instanceof ISOC_SelfRegistrationCallout.ISOC_SelfRegistrationCalloutException, 'Exception should be of correct type');
            }
        Test.stopTest();
        
    }
    
    @isTest
    static void getAzureB2CUserTest_Pass(){
        
        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);
        testBody.put('displayName',DISPLAY_NAME);

        String testBodyString = JSON.serialize(testBody);
        
        String expectedDisplayName = '';
        
        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(200, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            expectedDisplayName = ISOC_SelfRegistrationCallout.getAzureB2CUser(FEDERATION_ID, ACCESS_TOKEN);
        Test.stopTest();

        System.assertEquals(expectedDisplayName, DISPLAY_NAME, 'The display name sent in should be returned');
        
    }
    
    @isTest
    static void getAzureB2CUserTest_Fail(){
        
        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);
        testBody.put('displayName',DISPLAY_NAME);

        String testBodyString = JSON.serialize(testBody);

        Test.startTest();
            ISOC_TestMockGenerator getUserMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, getUserMock);
            try {
                ISOC_SelfRegistrationCallout.getAzureB2CUser(FEDERATION_ID, ACCESS_TOKEN);
                System.assert(false,'An exception should be thrown');
            }
            catch(Exception ex) {
                System.assert(ex instanceof ISOC_SelfRegistrationCallout.ISOC_SelfRegistrationCalloutException, 'Exception should be of correct type');
            }
            
        Test.stopTest();
        
    }
    
    @isTest
    static void createAzureB2CUserTest_Pass(){
        
        dataSetup();

        User commUser = [SELECT Id, Email, FirstName, LastName, ContactId, Contact.ISOC_Global_Member__c FROM User WHERE FirstName = :COMM_USER_FN LIMIT 1];

        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);
        testBody.put('displayName',DISPLAY_NAME);

        String testBodyString = JSON.serialize(testBody);
        String expectedFederationId = '';

        Test.startTest();
            ISOC_TestMockGenerator createUserMock = new ISOC_TestMockGenerator(201, testBodyString);
            Test.setMock(HttpCalloutMock.class, createUserMock);
            expectedFederationId = ISOC_SelfRegistrationCallout.createAzureB2CUser(ACCESS_TOKEN, commUser);
        Test.stopTest();
        
        System.assertEquals(expectedFederationId, FEDERATION_ID, 'The federation id sent in should be returned');

    }
    
    @isTest
    static void createAzureB2CUserTest_Fail(){
        
        dataSetup();

        User commUser = [SELECT Id, Email, FirstName, LastName, ContactId, Contact.ISOC_Global_Member__c FROM User WHERE FirstName = :COMM_USER_FN LIMIT 1];

        Map<String,String> testBody = new Map<String,String>();
        testBody.put('id',FEDERATION_ID);
        testBody.put('displayName',DISPLAY_NAME);

        String testBodyString = JSON.serialize(testBody);

        Test.startTest();
            ISOC_TestMockGenerator createUserMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, createUserMock);
            
            try {
                ISOC_SelfRegistrationCallout.createAzureB2CUser(ACCESS_TOKEN, commUser);
                System.assert(false,'An exception should be thrown');
            }
            catch(Exception ex) {
                System.assert(ex instanceof ISOC_SelfRegistrationCallout.ISOC_SelfRegistrationCalloutException, 'Exception should be of correct type');
            }
        Test.stopTest();
        
    }
/*    
    @isTest
    static void updateAzureB2CMFATest_Pass(){
        
        Map<String,String> testBody = new Map<String,String>();

        String testBodyString = JSON.serialize(testBody);

        Test.startTest();
            ISOC_TestMockGenerator updateUserMock = new ISOC_TestMockGenerator(201, testBodyString);
            Test.setMock(HttpCalloutMock.class, updateUserMock);
            ISOC_SelfRegistrationCallout.updateAzureB2CMFA(USER_EMAIL, FEDERATION_ID, ACCESS_TOKEN);
        Test.stopTest();
        
    }
    
    @isTest
    static void updateAzureB2CMFATest_Fail(){
        
        Map<String,String> testBody = new Map<String,String>();

        String testBodyString = JSON.serialize(testBody);

        Test.startTest();
            ISOC_TestMockGenerator updateUserMock = new ISOC_TestMockGenerator(400, testBodyString);
            Test.setMock(HttpCalloutMock.class, updateUserMock);
            
            try {
                ISOC_SelfRegistrationCallout.updateAzureB2CMFA(USER_EMAIL, FEDERATION_ID, ACCESS_TOKEN);
                System.assert(false,'An exception should be thrown');
            }
            catch(Exception ex) {
                System.assert(ex instanceof ISOC_SelfRegistrationCallout.ISOC_SelfRegistrationCalloutException, 'Exception should be of correct type');
            }
        Test.stopTest();
        
    }
*/
}