/* Created 05/18/2023 - Alex Carstairs, Slalom & Tolu McCary, ISOC
 * Class created to hold callout methods to Azure B2C
 * 
 * 09/20/2023 - TM Added notes re: the Azure Extension IDs which should be modified based on the SF environments.
 * Replace the extension ID string with the value indicated for the appropriate environment.
 * Variables (lines 140, 141, 154, 155): extension_4c32c8b473544144bc1b5192c4f92e8e_IsMember and extension_4c32c8b473544144bc1b5192c4f92e8e_SF_entityid
 * TEST: 4c32c8b473544144bc1b5192c4f92e8e
 * DVLP: 8cac47ae725e43c09b78ccb8f0159a0f
 * Preprod: d3ee53aff3ba41a29deabfed6c880939
 * Prod: fe70145082ca4c11a322a3217cb5b52c
*/
public with sharing class ISOC_SelfRegistrationCallout {
    
    //public static final ISOC_Azure_ClientCredentials__mdt AZURE_CREDS = ISOC_Azure_ClientCredentials__mdt.getInstance('ISOCAzureClientCredentials');
    public static final ISOC_Azure_ClientCredentials__mdt AZURE_CREDS = [SELECT MasterLabel, IsActive__c, Client_ID__c, Client_Secret__c, Issuer__c, Redirect_Client_Id__c, Redirect_Scope__c, Scopes__c, Tenant_ID__c FROM ISOC_Azure_ClientCredentials__mdt WHERE IsActive__c = true];

    
    public static String getAzureB2CToken() {
      
        String tenantId = AZURE_CREDS.Tenant_ID__c;
        String tokenEndpoint = 'https://login.microsoftonline.com/' + tenantId + '/oauth2/v2.0/token';
        String body =
        'client_id=' + AZURE_CREDS.Client_ID__c +
        '&client_secret=' + AZURE_CREDS.Client_Secret__c +
        '&scope=' + AZURE_CREDS.Scopes__c +
        '&grant_type=client_credentials';
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(tokenEndpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setBody(body);
        
        return makeCallout(req, 'access_token', 200);
    }
    
    public static String getAzureB2CUser(String federationId, String accessToken) {
        
        HttpRequest req = new HttpRequest();
        req.setHeader( 'Accept', 'application/json' );
        req.setHeader( 'Authorization', 'Bearer ' + accessToken );
        req.setEndpoint('https://graph.microsoft.com/v1.0/users/' + federationId); 
        req.setMethod( 'GET'); 

        return makeCallout(req, 'displayName', 200); 
    }

    public static String createAzureB2CUser(String accessToken, User commUser) { 

        HttpRequest req = new HttpRequest();
        req.setHeader( 'Accept', '*/*' );
        req.setHeader( 'Authorization', 'Bearer ' + accessToken );
        req.setEndpoint('https://graph.microsoft.com/v1.0/users/');
        req.setMethod( 'POST'); 
        req.setHeader('Content-Type', 'application/json;');
        
        String tempUserPassword = generateRandomPassword();
        CreateAzureUserWrapper cauWrapper = new CreateAzureUserWrapper(commUser, tempUserPassword);
        System.debug('wrapper is: ' + cauWrapper);
        
        String cauWrapperJSON = JSON.serialize(cauWrapper);
    req.setBody(cauWrapperJSON);
        System.debug('cauWrapperJSON is: ' + cauWrapperJSON);

        String federationId = makeCallout(req, 'id', 201); 
        return federationId;
    }
/*
    public static String updateAzureB2CMFA(String emailAddress, String accessToken, String federationId) {

        HttpRequest req = new HttpRequest();
        req.setHeader( 'Accept', '* /*' ); // **********fix me if needed
        req.setHeader( 'Authorization', 'Bearer ' + accessToken );
        req.setEndpoint('https://graph.microsoft.com/v1.0/users/' + federationId + '/authentication/emailMethods');
        req.setMethod( 'POST'); 
        req.setHeader('Content-Type', 'application/json;');
        req.setTimeout(30000);
            
        Map<String,String> bodyMap = new Map<String,String>();
        bodyMap.put('emailAddress',emailAddress);
        String bodyMapJSON = JSON.serialize(bodyMap);
        req.setBody(bodyMapJSON);

        makeCallout(req, '', 201); 
        return 'Success';
    } */

    static String makeCallout(HttpRequest calloutRequest, String returnAttribute, Integer anticipatedSuccessCode) {
    try {
            Http http = new Http();
            HTTPResponse azureResponse = http.send(calloutRequest);
            Map<String,Object> results = (Map<String,Object>)JSON.deserializeUntyped(azureResponse.getBody());
            System.debug('code: '+azureResponse.getStatusCode());
            if(anticipatedSuccessCode == azureResponse.getStatusCode()) {
                if(String.isEmpty(returnAttribute)) { return ''; }

                return (String)results.get(returnAttribute);
            }
            // TM Addition 06/03/23, elseif section added to fix callout timing error
           /* else if (azureResponse.getStatusCode() == 404) {
                do {
                        Http http2 = new Http();
                        HTTPResponse azureResponse2 = http.send(calloutRequest);
                        Map<String,Object> results2 = (Map<String,Object>)JSON.deserializeUntyped(azureResponse2.getBody());
                        System.debug('code: '+azureResponse.getStatusCode());
                        if(anticipatedSuccessCode == azureResponse2.getStatusCode()) {
                            if(String.isEmpty(returnAttribute)) { return ''; }
                        }
                } while (azureResponse.getStatusCode() == 404);
                return (String)results.get(returnAttribute);
            } */
            else {
                // TODO: pass in method name for error messsage
                throw new ISOC_SelfRegistrationCalloutException(azureResponse.getBody());
            }
        }
        catch (Exception ex) {
            throw new ISOC_SelfRegistrationCalloutException('Callout Error: ' + ex.getMessage());
        }
    }

    static string generateRandomPassword() {
        Integer passwordLength = 12; 
        Blob blobKey = Crypto.generateAesKey(128);
        String stringKey = EncodingUtil.convertToHex(blobKey);
        String finalPasswordString = stringKey.substring(0,passwordLength);
        finalPasswordString = '!@$%^%E#-' + finalPasswordString;
        return finalPasswordString;
    }
    
    public class CreateAzureUserWrapper {

        public Boolean accountEnabled {get; set;}
        public List<String> otherMails {get; set;}
        public String givenName {get; set;} 
        public String surname {get; set;} 
        public String displayName {get; set;} 
        public Map<String,String> passwordProfile {get; set;} 
        public List<IdentityWrapper> identities {get; set;}
        public Boolean extension_8cac47ae725e43c09b78ccb8f0159a0f_IsMember {get; set;} 
        public String extension_8cac47ae725e43c09b78ccb8f0159a0f_SF_entityid {get; set;} 

        public CreateAzureUserWrapper(User usr, String usrPassword) {
            this.accountEnabled = true;
            this.otherMails = new List<String>{usr.Email};
            this.givenName = usr.FirstName;
            this.surname = usr.LastName;
            this.displayName = usr.FirstName + ' ' + usr.LastName;
            this.passwordProfile = new Map<String,String>();
            this.passwordProfile.put('forceChangePasswordNextSignIn', 'true');
            this.passwordProfile.put('password', usrPassword);
            IdentityWrapper idWrapper = new IdentityWrapper(usr.Email);
            this.identities = new List<IdentityWrapper>{idWrapper};
            this.extension_8cac47ae725e43c09b78ccb8f0159a0f_IsMember = usr.Contact.ISOC_Global_Member__c; 
            this.extension_8cac47ae725e43c09b78ccb8f0159a0f_SF_entityid = usr.Id; 
        }
    }

    public class IdentityWrapper {
        public String issuer {get; set;} 
        public String signInType {get; set;} 
        public String issuerAssignedId {get; set;} 

        public IdentityWrapper(String userEmail) {
            this.issuer = AZURE_CREDS.Issuer__c; 
            this.signInType = 'emailAddress';
            this.issuerAssignedId = userEmail;
        }
    }

    public class ISOC_SelfRegistrationCalloutException extends Exception {}
}