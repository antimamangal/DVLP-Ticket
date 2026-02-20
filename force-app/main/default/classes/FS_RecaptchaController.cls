/**
 * /*************************************************************************
 *
 * fusionSpan CONFIDENTIAL
 * __________________
 *
 *  All Rights Reserved.
 *
 * NOTICE:  All information contained herein is, and remains
 * the property of fusionSpan LLC,
 * The intellectual and technical concepts contained
 * herein are proprietary to fusionSpan
 * and may be covered by U.S. and Foreign Patents,
 * patents in process, and are protected by trade secret or copyright law.
 * Dissemination of this information or reproduction of this material
 * is strictly forbidden unless prior written permission is obtained
 * from fusionSpan.
 */
/**
 * @description FS_RecaptchaController
 * Controller class for FS_Recaptcha component which renders the recaptcha component on the front end.
 * Contains helper utility methods to verify a recaptcha signature.
 *
 */
public with sharing class FS_RecaptchaController {

    private static List<FS_Google_reCAPTCHA_Configuration__mdt> testRecaptchaSecretConfiguration;

    @TestVisible
    private static void setTestSettings(List<FS_Google_reCAPTCHA_Configuration__mdt> testRecaptchaSecretConfigurationIn) {
        testRecaptchaSecretConfiguration = testRecaptchaSecretConfigurationIn;
    }

    private static FS_Google_reCAPTCHA_Configuration__mdt recaptchaSecretConfiguration {
        get { 
            if(Test.isRunningTest() && testRecaptchaSecretConfiguration != null) {
                recaptchaSecretConfiguration = testRecaptchaSecretConfiguration[0];
            } else {
                recaptchaSecretConfiguration = [
                    SELECT
                            Id, FS_v3_Site_Key__c, FS_v3_Secret_Key__c, FS_v2_Checkbox_Site_Key__c,
                            FS_v2_Checkbox_Secret_Key__c, FS_Authorization_Key__c, FS_Token_Expired_Time_In_Minutes__c
                    FROM
                            FS_Google_reCAPTCHA_Configuration__mdt
                    LIMIT 1
                ];
            }
            return recaptchaSecretConfiguration;}
        set { recaptchaSecretConfiguration = value;}
    }

    @AuraEnabled
    public static GoogleRecaptchaWrapper processRecaptchaResponse(String recaptchaResponse, String threshold, Boolean useV3) {
        GoogleRecaptchaWrapper result = new GoogleRecaptchaWrapper();
        System.debug(LoggingLevel.INFO, 'FS_Recaptcha Using Google reCAPTCHA services.');
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint('https://www.google.com/recaptcha/api/siteverify');
        request.setMethod('POST');
        request.setBody('secret=' + (useV3 ? recaptchaSecretConfiguration.FS_v3_Secret_Key__c : recaptchaSecretConfiguration.FS_v2_Checkbox_Secret_Key__c) + '&response=' + recaptchaResponse);
        HttpResponse response = http.send(request);

        if (response.getStatusCode() == 200) {
            System.debug(LoggingLevel.INFO, 'reCAPTCHA Result from Google: ' + response.getBody());
            Map<String, Object> responseDetail = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            if (responseDetail.containsKey('success') && responseDetail.get('success') == true) {
                if (useV3 && responseDetail.containsKey('score') && (Decimal) responseDetail.get('score') < Decimal.valueOf(threshold)) {
                    result.showV2 = true;
                } else{
                    result.isPass = true;
                    result.validationToken = createToken();
                }
            } else {
                result.hasError = true;
                result.errorDetail = 'Invalid Verification';
            }
        }
        return result;
    }

    private static String createToken() {
        Id currentUserId = UserInfo.getUserId();
        String currentUserIdAndTime = currentUserId + '&' + String.valueOf(System.now());
        Blob encryptedData = Crypto.encryptWithManagedIV('AES256', Blob.valueOf(recaptchaSecretConfiguration.FS_Authorization_Key__c), Blob.valueOf(currentUserIdAndTime));
        String encryptedDataString = EncodingUtil.base64Encode(encryptedData);
        return encryptedDataString;
    }

    public static Boolean validateToken(String validationToken) {
        System.debug(LoggingLevel.INFO, 'FS_Recaptcha Using token for validation.');
        Blob decryptedData = Crypto.decryptWithManagedIV('AES256', Blob.valueOf(recaptchaSecretConfiguration.FS_Authorization_Key__c), EncodingUtil.base64Decode(validationToken));
        String currentUserIdAndTime = decryptedData.toString();
        List<String> currentUserIdAndTimeList = currentUserIdAndTime.split('&');
        if (currentUserIdAndTimeList.size() == 2) {
            Id userIdInToken = currentUserIdAndTimeList[0];
            Datetime timeInToken = Datetime.valueOfGMT(currentUserIdAndTimeList[1]);
            return userIdInToken == UserInfo.getUserId() && timeInToken.addMinutes(Integer.valueOf(recaptchaSecretConfiguration.FS_Token_Expired_Time_In_Minutes__c)) > Datetime.valueOfGMT(String.valueOf(System.now()));
        } else {
            return false;
        }
    }

    @TestVisible
    public class GoogleRecaptchaWrapper {
        @AuraEnabled
        public Boolean isPass;

        @AuraEnabled
        public Boolean hasError;

        @AuraEnabled
        public String errorDetail;

        @AuraEnabled
        public Boolean showV2;

        @AuraEnabled
        public String validationToken;

        public GoogleRecaptchaWrapper() {
            this.isPass = false;
            this.hasError = false;
            this.errorDetail = '';
            this.showV2 = false;
            this.validationToken = '';
        }
    }
}