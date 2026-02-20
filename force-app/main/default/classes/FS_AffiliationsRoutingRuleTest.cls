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
private class FS_AffiliationsRoutingRuleTest {
    @TestSetup
    private static void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule= new Framework.RoutingRule();
        routingRule.apexClass = FS_AffiliationsRoutingRule.class.getName();
        routingRule.namespace = ' ';
        routingRule.isEnabled = true;
        routingRule.sObjectName = 'FS_Affiliation__c';
        routingRule.executionOrder = 20;
        rules.add(routingRule);
        Framework.Config.push(rules);
    }

    @IsTest
    private static void affiliationsTestInsertExpectConAndAccUpdated(){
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
        insert accList;

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);

        FS_Affiliations.Constructor affiliationsTestConstructor = new FS_Affiliations.Constructor();
        affiliationsTestConstructor.construct(new List<FS_Affiliation__c>{affiliation1});

        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsRoutingRule fsAffiliationsRoutingRule = new FS_AffiliationsRoutingRule(records);
        FS_AffiliationsRoutingRule.Constructor fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeInsert();
        insert records;
        fsAffiliationsRoutingRule.afterInsert();

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);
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
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);

        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsRoutingRule fsAffiliationsRoutingRule = new FS_AffiliationsRoutingRule(records);
        FS_AffiliationsRoutingRule.Constructor fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeInsert();
        insert records;
        fsAffiliationsRoutingRule.afterInsert();

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        Map<Id, FS_Affiliation__c> oldMap = new Map<Id, FS_Affiliation__c>([SELECT Id,FS_Start_Date__c,FS_End_Date__c, FS_Status__c, FS_Child_Contact__c, FS_Parent_Account__c,
                FS_Is_Primary_Contact__c, FS_Is_Primary_Account__c
        FROM FS_Affiliation__c WHERE Id = :affiliation1.Id]);
        affiliation1.FS_End_Date__c = System.today();
        update records;
        new FS_AffiliationsRoutingRule(records);
        fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeUpdate(oldMap);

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

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today();
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        FS_AffiliationsRoutingRule fsAffiliationsRoutingRule = new FS_AffiliationsRoutingRule(records);
        FS_AffiliationsRoutingRule.Constructor fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeInsert();
        insert records;
        fsAffiliationsRoutingRule.afterInsert();

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        Map<Id, FS_Affiliation__c> oldMap = new Map<Id, FS_Affiliation__c>([SELECT Id,FS_Start_Date__c,FS_End_Date__c, FS_Status__c, FS_Child_Contact__c, FS_Parent_Account__c,
                FS_Is_Primary_Contact__c, FS_Is_Primary_Account__c
        FROM FS_Affiliation__c WHERE Id = :affiliation1.Id]);
        affiliation1.FS_End_Date__c = System.today();
        update records;
        new FS_AffiliationsRoutingRule(records);
        fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeUpdate(oldMap);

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

    @IsTest
    private static void affiliationsTestUpdateFutureToActive(){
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

        List<FS_Affiliation__c> records = new List<FS_Affiliation__c>();
        FS_Affiliation__c affiliation1 = new FS_Affiliation__c();
        affiliation1.FS_Start_Date__c = System.today() + 20;
        affiliation1.FS_End_Date__c = null;
        affiliation1.FS_Child_Contact__c =  con.Id;
        affiliation1.FS_Parent_Account__c = acc1.Id;
        affiliation1.FS_Is_Primary_Contact__c = true;
        affiliation1.FS_Is_Primary_Account__c = true;
        affiliation1.RecordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        records.add(affiliation1);

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        FS_AffiliationsRoutingRule fsAffiliationsRoutingRule = new FS_AffiliationsRoutingRule(records);
        FS_AffiliationsRoutingRule.Constructor fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeInsert();
        insert records;
        fsAffiliationsRoutingRule.afterInsert();

        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , accHH.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);

        FS_AffiliationsHelper.setMetadataValues(true, false, bucketAcc.Id,true, false);
        Map<Id, FS_Affiliation__c> oldMap = new Map<Id, FS_Affiliation__c>([SELECT Id,FS_Start_Date__c,FS_End_Date__c, FS_Status__c, FS_Child_Contact__c, FS_Parent_Account__c,
                FS_Is_Primary_Contact__c, FS_Is_Primary_Account__c
        FROM FS_Affiliation__c WHERE Id = :affiliation1.Id]);
        affiliation1.FS_Start_Date__c = System.today();
        update records;
        new FS_AffiliationsRoutingRule(records);
        fscc = new FS_AffiliationsRoutingRule.Constructor();
        fscc.construct(records);
        fsAffiliationsRoutingRule.beforeUpdate(oldMap);

        conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);
        Test.stopTest();
    }
}