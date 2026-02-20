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
 * @description Test class for FS_SSOApexPlugin
 */
@IsTest
private class FS_SSOApexPluginTest {
    @TestSetup
    private static void setup() {
        Account a = new Account(Name = 'Test Account');
        insert a;
        Contact c = new Contact(
                FirstName = 'Test',
                LastName = 'Contact',
                AccountId = a.Id,
                Email = 'fsemailupdatetest@example.com'
        );
        insert c;
        Id prfId = [SELECT Id, ProfileId FROM PermissionSet WHERE IsOwnedByProfile = TRUE AND IsCustom = TRUE AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1].ProfileId;
        User u = new User(
                Username='fsemailupdatetest@example.com',
                Email='fsemailupdatetest@example.com',
                LastName='test',
                Alias='test',
                CommunityNickname='test12341234',
                TimeZoneSidKey='America/Los_Angeles',
                LanguageLocaleKey='en_US',
                LocaleSidKey='en_US',
                EmailEncodingKey='UTF-8',
                ProfileId = prfId,
                ContactId=c.Id);
        insert u;
    }

    @IsTest
    private static void testCustomAttributes() {
        Map<String, String> mapping = new Map<String, String>();
        Map<String, String> respMapping = new Map<String, String>();
        Test.startTest();
        FS_SSOApexPlugin plugin = new FS_SSOApexPlugin();
        plugin.valueToLabelMapping.put('Contact.FirstName', 'firstName');
        plugin.valueToLabelMapping.put('Contact.LastName', 'lastName');
        plugin.valueToLabelMapping.put('Contact.Account.Name', 'accountName');
        plugin.valueToLabelMapping.put('Username', 'username');
        User u = [SELECT Id FROM User WHERE Username = 'fsemailupdatetest@example.com' LIMIT 1];
        respMapping = plugin.customAttributes(u.Id, getFakeId(ConnectedApplication.SObjectType), mapping, null);
        Test.stopTest();
        System.assertEquals('Test', respMapping.get('firstName'));
        System.assertEquals('Test Account', respMapping.get('accountName'));
    }

    private static String getFakeId(Schema.SObjectType sot) {
        Integer temp = 1;
        String result = String.valueOf(temp++);
        return sot.getDescribe().getKeyPrefix() + '0'.repeat(12 - result.length()) + result;
    }
}