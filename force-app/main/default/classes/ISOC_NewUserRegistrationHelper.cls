/* Created 05/19/2023 - Alex Carstairs, Slalom
 * Last Modified 07/18/2023 - Tolulope McCary, ISOC
 * Class created to abstract the logic needed to create Azure B2C user from the FusionSpan template. 
*/
public with sharing class ISOC_NewUserRegistrationHelper {

    static final String RESET_PWD_LINK_PREFIX = System.Label.ISOC_AzurePassReset_PrefixURL; 
    static final ISOC_Azure_ClientCredentials__mdt AZURE_CREDS = ISOC_SelfRegistrationCallout.AZURE_CREDS;
    static String ACCESS_TOKEN = '';

    @TestVisible static String testUrl = '';

    static String setPasswordUrl {
        get {
            if(setPasswordUrl == null) {

                String networkId = Network.getNetworkId();
                String loginUrl = System.Label.ISOC_AzurePassReset_LoginURL; // Network.getLoginUrl(networkId);
                if(loginUrl == null && Test.isRunningTest()) loginUrl = testUrl;
                String encodedLoginUrl = EncodingUtil.urlEncode(loginUrl,'UTF-8'); 

                Map<String,String> urlParamMap = new Map<String,String>();
                urlParamMap.put('p','B2C_1A_PASSWORDRESET');
                urlParamMap.put('client_id', AZURE_CREDS.Redirect_Client_Id__c);
                urlParamMap.put('nonce', 'defaultnonce');
                urlParamMap.put('redirect_uri', encodedLoginUrl);
                urlParamMap.put('scope', 'openid');
                urlParamMap.put('response_type','code');
                                
                List<String> urlParamList = new List<String>();
                for(String paramKey : urlParamMap.keySet()) {
                    urlParamList.add(paramKey + '=' + urlParamMap.get(paramKey));
                }
                String setPasswordUrlParamString = String.join(urlParamList,'&');
                setPasswordUrl = RESET_PWD_LINK_PREFIX + setPasswordUrlParamString;
            }

            return setPasswordUrl;
        }
        set;
    }
    
    // Added by TM to return password reset URL
    // TM update 07/18/23 to add login hint to password reset url
    public static String getPasswordUrl(String emailAdd) {
        String passwordUrl = setPasswordUrl;
        String encodedEmail = EncodingUtil.urlEncode(emailAdd,'UTF-8');
        String loginHint = '&login_hint'+ '=' + encodedEmail;
        String resetPasswordUrl = passwordUrl + loginHint;
        
        return resetPasswordUrl;
    }
    
    public static String createAzureB2CUser(User communityUserRecord) {

        if(String.isEmpty(ACCESS_TOKEN)) {
            ACCESS_TOKEN = ISOC_SelfRegistrationCallout.getAzureB2CToken();
        }
        String commUserFederationId = ISOC_SelfRegistrationCallout.createAzureB2CUser(ACCESS_TOKEN, communityUserRecord);
       /* if(!String.isEmpty(commUserFederationId)) {
            // communityUserRecord.FederationIdentifier = commUserFederationId;
            String updateResult = ISOC_SelfRegistrationCallout.updateAzureB2CMFA(communityUserRecord.Email, ACCESS_TOKEN, commUserFederationId);
        } */
        // updateCommunityUserRecord(communityUserRecord);
        
        // TM update 07/18/23 to add login hint to password url
        String emailAdd = communityUserRecord.Email;
        String setPasswordUrl = getPasswordUrl(emailAdd);  
        
        return setPasswordUrl;
    }

/*    static void updateCommunityUserRecord(User commUser) {
        try {
            update commUser;
        }
        catch(DmlException dex) {
            for(Integer i=0; i < dex.getNumDml(); i++) {
                System.debug('ISOC_NewUserRegistrationHelper Update Error: ' + dex.getDmlMessage(i));
                throw new ISOC_NewUserRegistrationHelperException(dex.getDmlMessage(i));
            }
        }
    } */

    public class ISOC_NewUserRegistrationHelperException extends Exception {}
}