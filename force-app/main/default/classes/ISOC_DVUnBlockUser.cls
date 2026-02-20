public class ISOC_DVUnBlockUser {
    
    @AuraEnabled
    public static Map<String, Object> getUser(Id recordId) {
       Map<String, Object> result = new Map<String, Object>();
       Contact c  = [Select Id, Email FROM Contact WHERE Id = :recordId LIMIT 1]; 
        
	   List<User> u = [Select Id, Name, Alias, FederationIdentifier FROM User WHERE Username = :c.Email LIMIT 1];
       
       if ((u.isEmpty()) || (u == null) || (u.size() == 0)) { 
            result.put('Success', false); 
        }
        else {
            result.put('Success', true);
        } 
        return result;
    }    
        
    @AuraEnabled
    public static Map<String, Object> getData(Id recordId) {

       UserLogin ul; 
       String fedId;  
       Boolean isFro;
       Map<String, Object> result = new Map<String, Object>();
       Contact c  = [Select Id, Email FROM Contact WHERE Id = :recordId LIMIT 1]; 
        
       List<User> userList = [Select Id, Name, FederationIdentifier FROM User WHERE Username = :c.Email LIMIT 1]; 
        
        if (userList.isEmpty()) { 
            result.put('Success', false);
            }
        else {
            User u = userList[0];
            fedId = u.FederationIdentifier; 
            if (String.isBlank(fedId) || fedId == null || fedId == '')
            {
               result.put('Success', false); 
            }
            else {
                ul = [SELECT Id, UserId, IsFrozen from UserLogin WHERE UserId = :u.Id LIMIT 1];
                System.debug(u);
                System.debug(ul);

                isFro = ul.IsFrozen;

                result.put('fedId', fedId);
                result.put('isFro', isFro);
                result.put('Success', true);
            }
        }
        return result;
    }
    
    @TestVisible
    Static void updateLogin (Boolean isFro, UserLogin ul) {
            if (isFro == true){
                ul.IsFrozen = false;
                update ul;
            }           
    }
    
    @TestVisible
    Static String makeCallOut (Boolean isFro, String fedId, String endpoint, Integer anticipatedSuccessCode) {
      try{
      		String pass;
            if (isFro == true){
                HttpRequest req = new HttpRequest();
                req.setEndpoint(endpoint);
                req.setMethod('POST');
                req.setHeader('Content-Type', 'application/json');
                req.setHeader( 'Accept', '*/*' );
                String DV_APIkey = System.Label.ISOC_DataVault_APIKey;
                req.setHeader('apikey', +DV_APIkey);
                req.setBody('{"FederationIdentifier":"'+fedId+'"}');
                 
                Http http = new Http();
                HTTPResponse res = http.send(req);
                
                if(res.getStatusCode() != anticipatedSuccessCode) {
                    System.debug('it did not work');
                    pass = 'ERROR';
                } else { 
                    System.debug('it worked');
                    pass = 'SUCCESS';
                }
            }
            else { 
                pass = 'FAIL';  
            }
        
            return pass;
            }
            catch (Exception ex) {
                throw new ISOC_DVUnBlockUserException('Callout Error: ' + ex.getMessage());
        } 
    } 
 
    
    @AuraEnabled
    public static String getUnBlockedUser (Boolean isFro, String fedId)
    {
		String result;
        String endpoint = System.Label.ISOC_DataVault_UnblockUserEndpoint;
        User usr = [Select Id, Name, FederationIdentifier FROM User WHERE FederationIdentifier = :fedId LIMIT 1];
        UserLogin usl = [SELECT Id, UserId, IsFrozen from UserLogin WHERE UserId = :usr.Id LIMIT 1];
        
        String retval = makeCallOut(isFro, fedId, endpoint, 200);
        
        if (retval == 'SUCCESS') {
            updateLogin(isFro, usl);
            result = 'Success';
        }
        else if (retval == 'FAIL')  {
            result = 'Failed';
        }
        else if (retval == 'ERROR')  {
            result = 'Error';
        }
            
        return result;
    }
    
    
    public class ISOC_DVUnBlockUserException extends Exception {}
}