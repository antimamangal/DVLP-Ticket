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
private class SimpleSOQLQueryBuilderRosterTest {
    @testSetup static void testSetup() {
        Account tempAccount1 = new Account(
                Name = 'Test Account'
        );
        insert tempAccount1;

        Contact tempContact1 = new Contact(
                AccountId = tempAccount1.Id,
                LastName = 'Test Contact Last Name'
        );
        insert tempContact1;
    }

    private static final String CONTACT_CUSTOM_SETTING = 'TEST-Contact-123$%sdfH';
    private static final String ACCOUNT_CUSTOM_SETTING = 'TEST-Account-123$%sdfH';

    @isTest
    public static void testSimpleSelect() {
        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'janedoetest@fusionspan.com'));
        contacts.add(new Contact(FirstName = 'John', LastName = 'Smith', Email = 'johnsmithtest@fusionspan.com'));
        contacts.add(new Contact(FirstName = 'Mike', LastName = 'Arley', Email = 'mikearleytest@fusionspan.com'));
        insert contacts;

        String jsonString = '{' +
                '"customSettingLabelName" : "' + CONTACT_CUSTOM_SETTING + '",' +
                '"selectFields" : ["Name", "Email"],' +
                '"whereFields" : [{"fieldAPIName":"LastName", "operation":"=", "value" : "Doe"}]' +
                ',"otherSettings" : {"key1":"this is a test"}}';

        List<Contact> results = (List<Contact>) SimpleSOQLQueryBuilder.executeQueryStatic(jsonString);

        System.assert(results.size() == 1);
        System.assert(results.get(0).Name == 'Jane Doe');

    }

    @isTest
    public static void testSimpleSelectMultipleWheres() {
        Account a = new Account(Name='Test');
        insert a;
        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'janedoetest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'John', LastName = 'Smith', Email = 'johnsmithtest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'Mike', LastName = 'Arley', Email = 'mikearleytest@fusionspan.com', AccountId = a.Id));
        insert contacts;

        String jsonString = '{' +
                '"customSettingLabelName" : "' + CONTACT_CUSTOM_SETTING + '",' +
                '"selectFields" : ["Name", "Email", "Account.Name"],' +
                '"whereFields" : [{"fieldAPIName":"LastName", "operation":"=", "value" : "Doe"},' +
                '{"fieldAPIName":"FirstName", "operation":"=", "value" : "Jane", "prependWithAnd" : true},' +
                '{"fieldAPIName":"Account.Name", "operation":"=", "value" : "Test", "prependWithAnd" : true} ]' +
                '}';

        List<Contact> results = (List<Contact>) SimpleSOQLQueryBuilder.executeQueryStatic(jsonString);

        System.assert(results.size() == 1);
        System.assert(results.get(0).Name == 'Jane Doe');

    }

    @isTest
    public static void testSimpleSelectMultipleWheresNotLike() {
        Account a = new Account(Name='Test');
        insert a;
        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'janedoetest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'John', LastName = 'Smith', Email = 'johnsmithtest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'Mike', LastName = 'Arley', Email = 'mikearleytest@fusionspan.com', AccountId = a.Id));
        insert contacts;

        String jsonString = '{' +
                '"customSettingLabelName" : "' + CONTACT_CUSTOM_SETTING + '",' +
                '"selectFields" : ["Name", "Email", "Account.Name"],' +
                '"whereFields" : [{"fieldAPIName":"LastName", "operation":"=", "value" : "Doe"},' +
                '{"fieldAPIName":"FirstName", "operation":"NOT LIKE", "value" : "Jane1", "prependWithAnd" : true} ]' +
                '}';

        List<Contact> results = (List<Contact>) SimpleSOQLQueryBuilder.executeQueryStatic(jsonString);

        System.assert(results.size() == 1);
        System.assert(results.get(0).Name == 'Jane Doe');
    }

    @isTest
    public static void testSimpleSelectMultipleWheresIN() {
        Account a = new Account(Name='Test');
        insert a;
        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'janedoetest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'John', LastName = 'Smith', Email = 'johnsmithtest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'Mike', LastName = 'Arley', Email = 'mikearleytest@fusionspan.com', AccountId = a.Id));
        insert contacts;

        String jsonString ='{"customSettingLabelName" : "' + CONTACT_CUSTOM_SETTING +'", "selectFields": ' +
                '["Name", "Email", "Account.Name"], "whereFields" : [{"fieldAPIName":"AccountId", "operation":"IN", ' +
                '"innerWhereQuery" : {"selectFields":["Id"], "customSettingLabelName": "' + ACCOUNT_CUSTOM_SETTING + '"}}]}';

        List<Contact> results = (List<Contact>) SimpleSOQLQueryBuilder.executeQueryStatic(jsonString);

        System.assert(results.size() == 4);
        System.assert(results.get(0).Name == 'Test Contact Last Name');

    }

    @isTest
    public static void testSimpleSelectMultipleWheresNOTIN() {
        Account a = new Account(Name='Test');
        insert a;
        List<Contact> contacts = new List<Contact>();
        contacts.add(new Contact(FirstName = 'Jane', LastName = 'Doe', Email = 'janedoetest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'John', LastName = 'Smith', Email = 'johnsmithtest@fusionspan.com', AccountId = a.Id));
        contacts.add(new Contact(FirstName = 'Mike', LastName = 'Arley', Email = 'mikearleytest@fusionspan.com', AccountId = a.Id));
        insert contacts;

        String jsonString ='{"customSettingLabelName" : "' + CONTACT_CUSTOM_SETTING +'", "selectFields": ' +
                '["Name", "Email", "Account.Name"], "whereFields" : [{"fieldAPIName":"AccountId", "operation":"NOT IN", ' +
                '"innerWhereQuery" : {"selectFields":["Id"], "customSettingLabelName": "' + ACCOUNT_CUSTOM_SETTING + '"}}]}';

        List<Contact> results = (List<Contact>) SimpleSOQLQueryBuilder.executeQueryStatic(jsonString);

        System.assert(results.size() == 0);
    }
}