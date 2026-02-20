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

@IsTest
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_FieldSetControllerTest {

    private static final String TEST_FIELDSET_API_NAME = 'FS_Contact_Information';

    @IsTest
    private static void testGetResults1() {
        Test.startTest();
        Contact testContact = new Contact(MailingState = 'Maryland', MailingCountry = 'United States', FirstName = 'test', LastName = 'test', Email = 'test@test.com');
        Account testAccount = new Account(Name = 'testAccount');

        insert testAccount;
        testContact.AccountId = testAccount.Id;
        insert testContact;
        FS_FieldSetController.FieldSetForm f = FS_FieldSetController.getForm(testContact.Id, 'Contact', TEST_FIELDSET_API_NAME, 'Contact');

        FS_FieldSetController.upsertRecord(f.record, TEST_FIELDSET_API_NAME);
        String label = FS_FieldSetController.getFieldSetLabel(testContact.Id, 'Contact', 'Address_Information');
        SObject lookup = FS_FieldSetController.getLookup('Account', testAccount.Id);
        System.assertEquals(lookup.Id != null, true);
        System.assertEquals(label != null, true);
        Test.stopTest();
    }

    @IsTest
    private static void updateUserForFonteva_InsertContactWithPersonalEmail_ExpectNoException(){

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')){
            updateUser_InsertContactWithPersonalEmail_ExpectNoException();
        }
    }

    @IsTest
    private static void updateUserForFonteva_InsertContactWithWorkEmail_ExpectNoException(){

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')){
            updateUser_InsertContactWithWorkEmail_ExpectNoException();
        }
    }
    @IsTest
    private static void updateUserForFonteva_InsertContactWithAssistantEmail_ExpectNoException(){

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')){
            updateUser_InsertContactWithAssistantEmail_ExpectNoException();
        }
    }

    @IsTest
    private static void updateUserForFonteva_InsertContactWithOtherEmail_ExpectNoException(){

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')){
            updateUser_InsertContactWithOtherEmail_ExpectNoException();
        }
    }


    private static void updateUser_InsertContactWithPersonalEmail_ExpectNoException() {
        String email = 'testingpersonal@example.com';

        Account acc = new Account(Name = 'Personal Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'PersonalLastname',
                Email = email
        );
        conToInsert.put('OrderApi__Preferred_Email_Type__c','Personal');
        conToInsert.put('OrderApi__Personal_Email__c',email);
        insert conToInsert;

        insertTestPortalUser(conToInsert);

        FS_FieldSetController.updateUser(conToInsert, TEST_FIELDSET_API_NAME);
        String query = 'SELECT Id FROM Contact WHERE OrderApi__Personal_Email__c = :email';
        System.assertEquals(Database.query(query).size() == 1, true);
    }

    private static void updateUser_InsertContactWithWorkEmail_ExpectNoException() {
        String email = 'testingworkl@example.com';

        Account acc = new Account(Name = 'Work Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'WorkLastname',
                Email = email
        );
        conToInsert.put('OrderApi__Preferred_Email_Type__c','Work');
        conToInsert.put('OrderApi__Work_Email__c',email);
        insert conToInsert;

        insertTestPortalUser(conToInsert);

        FS_FieldSetController.updateUser(conToInsert, TEST_FIELDSET_API_NAME);
        String query = 'SELECT Id FROM Contact WHERE OrderApi__Work_Email__c = :email';
        System.assertEquals(Database.query(query).size() == 1, true);
    }

    private static void updateUser_InsertContactWithAssistantEmail_ExpectNoException() {
        String email = 'testingassistant@example.com';
        Account acc = new Account(Name = 'Assistant Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'AssistantLastname',
                Email = email
        );
        conToInsert.put('OrderApi__Preferred_Email_Type__c','Assistant');
        conToInsert.put('OrderApi__Assistant_Email__c',email);
        insert conToInsert;

        insertTestPortalUser(conToInsert);

        FS_FieldSetController.updateUser(conToInsert, TEST_FIELDSET_API_NAME);
        String query = 'SELECT Id FROM Contact WHERE OrderApi__Assistant_Email__c = :email';
        System.assertEquals(Database.query(query).size() == 1, true);
    }

    private static void updateUser_InsertContactWithOtherEmail_ExpectNoException() {
        String email = 'testingother@example.com';

        Account acc = new Account(Name = 'Other Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'OtherLastname',
                Email = email
        );
        conToInsert.put('OrderApi__Preferred_Email_Type__c','Other');
        conToInsert.put('OrderApi__Other_Email__c',email);
        insert conToInsert;

        insertTestPortalUser(conToInsert);

        FS_FieldSetController.updateUser(conToInsert, TEST_FIELDSET_API_NAME);
        String query = 'SELECT Id FROM Contact WHERE OrderApi__Other_Email__c = :email';
        System.assertEquals(Database.query(query).size() == 1, true);
    }
