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
@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
public without sharing class FS_ContactsRuleTest {
    private static final String TEST_EMAIL = 'test@gmail.com';
    private static final String TEST_PERSONAL_EMAIL = 'testpersonal@gmail.com';
    private static final String TEST_OTHER_EMAIL = 'testother@gmail.com';
    private static final String TEST_ASSISTANT_EMAIL = 'testassistant@gmail.com';
    private static final String TEST_WORK_EMAIL = 'testwork@gmail.com';
    private static final String TEST_LAST_NAME = 'test';


    @TestSetup
    private static void install() {
        Framework.Installer.install();

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule contactRule = new Framework.RoutingRule();
        contactRule.apexClass = FS_ContactsRule.class.getName();
        contactRule.namespace = ' ';
        contactRule.isEnabled = true;
        contactRule.sObjectName = SObjectType.Contact.getName();
        contactRule.executionOrder = 0;
        rules.add(contactRule);
        Framework.Config.push(rules);

        //Contact
        Contact contact = createContact(TEST_LAST_NAME, TEST_EMAIL);
        contact.OrderApi__Personal_Email__c = TEST_PERSONAL_EMAIL;
        contact.OrderApi__Work_Email__c = TEST_WORK_EMAIL;
        insert contact;
        System.assertEquals(contact.Email, TEST_EMAIL);

        //insert custom settings
        List<ContactToUserFieldMapping__c> oContactCustomSettings = new List<ContactToUserFieldMapping__c>{
                new ContactToUserFieldMapping__c(Name = 'lastNameField', IsActive__c = true, UserField__c = 'LastName',
                        ContactField__c = 'LastName'),
                new ContactToUserFieldMapping__c(Name = 'firstNameField', IsActive__c = true, UserField__c = 'FirstName',
                        ContactField__c = 'FirstName'),
                new ContactToUserFieldMapping__c(Name = 'Email', IsActive__c = true, UserField__c = 'Email',
                        ContactField__c = 'Email'),
                new ContactToUserFieldMapping__c(Name = 'Username', IsActive__c = true, UserField__c = 'Username',
                        ContactField__c = 'Email'),
                new ContactToUserFieldMapping__c(Name = 'Phone', IsActive__c = true, UserField__c = 'Phone',
                        ContactField__c = 'Phone')
        };

        insert oContactCustomSettings;
    }

    @IsTest
    private static void testContactTgr() {

        List<OrderApi__Subscription__c> oSubscriptionList = new List<OrderApi__Subscription__c>();
        Account a = createAccount('TestAccountFS');
        insert a;
        Account a2 = createAccount('TestAccountFS22');
        insert a2;
        List<Contact> oContactList = new List<Contact>();
        Contact oContact1 = createContact('testoContact1', 'fsSubsTest2@exampleFS.com');
        oContact1.AccountId = a.Id;
        oContact1.OrderApi__Preferred_Email_Type__c = 'Personal';
        oContact1.OrderApi__Personal_Email__c = 'test@FS1.com';
        oContact1.OrderApi__Work_Email__c = 'testWorkEmail4@FS2.com';
        oContact1.Email = 'test@FS.com';
        oContactList.add(oContact1);

        Contact oContact2 = createContact('testoContact12', 'fsSubsTest22@exampleFS.com');
        oContact2.AccountId = a2.Id;
        oContact2.OrderApi__Preferred_Email_Type__c = 'Personal';
        oContact2.OrderApi__Personal_Email__c = 'test@FS5.com';
        oContact2.OrderApi__Work_Email__c = 'testWorkEmail3@FS6.com';
        oContactList.add(oContact2);

        Contact oContact3 = createContact('testc', 'fsSubsTest12@exampleFS.org');
        oContact3.AccountId = a.Id;
        oContact3.OrderApi__Preferred_Email_Type__c = 'Personal';
        oContact3.OrderApi__Personal_Email__c = 'test@FS7.com';
        oContact3.OrderApi__Work_Email__c = 'testWorkEmail2@FS8.com';
        oContactList.add(oContact3);

        insert oContactList;

        OrderApi__Item_Class__c oItemClass = createItemClass('testItemClass');
        oItemClass.OrderApi__Enable_Assignments__c = true;
        oItemClass.OrderApi__Assignment_SObject__c = 'Contact';
        insert oItemClass;
        OrderApi__Item__c oItem = createItem('Basic Operator Membership', oItemClass.Id);
        insert oItem;
        OrderApi__Subscription_Plan__c oSubsPlan = createSubsPlan('1 Year');
        oSubsPlan.OrderApi__Type__c = 'Termed';
        oSubsPlan.OrderApi__Initial_Term_Months__c = 6;
        oSubsPlan.OrderApi__Is_Active__c = true;
        insert oSubsPlan;
        OrderApi__Sales_Order__c oSalesOrder = createSalesOrder(oContact3.Id, a.Id, 'Receipt', 'Open' );
        insert oSalesOrder;
        OrderApi__Sales_Order_Line__c oSalesOrderLine = createSalesOrderLine(oItem.Id, oSalesOrder.Id);
        insert oSalesOrderLine;
        oSalesOrder.OrderApi__Is_Closed__c = true;
        update oSalesOrder;
        oSalesOrder.OrderApi__Is_Posted__c = true;
        update oSalesOrder;

        OrderApi__Item__c oItemNULL = createItem('', oItemClass.Id);
        insert oItemNULL;

        OrderApi__Sales_Order_Line__c oSalesOrderLineNULL = createSalesOrderLine(oItemNULL.Id, oSalesOrder.Id);
        insert oSalesOrderLineNULL;
        oSalesOrder.OrderApi__Is_Closed__c = true;
        update oSalesOrder;
        oSalesOrder.OrderApi__Is_Posted__c = true;
        update oSalesOrder;

        OrderApi__Subscription__c oSubscription = createSubscription(oItem.Id, oSubsPlan.Id, a.Id, oContact3.Id, oSalesOrderLine.Id);
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today().addDays(-20);
        oSubscription.OrderApi__Current_Term_Start_Date__c = System.today().addDays(-25);
        oSubscription.OrderApi__Status__c = 'Expired';
        oSubscription.OrderApi__Is_Active__c = false;
        oSubscriptionList.add(oSubscription);
        oSubscription = createSubscription(oItem.Id, oSubsPlan.Id, a.Id, oContact3.Id, oSalesOrderLine.Id);
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today().addDays(-10);
        oSubscription.OrderApi__Current_Term_Start_Date__c = System.today().addDays(-15);
        oSubscription.OrderApi__Status__c = 'Expired';
        oSubscription.OrderApi__Is_Active__c = false;
        oSubscriptionList.add(oSubscription);
        oSubscription = createSubscription(oItemNULL.Id, oSubsPlan.Id, a.Id, oContact3.Id, oSalesOrderLineNULL.Id);
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today().addDays(-10);
        oSubscription.OrderApi__Current_Term_Start_Date__c = System.today().addDays(-35);
        oSubscription.OrderApi__Status__c = 'Expired';
        oSubscription.OrderApi__Is_Active__c = false;
        oSubscriptionList.add(oSubscription);
        oSubscription = createSubscription(oItemNULL.Id, oSubsPlan.Id, a.Id, oContact3.Id, oSalesOrderLineNULL.Id);
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today().addDays(10);
        oSubscription.OrderApi__Current_Term_Start_Date__c = System.today().addDays(-35);
        oSubscription.OrderApi__Is_Active__c = true;
        oSubscriptionList.add(oSubscription);
        oSubscription = createSubscription(oItemNULL.Id, oSubsPlan.Id, a.Id, oContact3.Id, oSalesOrderLineNULL.Id);
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today().addDays(10);
        oSubscription.OrderApi__Current_Term_Start_Date__c = System.today().addDays(-35);
        oSubscription.OrderApi__Is_Active__c = true;

        oSubscriptionList.add(oSubscription);

        insert oSubscriptionList;

        OrderApi__Assignment_Role__c oAssignmentRole = new OrderApi__Assignment_Role__c();
        oAssignmentRole.OrderApi__Is_Active__c = true;
        oAssignmentRole.OrderApi__Item_Class__c = oItemClass.Id;
        oAssignmentRole.Name = 'testRole';
        insert oAssignmentRole;
        OrderApi__Assignment__c oAssignments = new OrderApi__Assignment__c();
        oAssignments.OrderApi__Subscription__c = oSubscriptionList[0].Id;
        oAssignments.OrderApi__Item_Class__c = oItemClass.Id;
        oAssignments.OrderApi__Assignment_Role__c = oAssignmentRole.Id;
        oAssignments.OrderApi__Contact__c = oContact1.Id;
        oAssignments.OrderApi__Is_Primary__c = true;
        insert oAssignments;

        Id adminProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'System Administrator'].Id;
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;

        List<User> oUserList = new List<User>();
        User u1 = createTestUser(adminProfileId, 'fusionSpan', 'Testing');
        /*new User(Alias = 'standt', Email='admin_test@FS9.com',
                           EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US',
                           LocaleSidKey='en_US', ProfileId = p1,
                           TimeZoneSidKey='America/Los_Angeles', UserName='admin_test@FS10.com');*/
        //u1.ContactId =c.Id;
        oUserList.add(u1);
        User u21 = createTestUser(adminProfileId, 'fusionSpan2', 'Testing2');
        /*new User(Alias = 'standt', Email='admin_fsSubsTest2@example.com',
                        EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US',
                        LocaleSidKey='en_US', ProfileId = p1,
                        TimeZoneSidKey='America/Los_Angeles', UserName='FS101Admin0011@example.com');*/
        //u21.ContactId =oContact1.Id;
        oUserList.add(u21);

        User ucc = createTestUser(communityProfileId, 'fuisonSpan3', 'Testing3');
        /*new User(Alias = 'standt', Email='New_'+oContact3.Email,
                            EmailEncodingKey='UTF-8', LastName='Testing', LanguageLocaleKey='en_US',
                            LocaleSidKey='en_US', ProfileId = communityProfileId,
                            TimeZoneSidKey='America/Los_Angeles', UserName='New_'+oContact3.Email); */
        ucc.ContactId = oContact3.Id;
        ucc.Username = oContact3.Email;
        oUserList.add(ucc);

        insert oUserList;
        Map<Id, Contact> contactMap = new Map<Id, Contact>();
        System.runAs(u1) {
            Test.startTest();


            oContact1.Email = 'New_' + oContact1.Email;
            oContact1.OrderApi__Personal_Email__c = 'New_' + oContact1.OrderApi__Personal_Email__c;
            oContact1.OrderApi__Work_Email__c = 'New_' + oContact1.OrderApi__Work_Email__c;
            oContact1.AccountId = a2.Id;
            contactMap.put(oContact1.Id, oContact1);
            oContact2.Email = 'New_' + oContact2.Email;
            oContact2.OrderApi__Personal_Email__c = 'New_' + oContact2.OrderApi__Personal_Email__c;
            oContact2.OrderApi__Work_Email__c = 'New_' + oContact2.OrderApi__Work_Email__c;
            oContact2.AccountId = a2.Id;
            contactMap.put(oContact2.Id, oContact2);
            oContact3.Email = 'New_' + oContact3.Email;
            oContact3.OrderApi__Personal_Email__c = 'New_' + oContact3.OrderApi__Personal_Email__c;
            oContact3.OrderApi__Work_Email__c = 'New_' + oContact3.OrderApi__Work_Email__c;
            oContact3.AccountId = a2.Id;
            contactMap.put(oContact3.Id, oContact3);

            update contactMap.values();

            Test.stopTest();
        }

        List<User> relevantUsers = [SELECT Id, ContactId, Email FROM User WHERE ContactId IN :contactMap.keySet()];
        for (User currUsr : relevantUsers) {
            System.assert(currUsr.Email == contactMap.get(currUsr.ContactId).Email, 'Email Mismatch - user email: '
                    + currUsr.Email + ' | contact email: ' + contactMap.get(currUsr.ContactId).Email);
        }
    }

    @IsTest
    private static void changingPreferredEmailToWork_ExpectEmailEqualsWork() {
        Contact contact = [SELECT Id FROM Contact WHERE LastName = :TEST_LAST_NAME LIMIT 1];
        contact.HasOptedOutOfEmail = true;
        contact.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.WORK_TYPE;
        contact.OrderApi__Work_Email__c = TEST_WORK_EMAIL;
        update contact;
        Contact contactAfterUpdate = [SELECT Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, TEST_WORK_EMAIL);
        System.assertEquals(contact.OrderApi__Work_Email__c, TEST_WORK_EMAIL);

    }

    @IsTest
    private static void duplicateEmail_ExpectedExceptionOnUserRecordTest() {

        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login' LIMIT 1].Id;
        List<User> oUserList = new List<User>();

        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;

        Contact contact1 = new Contact(FirstName = 'FTest', LastName = 'LTest', MailingCountry = 'United States');
        contact1.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.WORK_TYPE;
        contact1.OrderApi__Work_Email__c = TEST_ASSISTANT_EMAIL;
        contact1.AccountId = account.Id;
        contact1.Email = 'test1@test.com';
        insert contact1;

        Contact contact2 = new Contact(FirstName = 'FTest2', LastName = 'LTest2', MailingCountry = 'United States');
        contact2.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.WORK_TYPE;
        contact2.OrderApi__Work_Email__c = TEST_PERSONAL_EMAIL;
        contact2.AccountId = account.Id;
        contact2.Email = 'test2@test.com';
        insert contact2;

        User u1 = createTestUser(communityProfileId, 'FTest', 'LTest');
        u1.Email = TEST_ASSISTANT_EMAIL;
        u1.ContactId = contact1.Id;

        User u2 = createTestUser(communityProfileId, 'FTest2', 'LTest2');
        u2.Email = TEST_PERSONAL_EMAIL;
        u2.ContactId = contact2.Id;

        oUserList.add(u1);
        oUserList.add(u2);
        insert oUserList;

        Contact contactBeforeUpdate = [SELECT Id,LastName,Email FROM Contact WHERE LastName = 'LTest' LIMIT 1];
        contactBeforeUpdate.Email = TEST_PERSONAL_EMAIL;
        update contactBeforeUpdate;

        User userAfterUpdate = [SELECT Id, LastName,Email FROM User WHERE ContactId = :contact1.Id LIMIT 1];
        Contact contactAfterUpdate = [SELECT Id,LastName,Email FROM Contact WHERE Id = :contact1.Id LIMIT 1];

        System.assertNotEquals(contactAfterUpdate.Email, userAfterUpdate.Email, 'Ignore duplicate email validation rule');
    }

    @IsTest
    private static void contactFieldsUpdate_ExpectUserFieldUpdateWithCommunityUser() {
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;

        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;

        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        insert contact;

        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        insert user;



        //Running test case as non system user. NOTE: This particular test can fail due to sharing setting
        // Review your sharing settings and comment out this test if you are having issues with it passing in your org.
        System.runAs(user) {
            Test.startTest();
            Contact contactBeforeUpdate =
                [SELECT Id, AccountId, Phone,FirstName,LastName,Email FROM Contact WHERE Id = :contact.Id LIMIT 1];

            contactBeforeUpdate.Phone = '88888888888';
            contactBeforeUpdate.FirstName ='NewFirstName';
            contactBeforeUpdate.LastName ='NewLastName';
            contactBeforeUpdate.Email =TEST_WORK_EMAIL;
            update contactBeforeUpdate;
            Test.stopTest();
        }

        Contact contactAfterUpdate = [SELECT Id,LastName,FirstName,Phone,Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, FirstName,Phone,Username,Email,LastName FROM User WHERE ContactId = :contact.Id LIMIT 1];

        System.assertEquals(contactAfterUpdate.LastName, userAfterUpdate.LastName);
        System.assertEquals(contactAfterUpdate.FirstName, userAfterUpdate.FirstName);
        System.assertEquals(contactAfterUpdate.Email, userAfterUpdate.Email);
        System.assertEquals(contactAfterUpdate.Email, userAfterUpdate.Username);
        System.assertEquals(contactAfterUpdate.Phone, userAfterUpdate.Phone);
    }



    @IsTest
    private static void lastNameChangesOnContact_ExpectChangesInLastNameOfUser() {
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;
        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;
        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        insert contact;
        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        insert user;
        Test.startTest();
        Contact contactBeforeUpdate = [SELECT Id,LastName FROM Contact WHERE LastName = 'lastTest' LIMIT 1];
        contact.LastName = 'NewLastName';
        update contactBeforeUpdate;
        Test.stopTest();
        Contact contactAfterUpdate = [SELECT Id,LastName FROM Contact WHERE Id = :contact.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, LastName FROM User WHERE ContactId = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.LastName, userAfterUpdate.LastName);
    }

    @IsTest
    private static void firstNameChangesOnContact_ExpectChangesInFirstNameOfUser() {
        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;
        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        insert contact;
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;
        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        insert user;
        Test.startTest();
        Contact contactBeforeUpdate = [SELECT Id,LastName FROM Contact WHERE LastName = 'lastTest' LIMIT 1];
        contact.FirstName = 'NewFirstName';
        update contactBeforeUpdate;
        Test.stopTest() ;
        Contact contactAfterUpdate = [SELECT Id,FirstName FROM Contact WHERE Id = :contact.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, FirstName FROM User WHERE ContactId = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.FirstName, userAfterUpdate.FirstName);
    }

    @IsTest
    private static void phoneChangeOnContact_ExpectPhoneChangesOnUser() {
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;
        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;
        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        contact.Phone = '6897897787';
        insert contact;
        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        insert user;
        Test.startTest();
        Contact contactBeforeUpdate = [SELECT Id,Phone FROM Contact WHERE Id = :contact.Id LIMIT 1];
        contactBeforeUpdate.Phone = '88888888888';
        update contactBeforeUpdate;
        Test.stopTest();
        Contact contactAfterUpdate = [SELECT Id,Phone FROM Contact WHERE Id = :contact.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, Phone FROM User WHERE ContactId = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Phone, userAfterUpdate.Phone);
    }


    @IsTest
    private static void contactEmailFieldChanges_ExpectEmailChangesOnUse() {
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;
        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;
        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        insert contact;
        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        insert user;
        Test.startTest();
        Contact contactBeforeUpdate = [SELECT Id,Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        contactBeforeUpdate.Email = TEST_ASSISTANT_EMAIL;
        update contactBeforeUpdate;
        Test.stopTest();
        Contact contactAfterUpdate = [SELECT Id,Email FROM Contact WHERE Id = :contactBeforeUpdate.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, Email FROM User WHERE ContactId = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, userAfterUpdate.Email);
    }

    @IsTest
    private static void changeEmailOnContact_ExpectChangesInUsernameofUser() {
        Id communityProfileId = [SELECT Id,Name FROM Profile WHERE Name = 'Fonteva Customer Community Login'].Id;
        Account account = new Account(Name = 'TestHouseHoldAccount');
        insert account;
        Contact contact = new Contact(LastName = 'lastTest', FirstName = 'firstTest', Email = TEST_PERSONAL_EMAIL, MailingCountry = 'United States');
        contact.AccountId = account.Id;
        insert contact;
        User user = FS_ContactsRuleTest.createTestUser(communityProfileId, 'firstTest', 'lastTest');
        user.ContactId = contact.Id;
        user.Email = TEST_PERSONAL_EMAIL;
        user.Username = TEST_PERSONAL_EMAIL;
        insert user;
        Test.startTest();
        Contact contactBeforeUpdate = [SELECT Id,Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        contactBeforeUpdate.Email = TEST_ASSISTANT_EMAIL;
        update contactBeforeUpdate;
        Test.stopTest() ;
        Contact contactAfterUpdate = [SELECT Id,Email FROM Contact WHERE Id = :contactBeforeUpdate.Id LIMIT 1];
        User userAfterUpdate = [SELECT Id, Email,Username FROM User WHERE ContactId = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, userAfterUpdate.Username);
    }


    @IsTest
    private static void changingPreferredEmailToPersonal_ExpectEmailEqualsPersonal() {
        Contact contact = [SELECT Id FROM Contact WHERE LastName = :TEST_LAST_NAME LIMIT 1];
        contact.OrderApi__Assistant_Email_Opt_Out__c = true;
        contact.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.PERSONAL_TYPE;
        contact.OrderApi__Personal_Email__c = TEST_PERSONAL_EMAIL;
        update contact;
        Contact contactAfterUpdate = [SELECT Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, TEST_PERSONAL_EMAIL);
        System.assertEquals(contactAfterUpdate.Email, TEST_PERSONAL_EMAIL);

    }

    @IsTest
    private static void changingPreferredEmailToOther_ExpectEmailEqualsOther() {
        Contact contact = [SELECT Id FROM Contact WHERE LastName = :TEST_LAST_NAME LIMIT 1];
        contact.OrderApi__Work_Email_Opt_Out__c = true;
        contact.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.OTHER_TYPE;
        contact.OrderApi__Other_Email__c = TEST_OTHER_EMAIL;
        update contact;
        Contact contactAfterUpdate = [SELECT Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, TEST_OTHER_EMAIL);
        System.assertEquals(contactAfterUpdate.Email, TEST_OTHER_EMAIL);

    }

    @IsTest
    private static void changingPreferredEmailToAssistant_ExpectEmailEqualsAssistant() {
        Contact contact = [SELECT Id FROM Contact WHERE LastName = :TEST_LAST_NAME LIMIT 1];
        contact.OrderApi__Other_Email_Opt_Out__c = true;
        contact.OrderApi__Preferred_Email_Type__c = FS_ContactsRule.ASSISTANT_TYPE;
        contact.OrderApi__Assistant_Email__c = TEST_ASSISTANT_EMAIL;
        update contact;
        Contact contactAfterUpdate = [SELECT Email FROM Contact WHERE Id = :contact.Id LIMIT 1];
        System.assertEquals(contactAfterUpdate.Email, TEST_ASSISTANT_EMAIL);
        System.assertEquals(contactAfterUpdate.Email, TEST_ASSISTANT_EMAIL);
    }

    public static User createTestUser(Id profId, String fName, String lName) {
        String orgId = UserInfo.getOrganizationId();
        String dateString =
                String.valueOf(Datetime.now()).replace(' ', '').replace(':', '').replace('-', '');
        Integer randomInt = Integer.valueOf(Math.rint(Math.random() * 1000000));
        String uniqueName = orgId + dateString + randomInt;
        User tuser = new User(FirstName = fName,
                LastName = lName,
                Email = uniqueName + '@test' + orgId + '.org',
                Username = uniqueName + '@test' + orgId + '.org',
                EmailEncodingKey = 'ISO-8859-1',
                Alias = uniqueName.substring(18, 23),
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                LanguageLocaleKey = 'en_US',
                ProfileId = profId);
        return tuser;
    }

    //  Util methods to create test data.
    private static Contact createContact(String lName, String emailId) {
        Contact oContact = new Contact();
        oContact.FirstName = 'MyFirstName';
        oContact.LastName = lName;
        oContact.Email = emailId;
        oContact.MailingCountry = 'United States';
        return oContact;
    }

    private static OrderApi__Item__c createItem(String name, Id oItemClassId){
        OrderApi__Item__c oItem = new OrderApi__Item__c();
        oItem.Name = name;
        oItem.OrderApi__Item_Class__c = oItemClassId;
        return oItem;
    }

    private static OrderApi__Item_Class__c createItemClass(String name){
        OrderApi__Item_Class__c oItemClass = new OrderApi__Item_Class__c ();
        oItemClass.Name = name;
        return oItemClass;
    }

    private static Account createAccount(String name){
        Account acc = new Account();
        acc.Name = name;
        return acc;
    }

    private static OrderApi__Subscription_Plan__c createSubsPlan(String name){
        OrderApi__Subscription_Plan__c oSubsPlan = new OrderApi__Subscription_Plan__c();
        oSubsPlan.Name= name;
        return oSubsPlan;
    }

    private static OrderApi__Sales_Order__c createSalesOrder(Id oContact, Id oAccount,String postingEntity, String status){
        OrderApi__Sales_Order__c oSalesOrder = new OrderApi__Sales_Order__c();
        oSalesOrder.OrderApi__Contact__c = oContact;
        oSalesOrder.OrderApi__Account__c = oAccount;
        oSalesOrder.OrderApi__Entity__c = 'Account';
        oSalesOrder.OrderApi__Posting_Entity__c = postingEntity; //Receipt
        if (status=='Open') {
            oSalesOrder.OrderApi__Is_Closed__c = false; //Open
        }
        return oSalesOrder;
    }

    private static OrderApi__Sales_Order_Line__c createSalesOrderLine(Id oItem, Id oSalesOrder){
        OrderApi__Sales_Order_Line__c salesOrderLineObj = new OrderApi__Sales_Order_Line__c();
        salesOrderLineObj.OrderApi__Item__c  = oItem;
        salesOrderLineObj.OrderApi__Sales_Order__c = oSalesOrder;
        return salesOrderLineObj;
    }

    private static OrderApi__Subscription__c createSubscription(Id oItem, Id oSubsPlan, Id a, Id c, Id oSalesOrderLine){
        OrderApi__Subscription__c oSubscription = new OrderApi__Subscription__c();
        oSubscription.OrderApi__Subscription_Plan__c = oSubsPlan;
        oSubscription.OrderApi__Account__c = a;
        oSubscription.OrderApi__Contact__c = c;
        oSubscription.OrderApi__Item__c  = oItem; //'Basic Operator Membership'; // create legacy code
        oSubscription.OrderApi__Current_Term_End_Date__c = System.today()+30;
        oSubscription.OrderApi__Current_Term_Start_Date__c =   System.today()-5;
        
        oSubscription.OrderApi__Status__c = 'Active';       
        oSubscription.OrderApi__Is_Active__c = true;
        oSubscription.OrderApi__Sales_Order_Line__c = oSalesOrderLine;
        return oSubscription;
    }
}