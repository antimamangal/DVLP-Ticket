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
public without sharing class FS_CommunityGroupMemberRRuleTest {
    @TestSetup
    private static void makeData() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();
        PagesApi.PackageScripts.install();
        new FS_CGM_Term_InstallationScripts().onInstall(null);

        //Insert Account
        Account acc = FS_CGMTestUtils.createAccount('Test Account');
        insert acc;

        //Insert Contact
        Contact con = FS_CGMTestUtils.createContact('Test', 'Test@fs.com');
        con.AccountId = acc.Id;
        insert con;

        //Insert BusinessGroup
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test BG');
        insert businessGroup;

        //Inserting site
        PagesApi__Site__c site = FS_CGMTestUtils.createCommunitySite(businessGroup);

        //Inserting CommunityGroup
        FS_CGMTestUtils.createCommunityGroup(site);
    }

    @IsTest
    public static void cgmtInserted_StartAndEndDateFilled_ExpectCGMT() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
            PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
            PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
            FS_Start_Date__c = System.today(),
            FS_End_Date__c = System.today().addYears(1),
            FS_Grace_Period_End_Date__c = System.today().addYears(1).addMonths(1),
            FS_Paid_Through_Date__c = System.today().addYears(1)
        );
        insert communityGroupMember;

        System.assertEquals(1, [SELECT Id FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c =: communityGroupMember.Id].size());
    }

    @IsTest
    public static void cgmtInserted_StartAndEndDateNull_ExpectNoCGMT() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                FS_Start_Date__c = null,
                FS_End_Date__c = null,
                FS_Grace_Period_End_Date__c = null,
                FS_Paid_Through_Date__c = null
        );
        insert communityGroupMember;

        System.assertEquals(0, [SELECT Id FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c =: communityGroupMember.Id].size());
    }

    @IsTest
    public static void cgmtInserted_StartNotNullAndEndDateNull_ExpectNoCGMT() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                FS_Start_Date__c = Date.today(),
                FS_End_Date__c = null,
                FS_Grace_Period_End_Date__c = null,
                FS_Paid_Through_Date__c = null
        );
        insert communityGroupMember;

        System.assertEquals(0, [SELECT Id FROM FS_Community_Group_Member_Term__c WHERE FS_Community_Group_Member__c =: communityGroupMember.Id].size());
    }

    @IsTest
    public static void cgmtInserted_StartNullAndEndDateInFuture_ExpectCGMTAndStartDateToday() {
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                FS_Start_Date__c = null,
                FS_End_Date__c = Date.today().addYears(1),
                FS_Grace_Period_End_Date__c = null,
                FS_Paid_Through_Date__c = null
        );
        insert communityGroupMember;

        List<FS_Community_Group_Member_Term__c> terms = [SELECT Id, FS_CGM_Term_Start_Date__c,
                FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c
        FROM FS_Community_Group_Member_Term__c
        WHERE FS_Community_Group_Member__c =: communityGroupMember.Id];

        System.assertEquals(1, terms.size());
        System.assertEquals(Date.today(), terms[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(Date.today().addYears(1), terms[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(Date.today().addYears(1), terms[0].FS_CGM_Term_Grace_Period_End_Date__c);
    }


    @IsTest
    public static void cgmtInserted_StartNullAndEndDateInPast_ExpectCGMTAndStartDateInPast() {
        Date lastYear = Date.today().addYears(-1);
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = [SELECT Id FROM PagesApi__Community_Group__c LIMIT 1].Id,
                PagesApi__Contact__c = [SELECT Id FROM Contact LIMIT 1].Id,
                FS_Start_Date__c = null,
                FS_End_Date__c = lastYear,
                FS_Grace_Period_End_Date__c = null,
                FS_Paid_Through_Date__c = null
        );
        insert communityGroupMember;

        List<FS_Community_Group_Member_Term__c> terms = [SELECT Id, FS_CGM_Term_Start_Date__c,
                FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c
        FROM FS_Community_Group_Member_Term__c
        WHERE FS_Community_Group_Member__c =: communityGroupMember.Id];

        System.assertEquals(1, terms.size());
        System.assertEquals( lastYear, terms[0].FS_CGM_Term_Start_Date__c);
        System.assertEquals(lastYear, terms[0].FS_CGM_Term_End_Date__c);
        System.assertEquals(lastYear, terms[0].FS_CGM_Term_Grace_Period_End_Date__c);
    }
}