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
public without sharing class FS_FoldersWithFilesControllerTest {
    static final Id COMMUNITY_PROFILE_ID = [SELECT Id FROM Profile WHERE Name LIKE '%Community%Login%User%' LIMIT 1][0].Id;
    static final Id SYS_ADMIN_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1][0].Id;


    static void setup() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();
    }

    static User createUser(String str) {
        User user = new User(
                Alias = str,
                EmailEncodingKey = 'UTF-8',
                FirstName = 'FWFTestUser',
                LastName = str,
                Email = str+'@example.com',
                Username = str+'@example.com',
                TimeZoneSidKey = 'GMT',
                LocaleSidKey = 'en_US',
                ProfileId = SYS_ADMIN_PROFILE_ID,
                //ContactId = [SELECT Id From Contact WHERE LastName ='Test'].Id,
                LanguageLocaleKey = 'en_US'
        );
        insert user;
        return user;
    }

    @IsTest
    static void testVerifyUserApex() {
        Contact c= new Contact();
        c.LastName = 'Test';
        insert c;
        User testUser = createUser('FWFC1');
        //Id collaborationGroupId1 = '0F92f000000CnKRCA0';
        //Id collaborationGroupId2 = '0F92f000000CnKRCA4';
        CollaborationGroup collaborationGroup1 = new CollaborationGroup(Name='FWFC1Group');
        CollaborationGroup collaborationGroup2 = new CollaborationGroup(Name='FWFC2Group');
        collaborationGroup1.CollaborationType = 'Public';
        insert collaborationGroup1;
        collaborationGroup2.CollaborationType = 'Public';
        insert collaborationGroup2;

        Id collaborationGroupId1 = collaborationGroup1.Id;
        Id collaborationGroupId2 = collaborationGroup2.Id;
        PagesApi__Community_Group__c cg = new PagesApi__Community_Group__c(Name = 'Test',PagesApi__Chatter_Group_Id__c=collaborationGroupId1);
        insert cg;
        PagesApi__Community_Group__c cg1 = new PagesApi__Community_Group__c(Name = 'Test1',PagesApi__Chatter_Group_Id__c=collaborationGroupId2);
        insert cg1;

        CollaborationGroupMember collaborationGroupMember = new CollaborationGroupMember(
                CollaborationGroupId = collaborationGroupId1,
                MemberId = testUser.Id
        );
        insert collaborationGroupMember;

        CollaborationGroupMember collaborationGroupMember1 = new CollaborationGroupMember(
                CollaborationGroupId = collaborationGroupId2,
                MemberId = testUser.Id
        );
        insert collaborationGroupMember1;

        PagesApi__Community_Group_Member__c cgm = new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c =cg.Id,PagesApi__Status__c = 'Active',PagesApi__Chatter_Group_Member_Id__c =collaborationGroupMember.Id,PagesApi__Contact__c =c.Id  );
        insert cgm;
        PagesApi__Community_Group_Member__c cgm1 = new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c =cg1.Id,PagesApi__Status__c = 'Deactivated',PagesApi__Chatter_Group_Member_Id__c =collaborationGroupMember1.Id,PagesApi__Contact__c =c.Id  );
        insert cgm1;
        List<CollaborationGroupMember> cgms = [SELECT Id, CollaborationGroupId, MemberId FROM CollaborationGroupMember];

        System.runAs(testUser) {
            System.assertEquals(true, FS_FoldersWithFilesController.verifyUserApex(collaborationGroupId1));
            System.assertEquals(false, FS_FoldersWithFilesController.verifyUserApex(collaborationGroupId2));
        }

    }

    @IsTest
    private static void testGetListOfMediaCollectionsWithMediaAssetsApex() {

        Contact c= new Contact();
        c.LastName = 'Test';
        insert c;
        User testUser = createUser('FWFC1');


        CollaborationGroup collaborationGroup1 = new CollaborationGroup(Name='FWFC1Group');
        CollaborationGroup collaborationGroup2 = new CollaborationGroup(Name='FWFC2Group');
        collaborationGroup1.CollaborationType = 'Public';
        insert collaborationGroup1;
        collaborationGroup2.CollaborationType = 'Public';
        insert collaborationGroup2;

        Id collaborationGroupId1 = collaborationGroup1.Id;
        Id collaborationGroupId2 = collaborationGroup2.Id;
        PagesApi__Community_Group__c cg = new PagesApi__Community_Group__c(Name = 'Test',PagesApi__Chatter_Group_Id__c=collaborationGroupId1);
        insert cg;
        PagesApi__Community_Group__c cg1 = new PagesApi__Community_Group__c(Name = 'Test1',PagesApi__Chatter_Group_Id__c=collaborationGroupId2);
        insert cg1;

        CollaborationGroupMember collaborationGroupMember = new CollaborationGroupMember(
                CollaborationGroupId = collaborationGroupId1,
                MemberId = testUser.Id
        );
        insert collaborationGroupMember;

        CollaborationGroupMember collaborationGroupMember1 = new CollaborationGroupMember(
                CollaborationGroupId = collaborationGroupId2,
                MemberId = testUser.Id
        );
        insert collaborationGroupMember1;

        PagesApi__Community_Group_Member__c cgm = new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c =cg.Id,PagesApi__Status__c = 'Active',PagesApi__Chatter_Group_Member_Id__c =collaborationGroupMember.Id,PagesApi__Contact__c =c.Id  );
        insert cgm;
        PagesApi__Community_Group_Member__c cgm1 = new PagesApi__Community_Group_Member__c(PagesApi__Community_Group__c =cg1.Id,PagesApi__Status__c = 'Deactivated',PagesApi__Chatter_Group_Member_Id__c =collaborationGroupMember1.Id,PagesApi__Contact__c =c.Id  );
        insert cgm1;
        List<CollaborationGroupMember> cgms = [SELECT Id, CollaborationGroupId, MemberId FROM CollaborationGroupMember];
        System.runAs(testUser) {
            System.assertEquals(0, FS_FoldersWithFilesController.getListOfMediaCollectionsWithMediaAssetsApex(collaborationGroup1.Id).size());
            System.assertEquals(0, FS_FoldersWithFilesController.getListOfMediaCollectionsWithMediaAssetsApex(null).size());
        }
    }

    @isTest(SeeAllData=true)
    private static void testCommunitySiteURL() {
        Test.startTest();
        Contact c= new Contact();
        c.LastName = 'Test';
        insert c;
        User testUser = createUser('FWFC1');
        Network myNetwork = [SELECT Id,Name,Status,UrlPathPrefix FROM Network LIMIT 1];
        System.runAs ( testUser ) {
            String communityURL ='';
            ConnectApi.Community  myCommunity = ConnectApi.Communities.getCommunity(myNetwork.id);
            communityURL= myCommunity.siteUrl;
            System.assertEquals(communityURL, FS_FoldersWithFilesController.getCommunitySiteURL(myNetwork.Name));
        }
        Test.stopTest();
    }

}