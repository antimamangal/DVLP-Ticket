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
public without sharing class FS_FieldSetComponentControllerTest {
    private static final String NETWORK_ID_STRING = '0DB4P000000kz6oWAA'; //NOPMD

    @TestSetup
    private static void setup() {

        PermissionSet customPermissionSet = (PermissionSet) [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                WITH SECURITY_ENFORCED
                LIMIT 1
        ];

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')) {
            ObjectPermissions op = [SELECT Id,ParentId,PermissionsCreate,PermissionsRead,PermissionsViewAllRecords FROM ObjectPermissions WHERE ParentId = :customPermissionSet.Id AND SobjectType = 'LTE__Site__c'];
            op.PermissionsRead = true;
            op.PermissionsViewAllRecords = true;

            try {
                update op; //NOPMD
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, e.getMessage());
            }
        }
    }

    @IsTest
    public static void testGetProfilePageCSV() {

        PermissionSet customPermissionSet = (PermissionSet) [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                WITH SECURITY_ENFORCED
                LIMIT 1
        ];


        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact c = new Contact(
                FirstName = 'fname',
                LastName = 'lname',
                Email = 'email@example.com',
                AccountId = acc.Id
        );
        insert c;

        User usc = createTestUser(customPermissionSet.ProfileId, 'Tester', 'test');

        usc.ContactId = c.Id;
        usc.Username = c.Email;
        insert usc;

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')) {

            SObject site = Schema.getGlobalDescribe().get('PagesApi__Site__c').newSObject();
            site.put('Name', 'FON - Lightning Member Portal');
            site.put('PagesApi__Community_Network_ID__c', NETWORK_ID_STRING);
            site.put('PagesApi__Community_Network_Name__c', 'Lightning Member Portal');
            insert site;

            NetworkMember commNetworkMember = [
                    SELECT NetworkId, MemberId
                    FROM NetworkMember
                    WHERE MemberId = :usc.Id
                    ORDER BY CreatedDate
                    LIMIT 1
            ];

            String profileContactFieldsetCSV = 'FS_Contact_Information';
            String instructionText = '<p>this is some instruction text</p>';

            SObject ltes = Schema.getGlobalDescribe().get('LTE__Site__c').newSObject();
            ltes.put('Name', 'FON - Lightning Member Community');
            ltes.put('LTE__Profile_Contact_Fieldset_CSV__c', profileContactFieldsetCSV);
            ltes.put('LTE__My_Info_Instructions__c', instructionText);
            ltes.put('LTE__Community_ID__c', commNetworkMember.NetworkId);
            insert ltes;

            FS_FieldSetComponentController.testNetworkId = commNetworkMember.NetworkId;
            System.runAs(usc) {
                System.assertEquals(false, FS_FieldSetComponentController.getCommunitySite().isBaseOrg);
            }
        } else {
            System.runAs(usc) {
                System.assertEquals(true, FS_FieldSetComponentController.getCommunitySite().isBaseOrg);
            }
        }
    }

    @IsTest
    private static void getUserId_ExpectCorrectContactId() {
        String email = 'testingusr@example.com';

        Account acc = new Account(Name = 'User Account');
        insert acc;

        if (Schema.SObjectType.Contact.fields.getMap().containsKey('OrderApi__Preferred_Email__c')) {
            Contact conToInsert = new Contact(
                    AccountId = acc.Id,
                    FirstName = 'Tester',
                    LastName = 'User',
                    Email = email
            );

            if (conToInsert.get('OrderApi__Preferred_Email_Type__c') != null) {
                conToInsert.put('OrderApi__Preferred_Email_Type__c', 'Other');
                conToInsert.put('OrderApi__Other_Email__c', email);
            }
            insert conToInsert;

            PermissionSet customPermissionSet = [
                    SELECT Id, ProfileId, Profile.Name
                    FROM PermissionSet
                    WHERE IsOwnedByProfile = TRUE
                    AND IsCustom = TRUE
                    AND Profile.UserLicense.Name = 'Customer Community Login'
                    LIMIT 1
            ];

            User us = createTestUser(customPermissionSet.ProfileId, 'Tester', 'test');

            us.ContactId = conToInsert.Id;
            us.Username = conToInsert.Email;
            insert us;

            System.runAs(us) {
                System.assert(FS_FieldSetComponentController.getContactId() == us.ContactId);
            }
        } else {
            Contact conToInsert = new Contact(
                    AccountId = acc.Id,
                    FirstName = 'Tester',
                    LastName = 'User',
                    Email = email
            );

            Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];

            User us = createTestUser(p.Id, 'Tester', 'test');

            us.ContactId = conToInsert.Id;
            us.Username = conToInsert.Email;
            insert us;

            System.runAs(us) {
                System.assert(FS_FieldSetComponentController.getContactId() == us.ContactId);
            }
        }
    }

    private static User createTestUser(Id profId, String fName, String lName) {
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
}