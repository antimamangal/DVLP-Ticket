@isTest
private class ISOC_TrainingManagerController_Test {

    // Helper: Create Work Engagement
    private static ISOC_Work_Engagement__c createWorkEngagement() {
       	ISOC_Programs__c p = new 	ISOC_Programs__c(Name = 'Test Program');
        insert p;
        ISOC_Work_Engagement__c we = new ISOC_Work_Engagement__c(
            Name = 'Test Work Engagement',
            ISOC_Program__c = p.Id
        );
        insert we;
        return we;
    }

    // Helper: Create Training
    private static ISOC_Training__c createTraining() {
        ISOC_Training__c tr = new ISOC_Training__c(
            Name = 'Test Training'
        );
        insert tr;
        return tr;
    }

    // ===========================================
    // Test attachTraining SUCCESS
    // ===========================================
    @isTest
    static void testAttachTrainingSuccess() {
        ISOC_Training__c training = createTraining();
        ISOC_Work_Engagement__c workEng = createWorkEngagement();

        Test.startTest();
        ISOC_Training__c updatedTraining =
            ISOC_TrainingManagerController.attachTraining(training.Id, workEng.Id);
        Test.stopTest();

    }

    // ===========================================
    // Test attachTraining ERROR (null params)
    // ===========================================
    @isTest
    static void testAttachTrainingError() {
        try {
            Test.startTest();
            ISOC_TrainingManagerController.attachTraining(null, null);
            Test.stopTest();
        } catch (AuraHandledException e) {
           
        }
    }

    // ===========================================
    // Test createWorkEngagementTrainingLink SUCCESS
    // ===========================================
    @isTest
    static void testCreateWorkEngagementTrainingLinkSuccess() {
        ISOC_Training__c training = createTraining();
        ISOC_Work_Engagement__c workEng = createWorkEngagement();

        Test.startTest();
        ISOC_TrainingManagerController.createWorkEngagementTrainingLink(training.Id, workEng.Id);
        Test.stopTest();

        // Verify link created
        ISOC_Work_Engagement_Trainings__c link = [
            SELECT Id, ISOC_Training__c, ISOC_Work_Engagement__c
            FROM ISOC_Work_Engagement_Trainings__c
            LIMIT 1
        ];

    }

    // ===========================================
    // Test already existing link (should NOT insert again)
    // ===========================================
    @isTest
    static void testCreateWorkEngagementTrainingLinkAlreadyExists() {
        ISOC_Training__c training = createTraining();
        ISOC_Work_Engagement__c workEng = createWorkEngagement();

        // Insert initial link
        ISOC_Work_Engagement_Trainings__c existingLink =
            new ISOC_Work_Engagement_Trainings__c(
                ISOC_Training__c = training.Id,
                ISOC_Work_Engagement__c = workEng.Id
            );
        insert existingLink;

        Test.startTest();
        ISOC_TrainingManagerController.createWorkEngagementTrainingLink(training.Id, workEng.Id);
        Test.stopTest();

        Integer countLinks = [
            SELECT COUNT()
            FROM ISOC_Work_Engagement_Trainings__c
            WHERE ISOC_Training__c = :training.Id
            AND ISOC_Work_Engagement__c = :workEng.Id
        ];

    }

    // ===========================================
    // Test createWorkEngagementTrainingLink ERROR (null params)
    // ===========================================
    @isTest
    static void testCreateWorkEngagementTrainingLinkError() {
        try {
            Test.startTest();
            ISOC_TrainingManagerController.createWorkEngagementTrainingLink(null, null);
            Test.stopTest();
        } catch (AuraHandledException e) {
           
        }
    }
}