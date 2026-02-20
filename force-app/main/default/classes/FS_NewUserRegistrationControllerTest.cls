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
 * 
 * Custom modifications have been made to the below on behalf of ISOC by Alex Carstairs, Slalom 
 */
/**
 * @description FS_NewUserRegistrationControllerTest
 * Test class for FS_NewUserRegistrationController
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
private without sharing class FS_NewUserRegistrationControllerTest {

    private static final String META_DATA_NAME = 'DEFAULT';
    private static final String SELF_REG_CONTACT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Additional_FieldSet';
    private static final String NEW_CONTACT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_New_Contact';
    private static final String NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME = 'FS_DEMO_Contact_Ind_Additional_Questions';
    private static final String NEW_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_New_Account';
    private static final String SEARCH_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Company_Fields';
    private static final String COLUMNS_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Company_Columns';



    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings() {
        return setupTestRegSettings(false, '', '', '','',false,'','','','','','');
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings(Boolean enableRecaptcha, String accountsToDisplay,
            String bannedDomains, String bucketAccount,String selfRegContactFieldSet,Boolean isContactEmailMatch,String createContactFieldSet,String additionalFieldSet,String accountFieldSet, String emailFieldApiName, String accSearchFieldSet, String accColumnsFieldSet) {
        List<FS_New_User_Reg_Settings__mdt> settings = new List<FS_New_User_Reg_Settings__mdt>{
                new FS_New_User_Reg_Settings__mdt(
                        FS_Admin_Id__c = UserInfo.getUserId(),
                        FS_Enable_reCaptcha__c = enableRecaptcha,
                        FS_Accounts_To_Display__c = accountsToDisplay,
                        FS_Banned_Email_Domains__c = bannedDomains,
                        FS_Self_Registration_Bucket_Account__c = bucketAccount,
                        Label = META_DATA_NAME,
                        FS_Save_Without_Account__c = true,
                        FS_Self_Registration_Contact_Fieldset__c = selfRegContactFieldSet,
                        FS_Contact_Email_Match__c = isContactEmailMatch,
                        FS_Create_Contact_Field_Set__c = createContactFieldSet,
                        FS_Ind_Additional_Questions_Fieldset__c = additionalFieldSet,
                        FS_Create_Account_Field_Set__c = accountFieldSet,
                        FS_Verify_Email_Field__c = emailFieldApiName,
                        FS_Company_Search_Columns_Field_Set__c = accColumnsFieldSet,
                        FS_Company_Search_Field_Set__c = accSearchFieldSet
                )
        };

        FS_NewUserRegistrationController.setTestSettings(settings);

        return settings;

    }

    @TestSetup static void setup() {
        Account a = new Account(Name = 'Test Account', ShippingCountry = 'United States');
        insert a;

        Account domainAccount = new Account(Name = 'Domain Account', ShippingCountry = 'United States', FS_Email_Domain__c = 'example.com');
        insert domainAccount;

        Contact c = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c.put('Email','fsemailupdatetest@example.com');
        insert c;

        Contact c1 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c1.put('Email','fsemailupdatetest3@example.com');
        insert c1;

        Contact c2 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c2.put('Email','fsemailupdatetest5@example.com');
        insert c2;


        Contact c3 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c3.put('Email','fsemailupdatetest4@example.com');
        insert c3;

        Profile prf = [SELECT Id FROM Profile WHERE Name = 'Fonteva Customer Community Login'];

        User u = new User(
                Username = 'fsemailupdatetest@example.com',
                Email = 'fsemailupdatetest@example.com',
                LastName = 'test',
                Alias = 'test',
                CommunityNickname = 'test12341234',
                TimeZoneSidKey = 'America/Los_Angeles',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                ProfileId = prf.Id,
                ContactId = c.Id);
        insert u;

        setupTestRegSettings();
    }

    @IsTest
    private static void testNewUserRegLoginSetup() {
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME,'', 'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(17, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).size());
    }

    @IsTest
    private static void testCheckEmail() {
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest@example.com',
                null, 
                true, 
                META_DATA_NAME
            ).get('User Exists')
        );

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest@example.com',
                null,
                false, 
                META_DATA_NAME
            ).get('User Exists')
        );

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(NEW_CONTACT_FIELDSET_API_NAME).get('fieldSetNewContact'));

        System.assertNotEquals(
            null, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest1@test.com',
                null, false, 
                META_DATA_NAME
            ).get('Create New Account')
        );
        

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest3@example.com',
                null, true, META_DATA_NAME
            ).get('Contact Exists')
        );

        setupTestRegSettings(false, '', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest4@example.com',
                null, false, 
                META_DATA_NAME
            ).get('Contact Exists')
        );
    
        setupTestRegSettings(false, '', 'test.com', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
            System.assertEquals(
                true, 
                FS_NewUserRegistrationController.checkEmail(
                    'fsemailupdatetest4@test.com',
                    null,false,
                    META_DATA_NAME
                ).get('Banned Email')
            );

        setupTestRegSettings(true, '', 'test.com', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest4@test.com',
                null, false, META_DATA_NAME
            ).get('CaptchaVerifyFailed')
        );

        Account bucketAccount = new Account(Name = 'Bucket Account Test');
        insert bucketAccount;

        setupTestRegSettings(false, '', '', bucketAccount.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest4@test.com',
                        null, true, META_DATA_NAME
                ).get('Matched Bucket Account')
        );
    }

    @IsTest
    private static void testAccountDomainMatched_BucketAccount_ExpectMatchedBucketAccount(){

        Account a = new Account(Name = 'Test Account1', FS_Email_Domain__c = 'test.com');
        insert a;

        setupTestRegSettings(false, '', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest4@test.com',
                        null, true, META_DATA_NAME
                ).get('Matched Bucket Account')
        );
    }

    @IsTest
    private static void testResetPassword() {
        setupTestRegSettings(false, '', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(true, FS_NewUserRegistrationController.resetPassword('fsemailupdatetest@example.com').get('User Exists'));
    }

    @IsTest
    private static void testCreateContactAndUser() {
        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','fsemailupdatetest1@example.com');

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME,'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(null, FS_NewUserRegistrationController.createContactAndUser('useExistingAccount',
                JSON.serialize(c), JSON.serialize(a), '123qweasd', META_DATA_NAME, '', '', '').get('Success'));
    }

    @IsTest
    private static void testCreateContactAccountAndUser_DomainMatching_ExpectSuccess() {
        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','fsemailupdatetest1@example.com');

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '',SELF_REG_CONTACT_FIELDSET_API_NAME,false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME,'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(null, FS_NewUserRegistrationController.createContactAndUser('',
                JSON.serialize(c), JSON.serialize(a), '123qweasd', META_DATA_NAME, '', '', '').get('Success'));
    }
    @SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
    @IsTest
    private static void testCreateUserForMultipleOrgs() {

        List<String> contactAPINames = new List<String>();
        Map <String, Schema.SObjectField> fieldMap = Schema.SObjectType.Contact.fields.getMap();
        for (Schema.SObjectField field : fieldMap.values()) {
            contactAPINames.add(field.getDescribe().getName());
        }
        if(contactAPINames.contains('OrderApi__Preferred_Email__c')){
            testUpdateContactForFontevaVersion();
        }else if(contactAPINames.contains('npe01__Preferred_Email__c')){
            testUpdateContactForNpeVersion();
        }
    }

    private static void testUpdateContactForFontevaVersion(){

        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;

        Contact c1 = new Contact(AccountId =a.Id);
        c1.put('FirstName','Test');
        c1.put('LastName','Contact 1');
        c1.put('Email','fsemailupdatetest6@example.com');
        c1.put('OrderApi__Preferred_Email_Type__c','Work');
        c1.put('OrderApi__Sync_Email__c',false);
        c1.put('MailingCountry','United States'); ///????

        insert c1;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }
    private static void testUpdateContactForNpeVersion(){
        Account a = new Account(Name = 'Test Account2', ShippingCountry = 'United States');
        insert a;

        Contact c2 = new Contact(AccountId =a.Id);
        c2.put('FirstName','Test');
        c2.put('LastName','Contact 2');
        c2.put('npe01__WorkEmail__c','fsemailupdatetest8@example.com');
        c2.put('npe01__HomeEmail__c','fsemailupdatetest9@example.com');

        insert c2;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }
    @IsTest
    private static void testUpdateContactForBaseOrgVersion(){
        Account a = new Account(Name = 'Test Account3', ShippingCountry = 'United States');
        insert a;
        Contact c3 = new Contact(LastName = 'Contact 3',FirstName = 'Test',Email = 'fsemailupdatetest10@example.com',AccountId =a.Id, MailingCountry='United States');
        insert c3;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', a.Id,SELF_REG_CONTACT_FIELDSET_API_NAME,true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }

    @IsTest
    private static void testAdditionalQuestions(){

        Account a = new Account(Name = 'Test Account3', ShippingCountry = 'United States');
        insert a;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '',
                a.Id,SELF_REG_CONTACT_FIELDSET_API_NAME,false,NEW_CONTACT_FIELDSET_API_NAME,NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME,'','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).get('selfRegAdditionalQuestions'));
        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).get('individualAccountAdditionalQuestions'));
    }

    @IsTest
    private static void testCreateContactAndUserWithoutPassword() {
        setupTestRegSettings(false, '', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME, 'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        Account a = new Account(
            Name = 'Test Account1', 
            ShippingCountry = 'United States'
        );
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','semailupdatetest1@test.com');
        c.put('OrderApi__Preferred_Email_Type__c','Work');
        
        System.assertEquals(
            null, 
            FS_NewUserRegistrationController.createContactAndUser(
                'useExistingAccount',
                JSON.serialize(c), 
                JSON.serialize(a), '',
                META_DATA_NAME, '', '', ''
            ).get('MailSent')
        );
    }

    @IsTest
    private static void testCreateContactAndUserCaptchaFail() {
        setupTestRegSettings(true, '', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.createContactAndUser(
                'useExistingAccount',
                '', '', '', META_DATA_NAME,
                '', '', ''
            ).get('CaptchaVerifyFailed')
        );
    }


    @IsTest
    private static void testSearchAccount() {

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.searchAccounts('Test', null, META_DATA_NAME);
        System.assertEquals(1, result.size());
    }

    @IsTest
    private static void testSearchAccountCaptchaFail() {
        setupTestRegSettings(true, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.searchAccounts('Test', null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assert((Boolean) result.get('CaptchaVerifyFailed'));
    }

    @IsTest
    private static void testGetBucketAccountRecord() {
        Account a = [SELECT Id, Name FROM Account WHERE Name = 'Test Account' LIMIT 1];
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.getBucketAccountRecord(null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assertEquals(a.Id, ((Account) result.get('Account')).Id);
        System.assertEquals(a.Name, ((Account) result.get('Account')).Name);
    }

    @IsTest
    private static void testGetBucketAccountRecordCaptchaFail() {
        Account a = [SELECT Id, Name FROM Account WHERE Name = 'Test Account' LIMIT 1];
        setupTestRegSettings(true, 'ShippingCountry = \'United States\'', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.getBucketAccountRecord(null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assert((Boolean) result.get('CaptchaVerifyFailed'));
    }
}



/* ORIGINAL FILE COMMENTED BELOW


@SuppressWarnings('PMD.ApexDoc')
@IsTest
private without sharing class FS_NewUserRegistrationControllerTest {

    private static final String META_DATA_NAME = 'DEFAULT';
    private static final String SELF_REG_CONTACT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Additional_FieldSet';
    private static final String NEW_CONTACT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_New_Contact';
    private static final String NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME = 'FS_DEMO_Contact_Ind_Additional_Questions';
    private static final String NEW_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_New_Account';
    private static final String SEARCH_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Company_Fields';
    private static final String COLUMNS_ACCOUNT_FIELDSET_API_NAME = 'FS_DEMO_New_User_Reg_Company_Columns';



    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings() {
        return setupTestRegSettings(false, '', '', '','',false,'','','','','','');
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<FS_New_User_Reg_Settings__mdt> setupTestRegSettings(Boolean enableRecaptcha, String accountsToDisplay,
            String bannedDomains, String bucketAccount,String selfRegContactFieldSet,Boolean isContactEmailMatch,String createContactFieldSet,String additionalFieldSet,String accountFieldSet, String emailFieldApiName, String accSearchFieldSet, String accColumnsFieldSet) {
        List<FS_New_User_Reg_Settings__mdt> settings = new List<FS_New_User_Reg_Settings__mdt>{
                new FS_New_User_Reg_Settings__mdt(
                        FS_Admin_Id__c = UserInfo.getUserId(),
                        FS_Enable_reCaptcha__c = enableRecaptcha,
                        FS_Accounts_To_Display__c = accountsToDisplay,
                        FS_Banned_Email_Domains__c = bannedDomains,
                        FS_Self_Registration_Bucket_Account__c = bucketAccount,
                        Label = META_DATA_NAME,
                        FS_Save_Without_Account__c = true,
                        FS_Self_Registration_Contact_Fieldset__c = selfRegContactFieldSet,
                        FS_Contact_Email_Match__c = isContactEmailMatch,
                        FS_Create_Contact_Field_Set__c = createContactFieldSet,
                        FS_Ind_Additional_Questions_Fieldset__c = additionalFieldSet,
                        FS_Create_Account_Field_Set__c = accountFieldSet,
                        FS_Verify_Email_Field__c = emailFieldApiName,
                        FS_Company_Search_Columns_Field_Set__c = accColumnsFieldSet,
                        FS_Company_Search_Field_Set__c = accSearchFieldSet
                )
        };

        FS_NewUserRegistrationController.setTestSettings(settings);

        return settings;

    }

    @TestSetup static void setup() {
        Account a = new Account(Name = 'Test Account', ShippingCountry = 'United States');
        insert a;

        Account domainAccount = new Account(Name = 'Domain Account', ShippingCountry = 'United States', FS_Email_Domain__c = 'example.com');
        insert domainAccount;

        Contact c = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c.put('Email','fsemailupdatetest@example.com');
        insert c;

        Contact c1 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c1.put('Email','fsemailupdatetest3@example.com');
        insert c1;

        Contact c2 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c2.put('Email','fsemailupdatetest5@example.com');
        insert c2;


        Contact c3 = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = a.Id, MailingCountry = 'United States');
        c3.put('Email','fsemailupdatetest4@example.com');
        insert c3;

        Profile prf = [SELECT Id FROM Profile WHERE Name = 'Fonteva Customer Community Login User'];

        User u = new User(
                Username = 'fsemailupdatetest@example.com',
                Email = 'fsemailupdatetest@example.com',
                LastName = 'test',
                Alias = 'test',
                CommunityNickname = 'test12341234',
                TimeZoneSidKey = 'America/Los_Angeles',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                ProfileId = prf.Id,
                ContactId = c.Id);
        insert u;

        setupTestRegSettings();
    }

    @IsTest
    private static void testNewUserRegLoginSetup() {
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME,'', 'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(17, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).size());
    }

    @IsTest
    private static void testCheckEmail() {
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest@example.com',
                null, 
                true, 
                META_DATA_NAME
            ).get('User Exists')
        );

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest@example.com',
                null,
                false, 
                META_DATA_NAME
            ).get('User Exists')
        );

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(NEW_CONTACT_FIELDSET_API_NAME).get('fieldSetNewContact'));

        System.assertNotEquals(
            null, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest1@test.com',
                null, false, 
                META_DATA_NAME
            ).get('Create New Account')
        );
        

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest3@example.com',
                null, true, META_DATA_NAME
            ).get('Contact Exists')
        );

        setupTestRegSettings(false, '', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest4@example.com',
                null, false, 
                META_DATA_NAME
            ).get('Contact Exists')
        );
    
        setupTestRegSettings(false, '', 'test.com', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
            System.assertEquals(
                true, 
                FS_NewUserRegistrationController.checkEmail(
                    'fsemailupdatetest4@test.com',
                    null,false,
                    META_DATA_NAME
                ).get('Banned Email')
            );

        setupTestRegSettings(true, '', 'test.com', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.checkEmail(
                'fsemailupdatetest4@test.com',
                null, false, META_DATA_NAME
            ).get('CaptchaVerifyFailed')
        );

        Account bucketAccount = new Account(Name = 'Bucket Account Test');
        insert bucketAccount;

        setupTestRegSettings(false, '', '', bucketAccount.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest4@test.com',
                        null, true, META_DATA_NAME
                ).get('Matched Bucket Account')
        );
    }

    @IsTest
    private static void testAccountDomainMatched_BucketAccount_ExpectMatchedBucketAccount(){

        Account a = new Account(Name = 'Test Account1', FS_Email_Domain__c = 'test.com');
        insert a;

        setupTestRegSettings(false, '', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest4@test.com',
                        null, true, META_DATA_NAME
                ).get('Matched Bucket Account')
        );
    }

    @IsTest
    private static void testResetPassword() {
        setupTestRegSettings(false, '', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(true, FS_NewUserRegistrationController.resetPassword('fsemailupdatetest@example.com').get('User Exists'));
    }

    @IsTest
    private static void testCreateContactAndUser() {
        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','fsemailupdatetest1@example.com');

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME,'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(true, FS_NewUserRegistrationController.createContactAndUser('useExistingAccount',
                JSON.serialize(c), JSON.serialize(a), '123qweasd', META_DATA_NAME, '', '', '').get('Success'));
    }

    @IsTest
    private static void testCreateContactAccountAndUser_DomainMatching_ExpectSuccess() {
        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','fsemailupdatetest1@example.com');

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '',SELF_REG_CONTACT_FIELDSET_API_NAME,false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME,'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(true, FS_NewUserRegistrationController.createContactAndUser('',
                JSON.serialize(c), JSON.serialize(a), '123qweasd', META_DATA_NAME, '', '', '').get('Success'));
    }
    @SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
    @IsTest
    private static void testCreateUserForMultipleOrgs() {

        List<String> contactAPINames = new List<String>();
        Map <String, Schema.SObjectField> fieldMap = Schema.SObjectType.Contact.fields.getMap();
        for (Schema.SObjectField field : fieldMap.values()) {
            contactAPINames.add(field.getDescribe().getName());
        }
        if(contactAPINames.contains('OrderApi__Preferred_Email__c')){
            testUpdateContactForFontevaVersion();
        }else if(contactAPINames.contains('npe01__Preferred_Email__c')){
            testUpdateContactForNpeVersion();
        }
    }

    private static void testUpdateContactForFontevaVersion(){

        Account a = new Account(Name = 'Test Account1', ShippingCountry = 'United States');
        insert a;

        Contact c1 = new Contact(AccountId =a.Id);
        c1.put('FirstName','Test');
        c1.put('LastName','Contact 1');
        c1.put('Email','fsemailupdatetest6@example.com');
        c1.put('OrderApi__Preferred_Email_Type__c','Work');
        c1.put('OrderApi__Sync_Email__c',false);
        c1.put('MailingCountry','United States');

        insert c1;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }
    private static void testUpdateContactForNpeVersion(){
        Account a = new Account(Name = 'Test Account2', ShippingCountry = 'United States');
        insert a;

        Contact c2 = new Contact(AccountId =a.Id);
        c2.put('FirstName','Test');
        c2.put('LastName','Contact 2');
        c2.put('npe01__WorkEmail__c','fsemailupdatetest8@example.com');
        c2.put('npe01__HomeEmail__c','fsemailupdatetest9@example.com');

        insert c2;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }
    @IsTest
    private static void testUpdateContactForBaseOrgVersion(){
        Account a = new Account(Name = 'Test Account3', ShippingCountry = 'United States');
        insert a;
        Contact c3 = new Contact(LastName = 'Contact 3',FirstName = 'Test',Email = 'fsemailupdatetest10@example.com',AccountId =a.Id);
        insert c3;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', a.Id,SELF_REG_CONTACT_FIELDSET_API_NAME,true,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
                true,
                FS_NewUserRegistrationController.checkEmail(
                        'fsemailupdatetest3@example.com',
                        null, true, META_DATA_NAME
                ).get('Contact Exists')
        );
    }

    @IsTest
    private static void testAdditionalQuestions(){

        Account a = new Account(Name = 'Test Account3', ShippingCountry = 'United States');
        insert a;

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '',
                a.Id,SELF_REG_CONTACT_FIELDSET_API_NAME,false,NEW_CONTACT_FIELDSET_API_NAME,NEW_CONTACT_ADDITIONAL_FIELDSET_API_NAME,'','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).get('selfRegAdditionalQuestions'));
        System.assertNotEquals(null, FS_NewUserRegistrationController.newUserRegSetup(META_DATA_NAME).get('individualAccountAdditionalQuestions'));
    }

    @IsTest
    private static void testCreateContactAndUserWithoutPassword() {
        setupTestRegSettings(false, '', '', '','',false,NEW_CONTACT_FIELDSET_API_NAME,'',NEW_ACCOUNT_FIELDSET_API_NAME, 'Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        Account a = new Account(
            Name = 'Test Account1', 
            ShippingCountry = 'United States'
        );
        Contact c = new Contact(FirstName = 'Test1', LastName = 'Contact1', AccountId = a.Id);
        c.put('Email','semailupdatetest1@test.com');
        c.put('OrderApi__Preferred_Email_Type__c','Work');
        
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.createContactAndUser(
                'useExistingAccount',
                JSON.serialize(c), 
                JSON.serialize(a), '',
                META_DATA_NAME, '', '', ''
            ).get('MailSent')
        );
    }

    @IsTest
    private static void testCreateContactAndUserCaptchaFail() {
        setupTestRegSettings(true, '', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);
        System.assertEquals(
            true, 
            FS_NewUserRegistrationController.createContactAndUser(
                'useExistingAccount',
                '', '', '', META_DATA_NAME,
                '', '', ''
            ).get('CaptchaVerifyFailed')
        );
    }


    @IsTest
    private static void testSearchAccount() {

        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.searchAccounts('Test', null, META_DATA_NAME);
        System.assertEquals(1, result.size());
    }

    @IsTest
    private static void testSearchAccountCaptchaFail() {
        setupTestRegSettings(true, 'ShippingCountry = \'United States\'', '', '','',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.searchAccounts('Test', null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assert((Boolean) result.get('CaptchaVerifyFailed'));
    }

    @IsTest
    private static void testGetBucketAccountRecord() {
        Account a = [SELECT Id, Name FROM Account WHERE Name = 'Test Account' LIMIT 1];
        setupTestRegSettings(false, 'ShippingCountry = \'United States\'', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.getBucketAccountRecord(null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assertEquals(a.Id, ((Account) result.get('Account')).Id);
        System.assertEquals(a.Name, ((Account) result.get('Account')).Name);
    }

    @IsTest
    private static void testGetBucketAccountRecordCaptchaFail() {
        Account a = [SELECT Id, Name FROM Account WHERE Name = 'Test Account' LIMIT 1];
        setupTestRegSettings(true, 'ShippingCountry = \'United States\'', '', a.Id,'',false,'','','','Email', SEARCH_ACCOUNT_FIELDSET_API_NAME, COLUMNS_ACCOUNT_FIELDSET_API_NAME);

        Map<String, Object> result = FS_NewUserRegistrationController.getBucketAccountRecord(null, META_DATA_NAME);
        System.assertEquals(1, result.size());
        System.assert((Boolean) result.get('CaptchaVerifyFailed'));
    }
}
*/