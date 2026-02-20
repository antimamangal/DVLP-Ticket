public class ISOC_DVUpdateUserCallout {
	// commeted out by tm 11/20/23: @future (callout=true)
	public Static void makeCallOut (String FirstName, String LastName, String Email, Boolean GlobalMember, String FederationIdentifier, Integer anticipatedSuccessCode) {
        try{
				HttpRequest req = new HttpRequest();
        		String endpoint = System.Label.ISOC_DataVault_UpdateUserEndpoint;
                req.setEndpoint(endpoint);
                req.setMethod('POST');
                req.setHeader('Content-Type', 'application/json');
                req.setHeader( 'Accept', '*/*' ); 
                String DV_APIkey = System.Label.ISOC_DataVault_APIKey;
                req.setHeader('apikey', +DV_APIkey);
                
				req.setBody('{"FirstName":"'+FirstName+'",'+
                            '"LastName":"'+LastName+'",'+
                            '"Email":"'+Email+'",'+
                            '"ISOC_Global_Member__c":"'+GlobalMember+'",'+
                            '"FederationIdentifier":"'+FederationIdentifier+'"}');
                 
                Http http = new Http();
                HTTPResponse res = http.send(req);
                
                if(res.getStatusCode() != anticipatedSuccessCode) {
                    System.debug('***Data Vault update user api call did not work');
                    //pass = 'ERROR';
                } else { 
                    System.debug('***Data Vault update user api call worked for ' + Email);
                    //pass = 'SUCCESS';
                }
            }
            catch (Exception ex) {
                System.debug(LoggingLevel.ERROR, ex);
                throw new ISOC_DVUpdateUserCalloutException('Callout Error: ' + ex.getMessage());
        }
    }
    
    public class ISOC_DVUpdateUserCalloutException extends Exception {}
}