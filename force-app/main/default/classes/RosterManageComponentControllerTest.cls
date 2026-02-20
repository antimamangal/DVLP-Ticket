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
public with sharing class RosterManageComponentControllerTest {

    private static testMethod void testManageRoster(){

        Roster_Setting__c rs = new Roster_Setting__c();

        rs.Object_to_Display__c = 'Contact';
        rs.Where_Query__c = 'AccountId = usrObj.AccountId';
        rs.Fields_Settings__c = '{"fields":[{"header":"Last Name","api":"LastName","editable":true},{"header":"First Name","api":"FirstName","editable":true}]}';

        insert rs;

        Roster_Management__c rm = new Roster_Management__c();
        rm.Account_Field_Set__c = 'testFieldSet';
        rm.Flow_To_Use__c  = 'flowToUse';
        rm.Default_Roster_Setting__c = rs.Id;
        rm.Record_Where_Query__c = 'Name = :usrObj.Contact.Name AND AnnualRevenue = :usrObj.Account.AnnualRevenue AND IsDeleted != :usrObj.IsActive';
        rm.Parent_Object__c = 'Account';

        insert rm;

        Roster_Management__c rm1 = new Roster_Management__c();
        rm1.Default_Roster_Setting__c = rs.Id;
        rm1.Account_Field_Set__c = 'testFieldSet';
        rm1.Parent_Object__c = 'Account';

        insert rm1;


        Account a = new Account(Name = 'testAccount', AnnualRevenue = 10);
        insert a;

        Contact c = new Contact(FirstName = 'testFirst', LastName = 'testLast', AccountId = a.Id);
        insert c;

        User u = new User();
        u.ContactId = c.Id;

        u.Alias = 'test123';
        u.Email = 'test123@noemail.com';
        u.FirstName = 'test';
        u.LastName = 'testLast';
        u.Username = 'test123@noemail.com';
        u.CommunityNickname = 'testtest';
        u.TimeZoneSidKey = 'America/New_York';
        u.LocaleSidKey = 'en_US';
        u.EmailEncodingKey = 'UTF-8';
        u.LanguageLocaleKey = 'en_US';

        // see https://salesforce.stackexchange.com/questions/38447/determine-custom-profile
        PermissionSet customPermissionSet = [SELECT Id, ProfileId, Profile.Name
        FROM PermissionSet
        WHERE IsOwnedByProfile = TRUE
        AND IsCustom = TRUE
        AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1];

        u.ProfileId = customPermissionSet.ProfileId;

        u.IsActive = true;

        insert u;

        System.runAs(u) {

            List<String> testList = new List<String>();
            testList.add('Phone');

            RosterManageComponentController.ReturnObjectWrapper testWrapper = RosterManageComponentController.getParentObjects(rm.Id);
            System.assertEquals(testWrapper.fieldAPIList, testList);

            String roster = RosterManageComponentController.getRosterSettingFromFlow(rm1.Id, a.Id);
            System.assertEquals(roster, (String)rs.Id);

            try{
                RosterManageComponentController.getRosterSettingFromFlow(rm.Id, a.Id);
            } catch(Exception e) {
                System.assertEquals(e.getTypeName(), 'System.TypeException');
            }

            try{
                RosterManageComponentController.getParentObjects(rm1.Id);
            } catch(Exception e) {
                System.assertEquals(e.getTypeName(), 'System.AuraHandledException');
            }

        }

    }
}