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
 * @description FS_OrganizationSearchControllerTest
 * Test class for FS_OrganizationSearchController
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
private without sharing class FS_OrganizationSearchControllerTest {

    private static final String SYS_ADMIN_PROFILE_ID = [SELECT Id FROM Profile WHERE Name='System Administrator'][0].Id;
    private static final String SYS_ADMIN_ID = [SELECT Id FROM User WHERE ProfileId = :SYS_ADMIN_PROFILE_ID AND IsActive= TRUE][0].Id;
    private static final String NEW_ACCOUNT_FIELDSET_API_NAME= 'FS_DEMO_New_User_Reg_New_Account';
    private static final String COMPANY_SEARCH_COLUMNS_FIELDSET_API_NAME= 'FS_DEMO_New_User_Reg_Company_Columns';
    private static final String COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME= 'FS_DEMO_New_User_Reg_Company_Fields';

    private static final String META_DATA_NAME = 'DEFAULT';

    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings() {
        return setupTestRegSettings(false, '', '', '','');
    }

    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings(Boolean enableRecaptcha, String accountsToDisplay, String bannedDomains, String bucketAccount,String accountFieldSet) {
        List<FS_New_User_Reg_Settings__mdt> settings = new List<FS_New_User_Reg_Settings__mdt>{
                new FS_New_User_Reg_Settings__mdt(
                        FS_Admin_Id__c = UserInfo.getUserId(),
                        FS_Enable_reCaptcha__c = enableRecaptcha,
                        FS_Accounts_To_Display__c = accountsToDisplay,
                        FS_Banned_Email_Domains__c = bannedDomains,
                        FS_Self_Registration_Bucket_Account__c = bucketAccount,
                        Label = META_DATA_NAME,
                        FS_Create_Account_Field_Set__c = accountFieldSet
                )
        };

        FS_NewUserRegistrationController.setTestSettings(settings);

        return settings;

    }

    private static Account createAccount(String str) {
        Account newOrg = new Account(Name=str+'orgName',
                BillingStreet=str+'orgStreet',
                BillingCity=str+'orgCity',
                BillingPostalCode='12345',
                OwnerId=SYS_ADMIN_ID,
                FS_Created_By_Customer__c=true);
        return newOrg;
    }

    @IsTest
    private static void testAddOrg() {
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '',NEW_ACCOUNT_FIELDSET_API_NAME);
        String orgName = 'addOrgTestOrgName';

        Test.startTest();
        Account newOrg = new Account(
            Name = orgName,
            BillingStreet = '12345 addOrgTestOrgStreet',
            BillingCity = 'addOrgTestCity',
            BillingPostalCode = '12345',
            OwnerId=SYS_ADMIN_ID
        );

        FS_OrganizationSearchController.addOrg(newOrg,'', META_DATA_NAME);
        Account newAccount = [SELECT Id, Name FROM Account WHERE Name = :orgName];
        System.assertEquals(orgName, newAccount.Name);

        Test.stopTest();

    }

    @IsTest
    private static void testAddOrgWithOutName() {
        Test.startTest();
        Account newOrg = new Account(OwnerId=SYS_ADMIN_ID);
        FS_OrganizationSearchController.addOrg(newOrg, '', META_DATA_NAME);
        List<Account> newAccounts = [SELECT Id, Name FROM Account];
        System.assertEquals(0, newAccounts.size());

        Test.stopTest();

    }

    @IsTest
    private static void testAddOrgWithOutOwnerId() {
        List<FS_New_User_Reg_Settings__mdt> settings = setupTestRegSettings(false, 'BillingPostalCode = \'12345\'', '', '',NEW_ACCOUNT_FIELDSET_API_NAME);
        settings.get(0).FS_Admin_Id__c = null;
        FS_NewUserRegistrationController.setTestSettings(settings);

        String orgName = 'addOrgTestOrgName';
        Test.startTest();
        try {
            Account newOrg = new Account(
                    Name = orgName,
                    BillingStreet = '12345 addOrgTestOrgStreet',
                    BillingCity = 'addOrgTestCity',
                    BillingPostalCode = '12345'
            );

            FS_OrganizationSearchController.addOrg(newOrg, '', META_DATA_NAME);
        }catch(Exception e){
            System.assertEquals(e.getMessage(), 'AdminId not set');
        }


        List<Account> newAccounts = [SELECT Id, Name FROM Account WHERE Name = :orgName];
        System.assertEquals(0, newAccounts.size());

        Test.stopTest();

    }

    @IsTest
    private static void testAddOrgCaptchaFail() {
        setupTestRegSettings(true, 'BillingPostalCode = \'12345\'', '', '','');
        Map<String, Object> results = FS_OrganizationSearchController.addOrg(null,'', META_DATA_NAME);
        System.assertEquals(1, results.size());
        System.assert((Boolean)results.get('CaptchaVerifyFailed'));
    }

    @IsTest
    private static void testSearchForOrgs() {
        String testString = 'searchForOrgs';
        Account newAccount =createAccount(testString);

        Test.startTest();
        insert newAccount;
        Account searchAccount = new Account(Name = testString);
        Map<String, Object> results = FS_OrganizationSearchController.searchForOrgs(
            searchAccount,
            COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
            COMPANY_SEARCH_COLUMNS_FIELDSET_API_NAME,
            null,
            META_DATA_NAME
        );
        System.assertEquals(1, results.size());

        setupTestRegSettings(false, 'BillingPostalCode = \'12345\'', '', '','');

        results = FS_OrganizationSearchController.searchForOrgs(
            searchAccount,
            COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
            COMPANY_SEARCH_COLUMNS_FIELDSET_API_NAME,
            null,
            META_DATA_NAME
        );
        System.assertEquals(1, results.size());
        searchAccount.BillingCity = testString+'orgCity';
        results = FS_OrganizationSearchController.searchForOrgs(searchAccount,
                                                    COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
                                                    COMPANY_SEARCH_COLUMNS_FIELDSET_API_NAME,
                                                    null, META_DATA_NAME);
        System.assertEquals(1, results.size());

        setupTestRegSettings(true, 'BillingPostalCode = \'12345\'', '', '','');
        results = FS_OrganizationSearchController.searchForOrgs(searchAccount,
                COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
                COMPANY_SEARCH_COLUMNS_FIELDSET_API_NAME,
                null, META_DATA_NAME);
        System.assertEquals(1, results.size());
        System.assert((Boolean)results.get('CaptchaVerifyFailed'));
        Test.stopTest();

    }

    @IsTest
    private static void getFieldSets_EmulateStateAndCountryPicklistsWithCodeFields() {

        Schema.FieldSetMember billingStateCode = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "BillingStateCode", "label" : "BillingStateCode"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember billingCountryCode = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "BillingCountryCode", "label" : "BillingCountryCode"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember shippingStateCode = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "ShippingStateCode", "label" : "ShippingStateCode"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember shippingCountryCode = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "ShippingCountryCode", "label" : "ShippingCountryCode"}',
                Schema.FieldSetMember.class);
        
        FS_OrganizationSearchController.setAdditionalFieldSetMemberValuesForFieldSet('Account',
                COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
                new List<Schema.FieldSetMember>
            {
                    billingStateCode,
                    billingCountryCode,
                    shippingStateCode,
                    shippingCountryCode
            }
        );

        FS_OrganizationSearchController.checkBillingCountryCode = true;
        FS_OrganizationSearchController.checkBillingStateCode = true;
        FS_OrganizationSearchController.checkShippingCountryCode = true;
        FS_OrganizationSearchController.checkShippingStateCode = true;

        List<Map<String, Object>> result = FS_OrganizationSearchController.getFieldSets('Account', COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME, false, true);
        System.assert(result.size() >= 4);

    }


    @IsTest
    private static void getFieldSets_EmulateStateAndCountryPicklistsNotUsingCodeFields() {

        Schema.FieldSetMember billingState = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "BillingState", "label" : "BillingState"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember billingCountry = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "BillingCountry", "label" : "BillingCountry"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember shippingState = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "ShippingState", "label" : "ShippingState"}',
                Schema.FieldSetMember.class);

        Schema.FieldSetMember shippingCountry = (Schema.FieldSetMember) JSON.deserialize(
                '{"fieldPath" : "ShippingCountry", "label" : "ShippingCountry"}',
                Schema.FieldSetMember.class);

        FS_OrganizationSearchController.setAdditionalFieldSetMemberValuesForFieldSet('Account',
                COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME,
                new List<Schema.FieldSetMember>
                {
                        billingState,
                        billingCountry,
                        shippingState,
                        shippingCountry
                }
        );

        FS_OrganizationSearchController.checkBillingCountryCode = true;
        FS_OrganizationSearchController.checkBillingStateCode = true;
        FS_OrganizationSearchController.checkShippingCountryCode = true;
        FS_OrganizationSearchController.checkShippingStateCode = true;

        List<Map<String, Object>> result = FS_OrganizationSearchController.getFieldSets('Account', COMPANY_SEARCH_FIELDS_FIELDSET_API_NAME, false, true);
        System.assert(result.size() >= 4);

    }

    @IsTest
    private static void testSetup() {
        Test.startTest();
        Map<String, Object> result = FS_OrganizationSearchController.setup();
        System.assertEquals(null, result.get('fieldSetNewAccount'));
        Test.stopTest();

    }

    @IsTest
    private static void testAssignSoqlCondition() {
        Account searchAccount = new Account(
            Name = 'TestName'
        );
        String result = FS_OrganizationSearchController.assignSoqlCondition(searchAccount,'Name');
        System.assert(result.contains('Name'));
        System.assert(result.contains('AND'));
    }
}