@IsTest
private class FS_LeaveGroupServiceTest {

    @IsTest
    private static void register_CommunityGroupLeaving_ExpectRegister() {
        FS_LeaveGroupTestManager testManager = new FS_LeaveGroupTestManager();
        testManager.setup();
        testManager.createPosition();

        PagesApi__Community_Group_Member__c communityGroupMember = testManager.testCommunityGroupMember;
        communityGroupMember.ISOC_Leave_Group__c = true;
        PagesApi__Community_Group_Member__c oldCommunityGroupMember = FS_LeaveGroupTestManager.createOldCommunityGroupMember();

        Test.startTest();
        FS_LeaveGroupService leaveGroupService = new FS_LeaveGroupService();
        leaveGroupService.register(communityGroupMember, oldCommunityGroupMember);
        Test.stopTest();

        System.assertEquals(1, leaveGroupService.communityGroupMemberList.size());
    }

    @IsTest
    private static void register_MemberWithPosition_ExpectError() {
        FS_LeaveGroupTestManager testManager = new FS_LeaveGroupTestManager();
        testManager.setup();
        testManager.createPosition();

        PagesApi__Community_Group_Member__c communityGroupMember = testManager.testCommunityGroupMember;
        communityGroupMember.ISOC_Leave_Group__c = true;
        PagesApi__Community_Group_Member__c oldCommunityGroupMember = FS_LeaveGroupTestManager.createOldCommunityGroupMember();

        FS_LeaveGroupService leaveGroupService = new FS_LeaveGroupService();
        leaveGroupService.register(communityGroupMember, oldCommunityGroupMember);

        Test.startTest();
        leaveGroupService.process();
        Test.stopTest();

        System.assert(testManager.testCommunityGroupMember.hasErrors());
    }

    @IsTest
    private static void register_MemberWithNoPosition_ExpectTerminate() {
        FS_LeaveGroupTestManager testManager = new FS_LeaveGroupTestManager();
        testManager.setup();

        PagesApi__Community_Group_Member__c communityGroupMember = testManager.testCommunityGroupMember;
        communityGroupMember.ISOC_Leave_Group__c = true;
        PagesApi__Community_Group_Member__c oldCommunityGroupMember = FS_LeaveGroupTestManager.createOldCommunityGroupMember();

        FS_LeaveGroupService leaveGroupService = new FS_LeaveGroupService();
        leaveGroupService.register(communityGroupMember, oldCommunityGroupMember);

        Test.startTest();
        leaveGroupService.process();
        Test.stopTest();

        testManager.reQueryData();
        System.assert(!testManager.testCommunityGroupMember.hasErrors());
        System.assert(!testManager.testCommunityGroupMemberTerm.FS_Is_Active__c);
        System.assertEquals(System.today(), testManager.testCommunityGroupMemberTerm.FS_CGM_Term_End_Date__c);
        System.assertEquals(System.today(), testManager.testCommunityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);
    }
}