/*
    Temporarily commented out

    @IsTest
    private static void updateUser_InsertContactWithOtherEmailRequiredFieldNotFilled_ExpectException() {
        String email = 'testingother@example.com';

        Account acc = new Account(Name = 'Other Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'OtherLastname',
                Email = email,
                OrderApi__Preferred_Email_Type__c = 'Other',
                OrderApi__Other_Email__c = email
        );
        insert conToInsert;
        insertTestPortalUser(conToInsert);

        email = 'testingother2@example.com';
        conToInsert.OrderApi__Other_Email__c = email;

        try {
            FS_FieldSetController.updateUser(conToInsert, new List<String>{
                    'OrderApi__Work_Email__c'
            });
            System.assert(false, 'Exception should have been thrown.');
        } catch (AuraHandledException ae) {
            System.debug('Passed');
        } catch (Exception e) {
            System.assert(false, 'Wrong exception caught.');
        }

        System.debug([SELECT Id FROM Contact WHERE OrderApi__Other_Email__c = :email].size() == 0);
    }

    @IsTest
    private static void updateUser_InsertContactWithOtherEmailRequiredFieldFilled_ExpectNoException() {
        String email = 'testingother@example.com';

        Account acc = new Account(Name = 'Other Account');
        insert acc;

        Contact conToInsert = new Contact(
                AccountId = acc.Id,
                FirstName = 'Tester',
                LastName = 'OtherLastname',
                Email = email,
                OrderApi__Preferred_Email_Type__c = 'Other',
                OrderApi__Other_Email__c = email
        );
        insert conToInsert;
        insertTestPortalUser(conToInsert);

        email = 'testingother2@example.com';
        conToInsert.OrderApi__Other_Email__c = email;
        conToInsert.OrderApi__Work_Email__c = 'testingWork@example.com';

        FS_FieldSetController.updateUser(conToInsert, new List<String>{
                'OrderApi__Work_Email__c'
        });

        System.debug([SELECT Id FROM Contact WHERE OrderApi__Other_Email__c = :email].size() == 1);
    }


 */

    private static User insertTestPortalUser(Contact con) {

        PermissionSet customPermissionSet = [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                LIMIT 1
        ];


        String orgId = UserInfo.getOrganizationId();
        String dateString =
                String.valueOf(Datetime.now()).replace(' ', '').replace(':', '').replace('-', '');
        Integer randomInt = Integer.valueOf(Math.rint(Math.random() * 1000000));
        String uniqueName = orgId + dateString + randomInt;
        User tuser = new User(FirstName = con.FirstName,
                LastName = con.LastName,
                Email = uniqueName + '@test' + orgId + '.org',
                Username = uniqueName + '@test' + orgId + '.org',
                EmailEncodingKey = 'ISO-8859-1',
                Alias = uniqueName.substring(18, 23),
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                LanguageLocaleKey = 'en_US',
                ProfileId = customPermissionSet.ProfileId,
                ContactId = con.Id);
        insert tuser;
        return tuser;
    }

    @IsTest
    private static void testDependentPicklistValues() {

        // ensure we actually have a mailing state code field so we are certain we have a dependent picklist to use.
        //note: if we cannot run this test. Code coverage for the package is below 75%
        if (FS_ObjectSchemaUtils.getFieldsForObject('Contact').get('mailingstatecode') != null) {

            FS_FieldSetMember mailingCountryCode = new FS_FieldSetMember(false);
            mailingCountryCode.objApiName = 'Contact';
            mailingCountryCode.controllingField = 'mailingcountrycode';
            mailingCountryCode.isDependent = false;
            mailingCountryCode.apiName = 'mailingcountrycode';
            mailingCountryCode.type = 'picklist';
            mailingCountryCode.isNotAccessible = false;
            mailingCountryCode.isNotUpdateable = false;
            mailingCountryCode.isFormula = false;

            FS_FieldSetMember mailingStateCode = new FS_FieldSetMember(false);
            mailingStateCode.objApiName = 'Contact';
            mailingStateCode.controllingField = 'mailingcountrycode';
            mailingStateCode.isDependent = true;
            mailingStateCode.apiName = 'mailingstatecode';
            mailingStateCode.type = 'picklist';
            mailingStateCode.isNotAccessible = false;
            mailingStateCode.isNotUpdateable = false;
            mailingStateCode.isFormula = false;


            Map<String, List<String>> result = FS_FieldSetController.getDependentPicklistValues(mailingCountryCode, mailingStateCode);
            System.assertEquals(result != null, true);

        }
    }

}