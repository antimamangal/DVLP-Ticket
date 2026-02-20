public class ISOC_DVRevokeUserSession {
    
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

       String fedId;  
       Boolean isAuthSess;
       Map<String, Object> result = new Map<String, Object>();
       Contact c  = [Select Id, Email FROM Contact WHERE Id = :recordId LIMIT 1]; 
        
       List<User> userList = [Select Id, Name, FederationIdentifier FROM User WHERE Username = :c.Email LIMIT 1];
        
        if (userList.isEmpty()) { 
			result.put('Success', false);
        }
        else {
            User u = userList[0];
            fedId = u.FederationIdentifier; 
            if (fedId == null || fedId == '')
            {
               result.put('Success', false);
            }
            else {
                list<AuthSession> authSeshList = new list<AuthSession>();
        		authSeshList = [SELECT Id, CreatedDate, IsCurrent, LoginType, LogoutUrl,UserType, UsersId FROM AuthSession WHERE UsersId = :u.Id];

               	if(authSeshList.size() > 0){
                    result.put('fedId', fedId);
                    result.put('isAuthSess', true);
                    result.put('Success', true);
            	}
                else {
                    result.put('fedId', fedId);
                    result.put('isAuthSess', false);
                    result.put('Success', false);
                }
            }
        }
        return result;
    }

    @TestVisible
    Static void deleteSessions (list<AuthSession> authSeshList) {
            if(authSeshList.size() > 0){
                delete authSeshList;
            }
    }
    
    @TestVisible
    Static String makeCallOut (Boolean isAuthSess, String fedId, String endpoint, Integer anticipatedSuccessCode) {
      	try {
      		String pass;
            if (isAuthSess == true){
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
                
                if(res.getStatusCode()!= anticipatedSuccessCode) {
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
		} catch (Exception ex) {
                throw new ISOC_DVRevokeUserSessionException('Callout Error: ' + ex.getMessage());
        } 
    } 
    
    
    @AuraEnabled
    public static String getrevokedUser (Boolean isAuthSess, String fedId)
    {
		String result;
        String endpoint = System.Label.ISOC_DataVault_RevokeUserEndpoint;
        User usr = [Select Id, Name, FederationIdentifier FROM User WHERE FederationIdentifier = :fedId LIMIT 1];
        list<AuthSession> authSeshList = new list<AuthSession>();
        authSeshList = [SELECT Id, CreatedDate, IsCurrent, LoginType, LogoutUrl, UserType, UsersId FROM AuthSession WHERE UsersId = :usr.Id];
        
        String retval = makeCallOut(isAuthSess, fedId, endpoint, 200);
        
        if (retval == 'SUCCESS') {
            deleteSessions(authSeshList);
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
    
    
   public class ISOC_DVRevokeUserSessionException extends Exception {}
}