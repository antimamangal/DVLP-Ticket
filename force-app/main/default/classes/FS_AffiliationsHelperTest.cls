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
private class FS_AffiliationsHelperTest {

    @IsTest
    private static void affiliationsTestInsert(){
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        insert con;

        Account acc1 = new Account(Name = 'Account1');
        insert acc1;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c newAffiliation = new FS_Affiliation__c();
        newAffiliation.FS_Start_Date__c = System.today();
        newAffiliation.FS_End_Date__c = null;
        newAffiliation.FS_Child_Contact__c =  con.Id;
        newAffiliation.FS_Parent_Account__c = acc1.Id;
        newAffiliation.FS_Is_Primary_Contact__c = true;
        newAffiliation.FS_Is_Primary_Account__c = true;
        newAffiliation.FS_Status__c = 'Active';
        newAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(newAffiliation);
        insert newAffiliation;
        FS_AffiliationsHelper.setMetadataValues(true, false, null, true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);
    }


    @IsTest
    private static void affiliationsTestInsert3(){
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        insert con;

        Account acc1 = new Account(Name = 'Account1');
        insert acc1;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c newAffiliation = new FS_Affiliation__c();
        newAffiliation.FS_Start_Date__c = System.today();
        newAffiliation.FS_End_Date__c = null;
        newAffiliation.FS_Child_Contact__c =  con.Id;
        newAffiliation.FS_Parent_Account__c = acc1.Id;
        //newAffiliation.FS_Relationship__c = 'Employee';
        newAffiliation.FS_Is_Primary_Contact__c = false;
        newAffiliation.FS_Is_Primary_Account__c = false;
        newAffiliation.FS_Status__c = 'Active';
        newAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(newAffiliation);
        insert newAffiliation;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , accHH.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , null);
    }

    @IsTest
    private static void affiliationsTestInsert4(){
        Test.startTest();
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        List<Contact> contacts = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contacts.add(con);

        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH.Id;
        contacts.add(con2);
        insert contacts;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        insert affiliation1;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation2 = new FS_Affiliation__c();
        affiliation2.FS_Start_Date__c = System.today();
        affiliation2.FS_End_Date__c = null;
        affiliation2.FS_Child_Contact__c =  con.Id;
        affiliation2.FS_Parent_Account__c = acc2.Id;
        affiliation2.FS_Is_Primary_Contact__c = true;
        affiliation2.FS_Is_Primary_Account__c = true;
        affiliation2.FS_Status__c = 'Active';
        affiliation2.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation2);
        insert affiliation2;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc2.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        List<FS_Affiliation__c> affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c, FS_Is_Primary_Account__c, FS_Is_Default__c
                                                FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
                                                    AND FS_Child_Contact__c = :con.Id];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assertEquals(false, affiliations[0].FS_Is_Primary_Account__c);
        System.assertEquals(true, affiliations[0].FS_Is_Default__c);

        records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation3 = new FS_Affiliation__c();
        affiliation3.FS_Start_Date__c = System.today();
        affiliation3.FS_End_Date__c = null;
        affiliation3.FS_Child_Contact__c =  con2.Id;
        affiliation3.FS_Parent_Account__c = acc2.Id;
        affiliation3.FS_Is_Primary_Contact__c = true;
        affiliation3.FS_Is_Primary_Account__c = true;
        affiliation3.FS_Status__c = 'Active';
        affiliation3.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation3);
        insert affiliation3;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc2.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con2.Id);

        affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Account__c, FS_Child_Contact__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc2.Id
                                                AND FS_Child_Contact__c = :con.Id];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(2, affiliations.size());
        System.assertEquals(affiliations[0].FS_Parent_Account__c , acc2.Id);
        System.assertEquals(affiliations[0].FS_Child_Contact__c , con.Id);
        Test.stopTest();
    }

    @IsTest
    private static void affiliationsTestAccUpdate(){
        Test.startTest();
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        List<Contact> contacts = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contacts.add(con);

        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH.Id;
        contacts.add(con2);
        insert contacts;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        insert affiliation1;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);


        acc1.OrderApi__Primary_Contact__c = con.Id;
        Account accUpdate = new Account(Id =  acc1.Id, OrderApi__Primary_Contact__c = con2.Id);
        update accUpdate;
        FS_AffiliationsHelper.setMetadataValues(true, true, null,true, true);
        FS_AffiliationsHelper.updateOrInsertAffiliationWhenAccountUpdated(new List<Account>{accUpdate}, new Map<Id, Account>{acc1.Id => acc1});


        List<FS_Affiliation__c> affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c, FS_Is_Default__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
         AND FS_Child_Contact__c = :con.Id];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assertEquals(false, affiliations[0].FS_Is_Primary_Contact__c);
        System.assertEquals(true, affiliations[0].FS_Is_Default__c);
        System.assertEquals(affiliations[0].FS_Parent_Account__c , acc1.Id);
        Test.stopTest();
    }

    @IsTest
    private static void affiliationsTestAccUpdate2(){
        Test.startTest();
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        List<Contact> contacts = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contacts.add(con);

        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH.Id;
        contacts.add(con2);
        insert contacts;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;

        FS_Affiliation__c defaultAffiliation = new FS_Affiliation__c();
        defaultAffiliation.FS_Start_Date__c = System.today();
        defaultAffiliation.FS_End_Date__c = null;
        defaultAffiliation.FS_Child_Contact__c =  con2.Id;
        defaultAffiliation.FS_Parent_Account__c = accHH.Id;
        defaultAffiliation.FS_Is_Primary_Contact__c = true;
        defaultAffiliation.FS_Is_Primary_Account__c = true;
        defaultAffiliation.FS_Status__c = 'Active';
        defaultAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        defaultAffiliation.FS_Is_Default__c = true;
        insert defaultAffiliation;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        FS_Affiliation__c affiliation2 = new FS_Affiliation__c();
        affiliation2.FS_Start_Date__c = System.today();
        affiliation2.FS_End_Date__c = null;
        affiliation2.FS_Child_Contact__c =  con2.Id;
        affiliation2.FS_Parent_Account__c = acc1.Id;
        affiliation2.FS_Is_Primary_Contact__c = false;
        affiliation2.FS_Is_Primary_Account__c = false;
        affiliation2.FS_Status__c = 'Active';
        affiliation2.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation2);
        insert records;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);


        acc1.OrderApi__Primary_Contact__c = con.Id;
        Account accUpdate = new Account(Id =  acc1.Id, OrderApi__Primary_Contact__c = con2.Id);
        update accUpdate;
        FS_AffiliationsHelper.setMetadataValues(true, true, null,true, true);
        FS_AffiliationsHelper.updateOrInsertAffiliationWhenAccountUpdated(new List<Account>{accUpdate}, new Map<Id, Account>{acc1.Id => acc1});


        List<FS_Affiliation__c> affiliations = [SELECT Id, FS_Is_Primary_Contact__c, FS_End_Date__c, FS_Is_Default__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con.Id];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assertEquals(true, affiliations[0].FS_Is_Default__c);
        System.assertEquals(false, affiliations[0].FS_Is_Primary_Contact__c);

        affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c,FS_Child_Contact__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con2.Id AND FS_End_Date__c = TODAY];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());

        affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c,FS_Child_Contact__c  FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con2.Id AND FS_Start_Date__c = TODAY  AND FS_End_Date__c = NULL];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assert(affiliations[0].FS_Is_Primary_Contact__c);
        Test.stopTest();
    }

    @IsTest
    private static void affiliationsTestConUpdate(){
        Test.startTest();
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        List<Contact> contacts = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contacts.add(con);

        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH.Id;
        contacts.add(con2);
        insert contacts;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        insert affiliation1;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);


        con.AccountId = acc1.Id;
        Contact conUpdate = new Contact(Id = con.Id, AccountId = acc2.Id);
        update conUpdate;
        FS_AffiliationsHelper.setMetadataValues(true, true, null,true, true);
        FS_AffiliationsHelper.updateOrInsertAffiliationWhenContactUpdated(new List<Contact>{conUpdate}, new Map<Id, Contact>{con.Id => con});


        List<FS_Affiliation__c> affiliations = [SELECT Id, FS_Is_Primary_Account__c,FS_Is_Default__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con.Id ];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assertEquals(false, affiliations[0].FS_Is_Primary_Account__c);
        System.assertEquals(true, affiliations[0].FS_Is_Default__c);

        affiliations = [SELECT Id, FS_Is_Primary_Account__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc2.Id
        AND FS_Child_Contact__c = :con.Id AND FS_Start_Date__c = TODAY];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());

        Test.stopTest();
    }


    @IsTest
    private static void affiliationsTestConUpdate2(){
        Test.startTest();
        Account accHH = new Account(Name = 'LName FName Household');
        insert accHH;
        List<Contact> contacts = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contacts.add(con);

        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH.Id;
        contacts.add(con2);
        insert contacts;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        FS_Affiliation__c affiliation2 = new FS_Affiliation__c();
        affiliation2.FS_Start_Date__c = System.today();
        affiliation2.FS_End_Date__c = null;
        affiliation2.FS_Child_Contact__c =  con.Id;
        affiliation2.FS_Parent_Account__c = acc2.Id;
        affiliation2.FS_Is_Primary_Contact__c = false;
        affiliation2.FS_Is_Primary_Account__c = false;
        affiliation2.FS_Status__c = 'Active';
        affiliation2.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation2);
        insert records;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        con.AccountId = acc1.Id;
        Contact conUpdate = new Contact(Id = con.Id, AccountId = acc2.Id);
        update conUpdate;
        FS_AffiliationsHelper.setMetadataValues(true, true, null,true, true);
        FS_AffiliationsHelper.updateOrInsertAffiliationWhenContactUpdated(new List<Contact>{conUpdate}, new Map<Id, Contact>{con.Id => con});

        List<FS_Affiliation__c> affiliations = [SELECT Id, FS_Is_Primary_Account__c, FS_Is_Default__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con.Id];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        System.assertEquals(true, affiliations[0].FS_Is_Default__c);
        System.assertEquals(false, affiliations[0].FS_Is_Primary_Account__c);

        affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c,FS_Child_Contact__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc2.Id
        AND FS_Child_Contact__c = :con.Id AND FS_End_Date__c = TODAY];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());

        affiliations = [SELECT Id,  FS_Parent_Account__c, FS_Is_Primary_Contact__c,FS_Child_Contact__c  FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc2.Id
        AND FS_Child_Contact__c = :con.Id AND FS_Start_Date__c = TODAY  AND FS_End_Date__c = NULL];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());
        Test.stopTest();
    }

    @IsTest
    private static void affiliationsTestUpdateExpectConUpdatedToDefaultAcc(){
        Test.startTest();
        Account accHH = new Account(Name = 'FName LName Household');
        insert accHH;
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        insert con;
        FS_Affiliation__c defaultAffiliation = new FS_Affiliation__c();
        defaultAffiliation.FS_Start_Date__c = System.today();
        defaultAffiliation.FS_End_Date__c = null;
        defaultAffiliation.FS_Child_Contact__c =  con.Id;
        defaultAffiliation.FS_Parent_Account__c = accHH.Id;
        defaultAffiliation.FS_Status__c = 'Active';
        defaultAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        defaultAffiliation.FS_Is_Default__c = true;
        insert defaultAffiliation;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        insert records;

        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        affiliation1.FS_End_Date__c = System.today();
        affiliation1.FS_Status__c = 'Past';
        FS_AffiliationsHelper.updateContactOrAccountWhenAffiliationUpdated(records, null);
        update records;

        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , accHH.Id);

        List<Account> accListRes = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id = :acc1.Id];
        System.assertNotEquals(accListRes, null);
        System.assertEquals(1, accListRes.size());
        System.assertEquals(accListRes[0].OrderApi__Primary_Contact__c , null);
        Test.stopTest();
    }

    @IsTest
    private static void affiliationsTestUpdateExpectConUpdatedBucketAcc(){
        Test.startTest();
        Account accHH = new Account(Name = 'FName LName Household');
        insert accHH;
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        insert con;

        List<Account> accList = new List<Account>();
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        Account bucketAcc = new Account(Name = 'BucketAccount');
        accList.add(bucketAcc);
        insert accList;

        FS_Affiliation__c defaultAffiliation = new FS_Affiliation__c();
        defaultAffiliation.FS_Start_Date__c = System.today();
        defaultAffiliation.FS_End_Date__c = null;
        defaultAffiliation.FS_Child_Contact__c =  con.Id;
        defaultAffiliation.FS_Parent_Account__c = accHH.Id;
        defaultAffiliation.FS_Status__c = 'Active';
        defaultAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        defaultAffiliation.FS_Is_Default__c = true;
        insert defaultAffiliation;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);
        insert records;

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        affiliation1.FS_End_Date__c = System.today();
        affiliation1.FS_Status__c = 'Past';
        FS_AffiliationsHelper.updateContactOrAccountWhenAffiliationUpdated(records, null);
        update records;

        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , bucketAcc.Id);

        List<Account> accListRes = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id = :acc1.Id];
        System.assertNotEquals(accListRes, null);
        System.assertEquals(1, accListRes.size());
        System.assertEquals(accListRes[0].OrderApi__Primary_Contact__c , null);
        Test.stopTest();
    }
}