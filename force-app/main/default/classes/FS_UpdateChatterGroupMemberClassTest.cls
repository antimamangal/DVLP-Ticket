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
private class FS_UpdateChatterGroupMemberClassTest {

    @TestSetup
    private static void insertRecords() {
        Account account = new Account(
                Name = 'Test account',
                Type = 'Member',
                OrderApi__Account_Email__c = 'testAccount@gmail.com'
        );
        insert account;

        Contact contact = new Contact(
                LastName = 'Testcontact',
                AccountId = account.Id,
                email = 'test@gmail.com'
        );
        insert contact;

        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test business group');
        insert businessGroup;

        PermissionSet customPermissionSet = [
                SELECT Id, ProfileId, Profile.Name
                FROM PermissionSet
                WHERE IsOwnedByProfile = TRUE
                AND IsCustom = TRUE
                AND Profile.UserLicense.Name = 'Customer Community Login'
                LIMIT 1
        ];

        User u = insertTestPortalUser(contact, customPermissionSet);
        insert u;

        List<CollaborationGroup> collaborationGroups = new List<CollaborationGroup>();
        CollaborationGroup group1 = new CollaborationGroup(
                Name = 'existed-group-name1',
                CollaborationType = 'Public',
                CanHaveGuests = false,
                IsArchived = false,
                IsAutoArchiveDisabled = true
        );
        collaborationGroups.add(group1);

        CollaborationGroup group2 = new CollaborationGroup(
                Name = 'existed-group-name2',
                CollaborationType = 'Public',
                CanHaveGuests = false,
                IsArchived = false,
                IsAutoArchiveDisabled = true
        );
        collaborationGroups.add(group2);
        insert collaborationGroups;

        List<PagesApi__Community_Group__c> communityGroups = new List<PagesApi__Community_Group__c>();
        PagesApi__Community_Group__c communityGroup1 = new PagesApi__Community_Group__c(
                Name = 'My Chapter1',
                PagesApi__Member_Entity_Type__c = 'Contact',
                PagesApi__Type__c = 'Chapter',
                PagesApi__Chatter_Group_Id__c = group1.Id
        );
        communityGroups.add(communityGroup1);

        PagesApi__Community_Group__c communityGroup2 = new PagesApi__Community_Group__c(
                Name = 'My Chapter2',
                PagesApi__Member_Entity_Type__c = 'Contact',
                PagesApi__Type__c = 'Chapter',
                PagesApi__Chatter_Group_Id__c = group2.Id
        );
        communityGroups.add(communityGroup2);
        insert communityGroups;
    }

    @IsTest
    private static void testChatterGroupMember_CommunityGroupMemberWithActiveStatus_ExpectUpdateChatterGroupMemberId() {

        Account account = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Name = 'Test account'];
        Contact contact = [SELECT Id,LastName,FirstName FROM Contact WHERE LastName = 'Testcontact'];
        PagesApi__Community_Group__c cGroup1 = [SELECT Id,PagesApi__Chatter_Group_Id__c FROM PagesApi__Community_Group__c WHERE Name = 'My Chapter1'];
        PagesApi__Community_Group__c cGroup2 = [SELECT Id,PagesApi__Chatter_Group_Id__c FROM PagesApi__Community_Group__c WHERE Name = 'My Chapter2'];

        account.OrderApi__Primary_Contact__c = contact.Id;
        update account;

        List<PagesApi__Community_Group_Member__c> cgmList = new List<PagesApi__Community_Group_Member__c>();
        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Contact__c = contact.Id,
                PagesApi__Is_Active__c = true,
                PagesApi__Status__c = 'Active',
                PagesApi__Community_Group__c = cGroup1.Id,
                PagesApi__Is_Manager__c = true
        );
        cgmList.add(communityGroupMember1);

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Contact__c = contact.Id,
                PagesApi__Is_Active__c = true,
                PagesApi__Status__c = 'Active',
                PagesApi__Community_Group__c = cGroup2.Id,
                PagesApi__Is_Manager__c = true
        );
        cgmList.add(communityGroupMember2);
        insert cgmList;

        List<PagesApi__Community_Group_Member__c> communityGroupMembers = FS_UpdateChatterGroupMemberClass.updateChatterGroupMember(cgmList);
        for (PagesApi__Community_Group_Member__c cGroupMember : communityGroupMembers) {
            System.assertEquals(cGroupMember.PagesApi__Chatter_Group_Member_Id__c != null, true);
        }
    }

    @IsTest
    private static void testChatterGroupMember_CommunityGroupMemberWithDeactivatedStatus_ExpectUpdateChatterGroupMemberId() {

        Account account = [SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Name = 'Test account'];
        Contact contact = [SELECT Id,LastName,FirstName FROM Contact WHERE LastName = 'Testcontact'];
        PagesApi__Community_Group__c cGroup1 = [SELECT Id,PagesApi__Chatter_Group_Id__c FROM PagesApi__Community_Group__c WHERE Name = 'My Chapter1'];
        PagesApi__Community_Group__c cGroup2 = [SELECT Id,PagesApi__Chatter_Group_Id__c FROM PagesApi__Community_Group__c WHERE Name = 'My Chapter2'];

        account.OrderApi__Primary_Contact__c = contact.Id;
        update account;

        List<PagesApi__Community_Group_Member__c> cgmList = new List<PagesApi__Community_Group_Member__c>();
        PagesApi__Community_Group_Member__c communityGroupMember1 = new PagesApi__Community_Group_Member__c(
                PagesApi__Contact__c = contact.Id,
                PagesApi__Is_Active__c = true,
                PagesApi__Status__c = 'Active',
                PagesApi__Community_Group__c = cGroup1.Id,
                PagesApi__Is_Manager__c = true
        );
        cgmList.add(communityGroupMember1);

        PagesApi__Community_Group_Member__c communityGroupMember2 = new PagesApi__Community_Group_Member__c(
                PagesApi__Contact__c = contact.Id,
                PagesApi__Is_Active__c = true,
                PagesApi__Status__c = 'Active',
                PagesApi__Community_Group__c = cGroup2.Id,
                PagesApi__Is_Manager__c = true
        );
        cgmList.add(communityGroupMember2);
        insert cgmList;

        List<PagesApi__Community_Group_Member__c> cgmToUpdate = new List<PagesApi__Community_Group_Member__c>();
        for (PagesApi__Community_Group_Member__c cgm : cgmList) {
            cgm.PagesApi__Status__c = 'Deactivated';
            cgm.PagesApi__Deactivated_Date__c = System.today();
            cgmToUpdate.add(cgm);
        }
        update cgmToUpdate;

        List<PagesApi__Community_Group_Member__c> communityGroupMembers = FS_UpdateChatterGroupMemberClass.updateChatterGroupMember(cgmToUpdate);
        for (PagesApi__Community_Group_Member__c cGroupMember : communityGroupMembers) {
            System.assertEquals(cGroupMember.PagesApi__Chatter_Group_Member_Id__c == null, true);
        }
    }

    private static User insertTestPortalUser(Contact con, PermissionSet customPermissionSet) {

        User tUser = new User(FirstName = con.FirstName,
                LastName = con.LastName,
                Email = 'myuser@test.org',
                Username = 'myuser@test.com',
                EmailEncodingKey = 'ISO-8859-1',
                Alias = 'myuser',
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                LanguageLocaleKey = 'en_US',
                ProfileId = customPermissionSet.ProfileId,
                ContactId = con.Id
        );
        return tUser;
    }
}