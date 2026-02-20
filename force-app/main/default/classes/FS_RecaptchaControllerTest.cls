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
@SuppressWarnings('PMD.ApexDoc')
@IsTest
private class FS_RecaptchaControllerTest {

    private static void setupTestRecaptchaSettings() {
        List<FS_Google_reCAPTCHA_Configuration__mdt> settings = new List<FS_Google_reCAPTCHA_Configuration__mdt>{
                new FS_Google_reCAPTCHA_Configuration__mdt(
                    Label = 'Default',
                    FS_v3_Site_Key__c = '6LdBGSwaAAAAAB2E4dUgr8lNAFM0Pij9aiZ2G1X2', 
                    FS_v3_Secret_Key__c = '6LdBGSwaAAAAAIwzpUbILHq7YRovlPqgFuNACB9s', 
                    FS_v2_Checkbox_Site_Key__c = '6LfAFiwaAAAAANehY9SoKbLYNgDWXLqRyH7D_2Cm',
                    FS_v2_Checkbox_Secret_Key__c = '6LfAFiwaAAAAAITraWza80cc', 
                    FS_Authorization_Key__c = '7xKYu$$YEqNEfWVcLBagq86omv2FLRFU', 
                    FS_Token_Expired_Time_In_Minutes__c = 20
                )
        };

        FS_RecaptchaController.setTestSettings(settings);
    }
    @IsTest
    private static void testProcessRecaptchaResponseForV3() {
        setupTestRecaptchaSettings();
        FS_RecaptchaControllerMockTest mockResponseV3 = new FS_RecaptchaControllerMockTest(true);
        Test.setMock(HttpCalloutMock.class, mockResponseV3);
        System.assert(FS_RecaptchaController.processRecaptchaResponse('test', '0.5', true).isPass);
        System.assert(FS_RecaptchaController.processRecaptchaResponse('test', '0.95', true).showV2);
    }

    @IsTest
    private static void testProcessRecaptchaResponseForV2() {
        setupTestRecaptchaSettings();
        FS_RecaptchaControllerMockTest mockResponseV2 = new FS_RecaptchaControllerMockTest(false);
        Test.setMock(HttpCalloutMock.class, mockResponseV2);
        String validationToken = FS_RecaptchaController.processRecaptchaResponse('test', '0.95', true).validationToken;
        System.assertNotEquals(null, validationToken);
        System.assert(FS_RecaptchaController.validateToken(validationToken));
    }
}