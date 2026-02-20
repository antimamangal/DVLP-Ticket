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
private class FS_AffiliationsContactRoutingRuleTest {
    @TestSetup
    private static void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule= new Framework.RoutingRule();
        routingRule.apexClass = FS_AffiliationsContactRoutingRule.class.getName();
        routingRule.namespace = ' ';
        routingRule.isEnabled = true;
        routingRule.sObjectName = 'Contact';
        routingRule.executionOrder = 20;
        rules.add(routingRule);
        Framework.Config.push(rules);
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
        insert affiliation1;
        FS_AffiliationsHelper.setMetadataValues(true, false, null,true, true);
        FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(records);
        List<Contact> conRes  = [SELECT Id, AccountId, Account.OrderApi__Primary_Contact__c FROM Contact WHERE Id = :con.Id];
        System.assertNotEquals(conRes, null);
        System.assertEquals(1, conRes.size());
        System.assertEquals(conRes[0].AccountId , acc1.Id);
        System.assertEquals(conRes[0].Account.OrderApi__Primary_Contact__c , con.Id);


        Contact conUpdate = new Contact(Id = con.Id, AccountId = acc2.Id);
        FS_AffiliationsHelper.setMetadataValues(true, true, null,true, true);
        update conUpdate;

        List<FS_Affiliation__c> affiliations = [SELECT Id, FS_Is_Primary_Account__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc1.Id
        AND FS_Child_Contact__c = :con.Id AND FS_End_Date__c = TODAY];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());

        affiliations = [SELECT Id, FS_Is_Primary_Account__c FROM FS_Affiliation__c WHERE FS_Parent_Account__c = :acc2.Id
        AND FS_Child_Contact__c = :con.Id AND FS_Start_Date__c = TODAY];
        System.assertNotEquals(affiliations, null);
        System.assertEquals(1, affiliations.size());

        Test.stopTest();
    }

}