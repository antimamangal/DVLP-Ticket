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
public with sharing class RosterComponentControllerTest {
    @IsTest
    private static  void testRosterWithOutSharing(){

        Account a = new Account(Name = 'testAccount');
        insert a;

        Contact c = new Contact(FirstName = 'testFirst', LastName = 'testLast', AccountId = a.Id, Birthdate = Date.newInstance(2016, 12, 9));
        insert c;

        Contact c1 = new Contact(FirstName = 'testEdit', LastName = 'testEditLast', AccountId = a.Id);
        insert c1;

        Roster_Setting__c rs = new Roster_Setting__c();
        rs.Object_to_Display__c = 'Contact';
        rs.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs.Where_Query__c = 'AccountId = :usrObj.Account.Id';
        rs.User_Edit_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs.Additional_Fields__c = 'AccountId = :usrObj.AccountId';
        rs.Generate_User__c = true;
        rs.Profile_of_Users__c = [SELECT Id, ProfileId, Profile.Name
                                    FROM PermissionSet
                                    WHERE IsOwnedByProfile = TRUE
                                    AND IsCustom = TRUE
                                    AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1][0].Profile.Name;
        insert rs;
        
        Roster_Setting__c rs1 = new Roster_Setting__c();
        rs1.Object_to_Display__c = 'Contact';
        rs1.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Last Name","api":"LastName","editable":true,"useType":"Display","required":true}]}';
        rs1.User_Edit_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs1.Where_Query__c = 'AccountId = \'' + a.Id + '\'';
        insert rs1;


        Roster_Setting__c rs3 = new Roster_Setting__c();
        rs3.Object_to_Display__c = 'Contact';
        rs3.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true}]}';
        insert rs3;


        Roster_Setting__c rs4 = new Roster_Setting__c();
        rs4.Object_to_Display__c = 'Contact';
        rs4.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs4.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs4.Where_Query__c = 'Birthdate = :usrObj.Contact.Birthdate';
        insert rs4;

        Roster_Setting__c rs5 = new Roster_Setting__c();
        rs5.Object_to_Display__c = 'Contact';
        rs5.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs5.User_View_Restriction_Query__c = 'ContactId = \'' + c1.Id +'\'';
        insert rs5;

        Roster_Setting__c rs6 = new Roster_Setting__c();
        rs6.Object_to_Display__c = 'Contact';
        rs6.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true}]}';
        insert rs6;

        rs.Object_to_Display__c = 'Contact';

        Roster_Setting__c rs8 = new Roster_Setting__c();
        rs8.Object_to_Display__c = 'Contact';
        rs8.Fields_Settings__c = '{"fields":[{"editable":false,"required":true,"header":"First Name","api":"FirstName","useType":"Display"},{"editable":false,"required":false,"header":"test","api":"AccountId","useType":"Display/Add","lookupDisplayField":"BillingStreet","lookupDisplayFieldTable":"Name","lookupFieldAPIs":"Name","lookupDelimiter":",","otherFieldsList":"[]"}]}';
        rs8.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs8.Where_Query__c = 'Birthdate = :usrObj.Contact.Birthdate';
        insert rs8;


        User u = new User();
        u.ContactId = c.Id;
        u.Alias = 'test123';
        u.Email = 'customerursui344@example.com';
        u.FirstName = 'test';
        u.LastName = 'testLast';
        u.Username = 'customerursui344@example.com';
        u.CommunityNickname = 'adminusr';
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


        User u1 = new User();

        u1.Alias = 'admin';
        u1.Email = 'adminusrweh2234@example.com';
        u1.FirstName = 'test1';
        u1.LastName = 'testLast1';
        u1.Username = 'adminusrweh2234@example.com';
        u1.TimeZoneSidKey = 'America/New_York';
        u1.LocaleSidKey = 'en_US';
        u1.EmailEncodingKey = 'UTF-8';
        u1.LanguageLocaleKey = 'en_US';

        Profile p1 = [SELECT Id, Name FROM Profile WHERE Name = 'System Administrator' LIMIT 1];

        u1.ProfileId = p1.Id;
        u1.IsActive = true;

        insert u1;


        System.runAs(u) {
            RosterUtilClass.RosterWrapper testWrapper = RosterComponentController.tableCreation(rs.Id, null, null);
            System.assertEquals(testWrapper.fieldAPIs[0], 'FirstName');
            System.assertEquals(testWrapper.fieldAPIs[1], 'Birthdate');
            System.assertEquals(testWrapper.canEdit, true);

            RosterUtilClass.RosterWrapper testWrapper1 = RosterComponentController.tableCreation(rs1.Id, null, null);
            System.assertEquals(testWrapper1.fieldSettings[0].header, 'First Name');

            try{
                RosterComponentController.tableCreation(rs3.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            try{
                RosterComponentController.tableCreation(rs5.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            try{
                RosterComponentController.tableCreation(rs6.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            System.assertEquals(RosterUtilClass.isNotVAD(u.Id), true);


            RosterUtilClass.RosterWrapper testWrapper4 = RosterComponentController.tableCreation(rs4.Id, null, null);
            System.assertEquals(testWrapper4.objectToDisplay, 'Contact');

            Map<String, String> insertMap = new Map<String, String>();

            String randomNum = String.valueOf(Integer.valueOf(Math.random()));

            insertMap.put('FirstName', randomNum + 'ejrhbrosterFName');
            insertMap.put('LastName',  randomNum + 'rqwjehosterLName');
            insertMap.put('Email', 'teswehrbqtemail+' + randomNum +'+@example.com');
            insertMap.put('Birthdate', '1995-08-08');

            randomNum = String.valueOf(Integer.valueOf(Math.random()));
            Map<String, String> editRecordMap = new Map<String, String>();
            editRecordMap.put('FirstName', randomNum + 'editFname');
            editRecordMap.put('LastName',  randomNum + 'editLName');
            editRecordMap.put('Email', 'editEmail+' + randomNum +'+@example.com');
            editRecordMap.put('Birthdate', '1991-10-08');

            try{
                RosterComponentController.editRecord(editRecordMap, c1.Id,rs.Id);
            } catch(Exception e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            try{
                RosterComponentController.deleteRecord(c1.Id,rs.Id);
            } catch(Exception e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            System.runAs(u1) {

                Map<String, String> additionalFieldsMap = new Map<String, String>();
                additionalFieldsMap.put('AccountId', a.Id);

                Boolean addedRecord = RosterComponentController.addRecord(insertMap, a.Id, additionalFieldsMap,rs.Id);

                System.assertEquals(addedRecord, true);

            }

            List<Object> addList = new List<Object>();
            addList.add((Object) insertMap);

            Map<String, Object> editMap = new Map<String, Object>();
            editMap.put(c1.Id, insertMap);
            Object editMapObject = (Object) editMap;

            List<String> deleteList = new List<String>();
            deleteList.add(c1.Id);

            try{
                RosterComponentController.submitAll(addList, deleteList, editMapObject, null,rs.Id);
            } catch(Exception e) {
                System.assertEquals(e.getTypeName(), 'System.DmlException');
            }

            RosterComponentController.tableCreation(rs8.Id, null, null);

        }

        System.assertEquals(RosterComponentController.deleteRecord(c1.Id,rs.Id), true);

    }

    @IsTest
    private static void testRosterForSpecialValues(){

        Account a = new Account(Name = 'testAccount');
        insert a;

        Contact c1 = new Contact(FirstName = 'testEdit', LastName = 'testEditLast', AccountId = a.Id);
        insert c1;

        Roster_Setting__c rs = new Roster_Setting__c();
        rs.Object_to_Display__c = 'Contact';
        rs.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5","specialValues":"here","numberOfOtherFields":"1","otherFieldsList":"[{\\"otherFieldAPI\\":\\"FirstName\\",\\"otherLabel\\":\\"Please Specify Relationship\\",\\"otherReplace\\":true,\\"otherHelpText\\":\\"\\"}]"},' +
                '{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5"},' +
                '{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5"},' +
                '{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5"},' +
                '{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5"},' +
                '{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5"},' +
                '{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true,"otherLabel":"Test","otherHelpText":"Test1","searchable":"Test3","otherReplace":"Test4","notChooseOne":"Test5","specialValues":"here","numberOfOtherFields":"1","otherFieldsList":"[{\\"otherFieldAPI\\":\\"LeadSource\\",\\"otherLabel\\":\\"Please Specify Relationship\\",\\"otherReplace\\":true,\\"otherHelpText\\":\\"\\"}]"},' +
                '{"editable":true,"required":true,"header":"Contact","api":"AccountId","useType":"Display/Add","helpText":"Type in the first 3 or 4 characters of the organization name. If found, it will appear in the list","specialValues":"Account.Name","lookupDisplayField":"OwnerId","lookupDisplayFieldTable":"OwnerId","lookupFieldAPIs":"Account.OwnerId","lookupWhereClauseAnd":"","lookupWhereClauseOr":"AccountId = \'Other\' ","lookupWhereFields":"AccountId","lookupDelimiter":"Here","numberOfOtherFields":"1","otherFieldsList":"[{\\"otherFieldAPI\\":\\"AccountId\\",\\"otherLabel\\":\\"Please Specify Entity\\",\\"otherReplace\\":true,\\"otherHelpText\\":\\"\\"},{\\"otherFieldAPI\\":\\"Account.Name\\",\\"otherLabel\\":\\"Commercial/Non-Commercial\\",\\"otherReplace\\":true,\\"otherHelpText\\":\\"\\"}]"}]}';
        rs.User_View_Restriction_Query__c = 'ContactId = \'' + c1.Id +'\'';
        rs.Where_Query__c = 'AccountId = :usrObj.Account.Id';
        rs.User_Edit_Restriction_Query__c = 'ContactId = \'' + c1.Id +'\'';
        rs.Additional_Fields__c = 'AccountId = :usrObj.AccountId';
        rs.FS_Sharing_Control__c = 'Without Sharing';
        insert rs;

        User u = new User();
        u.ContactId = c1.Id;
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
        PermissionSet customPermissionSet = [SELECT Id, ProfileId, Profile.Name
        FROM PermissionSet
        WHERE IsOwnedByProfile = TRUE
        AND IsCustom = TRUE
        AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1];
        u.ProfileId = customPermissionSet.ProfileId;
        u.IsActive = true;

        insert u;

        System.runAs(u) {
            RosterUtilClass.RosterWrapper testWrapper = RosterComponentController.tableCreation(rs.Id, null, null);
            System.assertEquals(testWrapper.fieldAPIs[0], 'FirstName');
            System.assertEquals(testWrapper.fieldAPIs[1], 'Birthdate');
            System.assertEquals(testWrapper.canEdit, true);
        }
    }
    @IsTest
    private static void testRosterWithSharing(){

        Account a = new Account(Name = 'testAccount');
        insert a;

        Contact c = new Contact(FirstName = 'testFirst', LastName = 'testLast', AccountId = a.Id, Birthdate = Date.newInstance(2016, 12, 9));
        insert c;

        Contact c1 = new Contact(FirstName = 'testEdit', LastName = 'testEditLast', AccountId = a.Id);
        insert c1;

        Contact c3 = new Contact(LastName = 'TestDelete',AccountId = a.Id);
        insert c3;

        Roster_Setting__c rs = new Roster_Setting__c();
        rs.Object_to_Display__c = 'Contact';
        rs.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs.Where_Query__c = 'AccountId = :usrObj.Account.Id';
        rs.User_Edit_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs.Additional_Fields__c = 'AccountId = :usrObj.AccountId';
        rs.FS_Sharing_Control__c='without sharing';
        insert rs;

        Roster_Setting__c rs1 = new Roster_Setting__c();
        rs1.Object_to_Display__c = 'Contact';
        rs1.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Last Name","api":"LastName","editable":true,"useType":"Display","required":true}]}';
        rs1.User_Edit_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs1.Where_Query__c = 'AccountId = \'' + a.Id + '\'';
        rs1.FS_Sharing_Control__c='without sharing';
        insert rs1;

        Roster_Setting__c rs3 = new Roster_Setting__c();
        rs3.Object_to_Display__c = 'Contact';
        rs3.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true}]}';
        rs3.FS_Sharing_Control__c='without sharing';
        insert rs3;

        Roster_Setting__c rs4 = new Roster_Setting__c();
        rs4.Object_to_Display__c = 'Contact';
        rs4.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs4.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs4.Where_Query__c = 'Birthdate = :usrObj.Contact.Birthdate';
        rs4.FS_Sharing_Control__c='without sharing';
        insert rs4;

        Roster_Setting__c rs5 = new Roster_Setting__c();
        rs5.Object_to_Display__c = 'Contact';
        rs5.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true},{"header":"Birthdate","api":"Birthdate","editable":true,"useType":"Display","required":true},{"header":"Account Name","api":"Account.Name","editable":true,"useType":"Display","required":true},{"header":"Email","api":"Email","editable":true,"useType":"Display","required":true},{"header":"Phone","api":"Phone","editable":true,"useType":"Display","required":true},{"header":"Account.AccountSource","api":"Account.AccountSource","editable":true,"useType":"Display","required":true},{"header":"LeadSource","api":"LeadSource","editable":true,"useType":"Display","required":true}]}';
        rs5.User_View_Restriction_Query__c = 'ContactId = \'' + c1.Id +'\'';
        rs5.FS_Sharing_Control__c='without sharing';
        insert rs5;

        Roster_Setting__c rs6 = new Roster_Setting__c();
        rs6.Object_to_Display__c = 'Contact';
        rs6.Fields_Settings__c = '{"fields":[{"header":"First Name","api":"FirstName","editable":true,"useType":"Display","required":true}]}';
        rs6.FS_Sharing_Control__c='without sharing';
        insert rs6;

        rs.Object_to_Display__c = 'Contact';

        Roster_Setting__c rs8 = new Roster_Setting__c();
        rs8.Object_to_Display__c = 'Contact';
        rs8.Fields_Settings__c = '{"fields":[{"editable":false,"required":true,"header":"First Name","api":"FirstName","useType":"Display"},{"editable":false,"required":false,"header":"test","api":"AccountId","useType":"Display/Add","lookupDisplayField":"BillingStreet","lookupDisplayFieldTable":"Name","lookupFieldAPIs":"Name","lookupDelimiter":",","otherFieldsList":"[]"}]}';
        rs8.User_View_Restriction_Query__c = 'ContactId = \'' + c.Id +'\'';
        rs8.Where_Query__c = 'Birthdate = :usrObj.Contact.Birthdate';
        rs8.FS_Sharing_Control__c='without sharing';
        insert rs8;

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

        // Profile p = [SELECT Id, Name FROM Profile WHERE Name = 'Customer Community Login User Clone' OR Name = 'Fonteva Customer Community Login User'];
        PermissionSet customPermissionSet = [SELECT Id, ProfileId, Profile.Name
        FROM PermissionSet
        WHERE IsOwnedByProfile = TRUE
        AND IsCustom = TRUE
        AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1];

        u.ProfileId = customPermissionSet.ProfileId;

        u.IsActive = true;

        insert u;

        User u1 = new User();

        u1.Alias = 'admin';
        u1.Email = 'testAdmin@noemail.com';
        u1.FirstName = 'test1';
        u1.LastName = 'testLast1';
        u1.Username = 'testAdmin@noemail.com';
        u1.TimeZoneSidKey = 'America/New_York';
        u1.LocaleSidKey = 'en_US';
        u1.EmailEncodingKey = 'UTF-8';
        u1.LanguageLocaleKey = 'en_US';


        Profile p1 = [SELECT Id, Name FROM Profile WHERE Name = 'System Administrator' LIMIT 1];

        u1.ProfileId = p1.Id;
        u1.IsActive = true;

        insert u1;

        Map<String, String> insertMap = new Map<String, String>();
        insertMap.put('FirstName', 'test');
        insertMap.put('LastName', 'testLast');
        insertMap.put('Email', 'testemail@noemail.com');
        insertMap.put('Birthdate', '1995-08-08');

        Boolean editRecord = RosterComponentController.editRecord(insertMap, c1.Id,rs8.Id);
        System.assertEquals(editRecord, true);
        Object editMapObject;
        List<Object> addList = new List<Object>();
        List<String> deleteList = new List<String>();

        System.runAs(u) {
            RosterUtilClass.RosterWrapper testWrapper = RosterComponentController.tableCreation(rs.Id, null, null);
            System.assertEquals(testWrapper.fieldAPIs[0], 'FirstName');
            System.assertEquals(testWrapper.fieldAPIs[1], 'Birthdate');
            System.assertEquals(testWrapper.canEdit, true);

            RosterUtilClass.RosterWrapper testWrapper1 = RosterComponentController.tableCreation(rs1.Id, null, null);
            System.assertEquals(testWrapper1.fieldSettings[0].header, 'First Name');

            try{
                RosterComponentController.tableCreation(rs3.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            try{
                RosterComponentController.tableCreation(rs5.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            try{
                RosterComponentController.tableCreation(rs6.Id, null, null);
            }catch(AuraHandledException e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            System.assertEquals(RosterUtilClass.isNotVAD(u.Id), true);


            RosterUtilClass.RosterWrapper testWrapper4 = RosterComponentController.tableCreation(rs4.Id, null, null);
            System.assertEquals(testWrapper4.objectToDisplay, 'Contact');



            try{
                RosterComponentController.deleteRecord(c1.Id,rs8.Id);
            } catch(Exception e) {
                System.assertEquals(e.getMessage(), 'Script-thrown exception');
            }

            System.runAs(u1) {

                Map<String, String> additionalFieldsMap = new Map<String, String>();
                additionalFieldsMap.put('AccountId', a.Id);

                Map<String, String> insertMap1 = new Map<String, String>();
                insertMap1.put('FirstName', 'test1');
                insertMap1.put('LastName', 'testLast1');
                insertMap1.put('Email', 'testemail1@noemail.com');
                insertMap1.put('Birthdate', '1995-12-08');

                Boolean addedRecord = RosterComponentController.addRecord(insertMap1,a.Id,additionalFieldsMap,rs8.Id);

                System.assertEquals(addedRecord, true);
            }
            addList.add((Object) insertMap);

            Map<String, Object> editMap = new Map<String, Object>();
            editMap.put(c1.Id, insertMap);
            editMapObject = (Object) editMap;
            deleteList.add(c1.Id);
            RosterComponentController.tableCreation(rs8.Id, null, null);
        }
        Map<String, String> insertMap2 = new Map<String, String>();
        insertMap2.put('FirstName', 'test3');
        insertMap2.put('LastName', 'testLast3');
        insertMap2.put('Email', 'testemail3@noemail.com');
        RosterComponentController.submitAll(addList, deleteList, editMapObject, insertMap2,rs8.Id);
        System.assertEquals(RosterComponentController.deleteRecord(c3.Id,rs8.Id), true);

    }

}