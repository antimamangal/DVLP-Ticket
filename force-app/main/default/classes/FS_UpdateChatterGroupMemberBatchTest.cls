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
@isTest
private class FS_UpdateChatterGroupMemberBatchTest {
    @isTest private static void batchTest() {
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c();
        businessGroup.Name = 'test business group';
        insert businessGroup;

        Account acc = new Account();
        acc.Name = 'Test account';
        acc.Type = 'Member';
        acc.OrderApi__Account_Email__c = 'testAccount@gmail.com';
        insert acc;

        Contact con1 = new Contact();
        con1.LastName = 'Testcontact';
        con1.AccountId = acc.Id;
        con1.Email = 'test@gmail.com';
        //con1.OrderApi__Is_Primary_Contact__c = true;
        insert con1;

        Account a = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id = :acc.Id];
        a.OrderApi__Primary_Contact__c = con1.Id;
        update a;

        PermissionSet customPermissionSetWithProfile = [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                LIMIT 1
        ];


        Id profileId = customPermissionSetWithProfile.ProfileId;

        User communityUser = new User();
        communityUser.Alias = 'test123';
        communityUser.Email = 'test123@gmail.com';
        communityUser.EmailEncodingKey = 'UTF-8';
        communityUser.LastName = 'Testing';
        communityUser.LanguageLocaleKey = 'en_US';
        communityUser.LocaleSidKey = 'en_US';
        communityUser.ProfileId = profileId;
        communityUser.Country = 'United States';
        communityUser.IsActive = true;
        communityUser.ContactId = con1.Id;
        communityUser.TimeZoneSidKey = 'America/Los_Angeles';
        communityUser.Username = 'tester@noemail.com';
        insert communityUser;

        PagesApi__Theme__c theme = new PagesApi__Theme__c();
        theme.PagesApi__Description__c = 'testDescription';
        theme.Name = 'test';
        insert theme;

        PagesApi__Site__c site = new PagesApi__Site__c();
        site.Name = 'test';
        site.PagesApi__Is_Published__c = true;
        site.PagesApi__Theme__c = theme.Id;
        insert site;

        PagesApi__Community_Group__c communityGroup = new PagesApi__Community_Group__c();
        communityGroup.Name = 'test';
        communityGroup.PagesApi__Type__c = 'Section';
        communityGroup.PagesApi__Site__c = site.Id;
        communityGroup.PagesApi__Is_Published__c = true;
        insert communityGroup;

        ConnectApi.ChatterGroupInput groupInput = new ConnectApi.ChatterGroupInput();
        groupInput.name = 'test chatter group';
        groupInput.visibility = ConnectApi.GroupVisibilityType.PublicAccess;

        List<PagesApi__Community_Group_Member__c> cgmListTest = new List<PagesApi__Community_Group_Member__c>();
        PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c();
        communityGroupMember.PagesApi__Contact__c = con1.Id;
        communityGroupMember.PagesApi__Is_Active__c = true;
        communityGroupMember.PagesApi__Status__c = 'Deactivated';
        communityGroupMember.PagesApi__Community_Group__c = communityGroup.Id;
        cgmListTest.add(communityGroupMember);
        try {
            insert cgmListTest;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR,e.getMessage());
        }

        Test.startTest();
        FS_UpdateChatterGroupMemberBatchClass obj = new FS_UpdateChatterGroupMemberBatchClass();
        Database.executeBatch(obj);
        PagesApi__Community_Group_Member__c cgm = [SELECT PagesApi__Chatter_Group_Member_Id__c FROM PagesApi__Community_Group_Member__c];
        System.assertEquals(cgm.PagesApi__Chatter_Group_Member_Id__c == null, true);
        Test.stopTest();

    }
    @isTest static void schedulerTest() {
        String cronExp = '0 0 0 15 3 ? *';
        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c();
        businessGroup.Name = 'test business group';
        insert businessGroup;

        Account acc = new Account();
        acc.Name = 'Test account';
        acc.Type = 'Member';
        acc.OrderApi__Account_Email__c = 'testAccount@gmail.com';
        insert acc;

        Contact con1 = new Contact();
        con1.LastName = 'Testcontact';
        con1.AccountId = acc.Id;
        con1.Email = 'test@gmail.com';
        //con1.OrderApi__Is_Primary_Contact__c = true;
        insert con1;

        Account a = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id = :acc.Id];
        a.OrderApi__Primary_Contact__c = con1.Id;
        update a;

        PermissionSet customPermissionSetWithProfile = [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                LIMIT 1
        ];


        Id profileId = customPermissionSetWithProfile.ProfileId;

        User communityUser = new User();
        communityUser.Alias = 'test123';
        communityUser.Email = 'test123@gmail.com';
        communityUser.EmailEncodingKey = 'UTF-8';
        communityUser.LastName = 'Testing';
        communityUser.LanguageLocaleKey = 'en_US';
        communityUser.LocaleSidKey = 'en_US';
        communityUser.ProfileId = profileId;
        communityUser.Country = 'United States';
        communityUser.IsActive = true;
        communityUser.ContactId = con1.Id;
        communityUser.TimeZoneSidKey = 'America/Los_Angeles';
        communityUser.Username = 'tester@noemail.com';
        insert communityUser;

        PagesApi__Community_Group__c communityGroup = new PagesApi__Community_Group__c();
        communityGroup.Name = 'test';
        communityGroup.PagesApi__Type__c = 'Section';
        insert communityGroup;

        ConnectApi.ChatterGroupInput groupInput = new ConnectApi.ChatterGroupInput();
        groupInput.name = 'test chatter group';
        groupInput.visibility = ConnectApi.GroupVisibilityType.PublicAccess;


        List<PagesApi__Community_Group_Member__c> cgmListTest = new List<PagesApi__Community_Group_Member__c>();
        for (Integer i = 0; i < 200; i++) {
            PagesApi__Community_Group_Member__c communityGroupMember = new PagesApi__Community_Group_Member__c();
            communityGroupMember.PagesApi__Contact__c = con1.Id;
            communityGroupMember.PagesApi__Is_Active__c = true;
            communityGroupMember.PagesApi__Status__c = 'Active';
            communityGroupMember.PagesApi__Community_Group__c = communityGroup.Id;
            cgmListTest.add(communityGroupMember);
        }
        try {
            insert cgmListTest;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getMessage());
        }
        Test.startTest();

        String jobId = System.schedule('ScheduleApexClassTest', cronExp, new FS_UpdateChatterGroupMemberBatchClass());
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime FROM CronTrigger WHERE id = :jobId];
        System.assertEquals(cronExp, ct.CronExpression);
        System.assertEquals(0, ct.TimesTriggered);

        Test.stopTest();
    }
}