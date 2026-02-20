@istest
public class ISOC_DVUpdateUserCalloutTest {
	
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
      //  	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
     //   system.assertEquals(1, callouts, 'A callout should be made');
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
       // 	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
      //  system.assertEquals(1, callouts, 'A callout should be made');
    } 
    
    
  /*  @isTest
    static void makeCallOutTest_Fail(){

        String FirstName = 'Lucy';
        String LastName = 'Lawless';
        String Email = 'lucy.lawless@hello.com';
        Boolean GlobalMember = true;
        String FederationIdentifier = '30bbe1ae-d942-4a44-b08a-3256b38dc1b4-xyz';
        
        Test.startTest();
        	Test.setMock(HttpCalloutMock.class, new UnauthorizedEndpointResponse());
        	ISOC_DVUpdateUserCallout.makeCallOut(FirstName, LastName, Email, GlobalMember, FederationIdentifier, 400);
     //   	Integer callouts = Limits.getCallouts();
        Test.stopTest();
        
     //   system.assertEquals(0, callouts, 'No callouts should be made');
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