@IsTest
private class FS_LeaderValidationServiceTest {

    @IsTest
    private static void process_LeaderWithNoPositions_DoReportError() {
        FS_LeaderValidationDataManager dataManager = new FS_LeaderValidationDataManager();
        dataManager.setup();

        FS_Position__c position = dataManager.createLeaderPosition('Chapter AMS Admin', dataManager.testCommunityGroupMember);
        insert position;
        FS_Position__c testedPosition = dataManager.createLeaderPosition('Chapter AMS Admin', dataManager.testSecondCommunityGroupMember);
        insert testedPosition;

        FS_LeaderValidationService leaderValidationService = new FS_LeaderValidationService();
        leaderValidationService.registerPosition(testedPosition, null);

        Test.startTest();
        leaderValidationService.process();
        Test.stopTest();

        System.assert(testedPosition.hasErrors());
    }

    @IsTest
    private static void process_LeaderWithExistingLeaderPosition_DoNotReportError() {
        FS_LeaderValidationDataManager dataManager = new FS_LeaderValidationDataManager();
        dataManager.setup();

        FS_Position__c position = dataManager.createLeaderPosition('Chapter AMS Admin', dataManager.testCommunityGroupMember);
        insert position;

        FS_LeaderValidationService leaderValidationService = new FS_LeaderValidationService();
        leaderValidationService.registerPosition(position, null);

        Test.startTest();
        leaderValidationService.process();
        Test.stopTest();

        System.assert(!position.hasErrors());
    }

}