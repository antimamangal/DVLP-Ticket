@IsTest
private class FS_LeaveGroupRoutingRuleTest {

    @IsTest
    private static void update_MemberWithPosition_ExpectError() {
        FS_LeaveGroupTestManager testManager = new FS_LeaveGroupTestManager();
        testManager.setup();
        testManager.createPosition();
        testManager.setupInstallation();

        PagesApi__Community_Group_Member__c communityGroupMember = testManager.testCommunityGroupMember;
        communityGroupMember.ISOC_Leave_Group__c = true;
        communityGroupMember.PagesApi__Is_Manager__c = true;

        Boolean hasValidError = false;
        String expectedErrorMessage = String.format(
                Label.FS_Leave_Group_Position_Validation_Error_Message, new List<String> {
                        'Test Group',
                        'Officer'
                });

        Test.startTest();
        try {
            update communityGroupMember;
        } catch (Exception exc) {
            hasValidError = exc.getMessage().contains(expectedErrorMessage);
        }
        Test.stopTest();

        System.assert(hasValidError);
    }

    @IsTest
    private static void update_MemberWithNoPosition_ExpectTerminate() {
        FS_LeaveGroupTestManager testManager = new FS_LeaveGroupTestManager();
        testManager.setup();
        testManager.setupInstallation();

        PagesApi__Community_Group_Member__c communityGroupMember = testManager.testCommunityGroupMember;
        communityGroupMember.ISOC_Leave_Group__c = true;
        communityGroupMember.PagesApi__Is_Manager__c = true;

        Test.startTest();
        update communityGroupMember;
        Test.stopTest();

        testManager.reQueryData();
        System.assert(!testManager.testCommunityGroupMember.hasErrors());
        System.assert(!testManager.testCommunityGroupMemberTerm.FS_Is_Active__c);
        System.assertEquals(System.today(), testManager.testCommunityGroupMemberTerm.FS_CGM_Term_End_Date__c);
        System.assertEquals(System.today(), testManager.testCommunityGroupMemberTerm.FS_CGM_Term_Grace_Period_End_Date__c);
    }

}