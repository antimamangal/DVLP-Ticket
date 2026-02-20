public class ISOC_DVComplianceScreening {
	
	@AuraEnabled
    public static String clearComplianceStatus_Contact(Id recordId) {
		String result;
       	List<Contact> conList  = [Select Id, ISOC_Compliance_Screening_Status__c FROM Contact WHERE Id = :recordId LIMIT 1]; 
        
       	if (conList.isEmpty()) { 
            result = 'Failed'; 
        }
        else {
            Contact con = conList[0];
            con.ISOC_Compliance_Screening_Status__c = null;
            update con;
            result = 'Success';
        } 
        return result;
    }

    
    @AuraEnabled
    public static String clearComplianceStatus_Account(Id recordId) {
		String result;
       	List<Account> accList  = [Select Id, ISOC_Compliance_Screening_Status__c FROM Account WHERE Id = :recordId LIMIT 1]; 
        
       	if (accList.isEmpty()) { 
            result = 'Failed'; 
        }
        else {
            Account acc = accList[0];
            acc.ISOC_Compliance_Screening_Status__c = null;
            update acc;
            result = 'Success';
        } 
        return result;
    }
    
    @AuraEnabled
    public static String screenContact(Id recordId) {
        String result = sendCall('individual', recordId);
        return result;
    }

    @AuraEnabled
    public static String screenAccount(Id recordId) {
        String result = sendCall('business', recordId);
        return result;
    }

    
    @TestVisible
    Static String sendCall (String objectType, String recordId){
        String pass = 'Failed';
        HttpRequest req = new HttpRequest();
        
        req.setEndpoint(System.Label.ISOC_DataVault_Compliance_AdHocEndpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Accept', '*/*');
        req.setHeader('apikey', System.Label.ISOC_DataVault_Compliance_APIKey);
        /* API expects system (salesforce), type (individual OR business) and keyvalue (Record's Id)*/
        req.setBody('{"system":"salesforce", "type":"' + objectType + '", "keyvalue":"' + recordId + '"}');
            
        System.debug(req.getEndpoint());
        System.debug(req.getHeader('apikey'));
        System.debug(req.getBody());
            
        Http http = new Http();
        HTTPResponse res = http.send(req);
            
        //System.debug('Call Status Code: ' +res.getStatusCode());
        if (res.getStatusCode() == 200) {
        	//System.debug('Compliance Ad-Hoc call succeeded');
        	pass = 'Success';
        	}
        return pass;              
    }
    
    public class ISOC_DVComplianceScreenException extends Exception {}
}