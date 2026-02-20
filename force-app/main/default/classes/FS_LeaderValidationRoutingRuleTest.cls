@IsTest
private class FS_LeaderValidationRoutingRuleTest {

    @IsTest
    private static void process_UpdateLeaderWithNoPositions_DoReportError() {
        FS_LeaderValidationDataManager dataManager = new FS_LeaderValidationDataManager();
        dataManager.setup();

        FS_Position__c position = dataManager.createLeaderPosition('Chapter AMS Admin', dataManager.testCommunityGroupMember);
        insert position;
        FS_Position__c testedPosition = dataManager.createLeaderPosition('Chapter President/Leader/Chair', dataManager.testSecondCommunityGroupMember);
        testedPosition.FS_Is_Active__c = false;
        insert testedPosition;

        dataManager.install();

        String errorMessage = '';

        Test.startTest();
        try {
            testedPosition.FS_Is_Active__c = true;
            update testedPosition;
        } catch (Exception ex) {
            errorMessage = ex.getMessage();
        }
        Test.stopTest();

        System.assert(errorMessage.contains('There is an existing Leader for the User'));
    }

    @IsTest
    private static void process_InsertLeaderWithLeaderPosition_DoReportError() {
        FS_LeaderValidationDataManager dataManager = new FS_LeaderValidationDataManager();
        dataManager.setup();

        FS_Position__c position = dataManager.createLeaderPosition('Chapter AMS Admin', dataManager.testCommunityGroupMember);
        insert position;

        dataManager.install();

        FS_Position__c testedPosition = dataManager.createLeaderPosition('Chapter President/Leader/Chair', dataManager.testSecondCommunityGroupMember);

        String errorMessage = '';

        Test.startTest();
        try {
            insert testedPosition;
        } catch (Exception ex) {
            errorMessage = ex.getMessage();
        }
        Test.stopTest();

        System.assert(errorMessage.contains('There is an existing Leader for the User'));
    }

}