@isTest
public class ISOC_DVComplianceScreeningTest {
    
	//clearComplianceStatus_*
	@isTest
    static void clearComplianceStatusTest() {
        Account acc = new Account(
        	Name = 'Juste Leblanc Person'
        	);
        insert acc;
        
        Contact con = new Contact(
            FirstName = 'Juste', 
            LastName = 'Leblanc', 
            Email = 'juste.leblanc@diner-de-con.com', 
            AccountId = acc.Id, 
            MailingCountryCode = 'FR'
        	);
        insert con;
        
        String test;
        
        //Contact pass test - id exists
        test = ISOC_DVComplianceScreening.clearComplianceStatus_Contact(con.Id);
        System.assertEquals('Success',test);
        
        //Contact fail test - incorrect id
        test = ISOC_DVComplianceScreening.clearComplianceStatus_Contact(acc.Id);
        System.assertEquals('Failed',test);
        
        //Account pass test - id exists
        test = ISOC_DVComplianceScreening.clearComplianceStatus_Account(acc.Id);
        System.assertEquals('Success',test);
        
        //Account fail test - incorrect id
        test = ISOC_DVComplianceScreening.clearComplianceStatus_Account(con.Id);
        System.assertEquals('Failed',test);
    }
       
    @isTest
    static void sendCallTest(){

        Account acc = new Account(
        	Name = 'François Pinion Person'
        	);
        insert acc;
        
        Contact con = new Contact(
            FirstName = 'François', 
            LastName = 'Pinion', 
            Email = 'fran.pinion@diner-de-con.com', 
            AccountId = acc.Id, 
            MailingCountryCode = 'FR'
        	);
        insert con;
        
        String testBody = ('{"system":"salesforce", "type":"individual", "keyvalue":"' + con.Id + '"}');
        String testScreenResult;
        
        Test.startTest();
            ISOC_TestMockGenerator callDV = new ISOC_TestMockGenerator(200, testBody);
            Test.setMock(HttpCalloutMock.class, callDV);
        	testScreenResult = ISOC_DVComplianceScreening.sendCall('individual', con.Id);
        Test.stopTest();
        System.assertEquals('Success',testScreenResult);
    }
    
        
	//screenContact
    @isTest
    static void screenContactTest(){
        Account acc = new Account(
        	Name = 'François Pinion Person'
        	);
        insert acc;
        
        Contact con = new Contact(
            FirstName = 'François', 
            LastName = 'Pinion', 
            Email = 'fran.pinion@diner-de-con.com', 
            AccountId = acc.Id, 
            MailingCountryCode = 'FR'
        	);
        insert con;

        String testBody = ('{"system":"salesforce", "type":"individual", "keyvalue":"' + con.Id + '"}');
		String testScreenResult;
        
        //Contact Screen
		Test.startTest();
            ISOC_TestMockGenerator callDVcontact = new ISOC_TestMockGenerator(200, testBody);
            Test.setMock(HttpCalloutMock.class, callDVcontact);
        	testScreenResult = ISOC_DVComplianceScreening.screenContact(con.Id);
        Test.stopTest();
		System.assertEquals('Success',testScreenResult);

	}
    
    //screenAccount
    @isTest
    static void screenAccountTest(){
        Account acc = new Account(
        	Name = 'Restaurant Diner-de-Con'
        	);
        insert acc;

        String testBody = ('{"system":"salesforce", "type":"business", "keyvalue":"' + acc.Id + '"}');
		String testScreenResult;
        
        //Account Screen
		Test.startTest();
			ISOC_TestMockGenerator callDVaccount = new ISOC_TestMockGenerator(200, testBody);
			Test.setMock(HttpCalloutMock.class, callDVaccount);
			testScreenResult = ISOC_DVComplianceScreening.screenAccount(acc.Id);
        Test.stopTest();
		System.assertEquals('Success',testScreenResult);
	}
}