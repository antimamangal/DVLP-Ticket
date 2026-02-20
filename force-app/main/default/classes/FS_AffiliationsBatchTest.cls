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
private class FS_AffiliationsBatchTest {
    @IsTest
    private static void affiliationsTestUpdateExpectConUpdatedHouseHoldAcc(){
        Test.startTest();
        List<Account> accList = new List<Account>();
        Account accHH = new Account(Name = 'FName LName Household');
        accList.add(accHH);
        
        Account accHH2 = new Account(Name = 'FName2 LName2 Household');
        
        accList.add(accHH2);
        
        Account acc1 = new Account(Name = 'Account1');
        accList.add(acc1);
        
        Account acc2 = new Account(Name = 'Account2');
        accList.add(acc2);
        insert accList;
        List<Contact> contactsList = new List<Contact>();
        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        contactsList.add(con);
        
        Contact con2 =new Contact();
        con2.LastName = 'LName2';
        con2.FirstName = 'FName2';
        con2.AccountId = accHH2.Id;
        contactsList.add(con2);
        insert contactsList;
        
        List<FS_Affiliation__c> defaultAffiliationsList = new List<FS_Affiliation__c>();
        FS_Affiliation__c defaultAffiliation = new FS_Affiliation__c();
        defaultAffiliation.FS_Start_Date__c = System.today();
        defaultAffiliation.FS_End_Date__c = null;
        defaultAffiliation.FS_Child_Contact__c =  con.Id;
        defaultAffiliation.FS_Parent_Account__c = accHH.Id;
        defaultAffiliation.FS_Status__c = 'Active';
        defaultAffiliation.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        defaultAffiliation.FS_Is_Default__c = true;
        defaultAffiliationsList.add(defaultAffiliation);
        
        FS_Affiliation__c defaultAffiliation2 = new FS_Affiliation__c();
        defaultAffiliation2.FS_Start_Date__c = System.today();
        defaultAffiliation2.FS_End_Date__c = null;
        defaultAffiliation2.FS_Child_Contact__c =  con2.Id;
        defaultAffiliation2.FS_Parent_Account__c = accHH2.Id;
        defaultAffiliation2.FS_Status__c = 'Active';
        defaultAffiliation2.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        defaultAffiliation2.FS_Is_Default__c = true;
        defaultAffiliationsList.add(defaultAffiliation2);
        insert defaultAffiliationsList;
        
        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today() - 30;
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
        update records;
        
        FS_Affiliation__c affiliation2 = new FS_Affiliation__c();
        affiliation2.FS_Start_Date__c = System.today();
        affiliation2.FS_End_Date__c = null;
        affiliation2.FS_Child_Contact__c =  con2.Id;
        affiliation2.FS_Parent_Account__c = acc2.Id;
        affiliation2.FS_Is_Primary_Contact__c = true;
        affiliation2.FS_Is_Primary_Account__c = true;
        affiliation2.FS_Status__c = 'Future';
        affiliation2.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        insert affiliation2;
        
        Database.executeBatch(new FS_AffiliationsBatch(true));
        Test.stopTest();
        
        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        
        List<Account> accListRes = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id = :acc1.Id];
        System.assertNotEquals(accListRes, null);
        System.assertEquals(1, accListRes.size());
        System.assertEquals(accListRes[0].OrderApi__Primary_Contact__c , con.Id);
        
        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con2.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc2.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con2.Id);
    }
    @IsTest
    private static void affiliationsTestOnExpirationOfEndDateExpectToChangeStatusToPast(){
        Account accHH = new Account(Name = 'FName LName Household');
        insert accHH;

        Account accB = new Account(Name = 'FName LName Bucked');
        insert accB;

        Contact con =new Contact();
        con.LastName = 'LName';
        con.FirstName = 'FName';
        con.AccountId = accHH.Id;
        insert con;
        
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today()-265;
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = accHH.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.FS_Status__c = 'Active';
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        insert affiliation1;
        affiliation1.FS_End_Date__c= System.today()-3;
        update affiliation1;
        FS_AffiliationsHelper.setMetadataValues(true, false, accB.Id, true, true);
        Test.startTest();
        Database.executeBatch(new FS_AffiliationsBatch(true));
        Test.stopTest();
        FS_Affiliation__c aff=  [SELECT FS_Status__c FROM FS_Affiliation__c WHERE Id=:affiliation1.Id LIMIT 1];
        System.assertEquals(aff.FS_Status__c,'Past');

    }
}