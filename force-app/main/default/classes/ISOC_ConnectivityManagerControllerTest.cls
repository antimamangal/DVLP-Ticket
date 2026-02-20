@IsTest
private class ISOC_ConnectivityManagerControllerTest {

    @IsTest
    static void testCreateWorkEngagementSolutionLinkSuccess() {
        // 1. Setup Data
        // Create a parent Work Engagement record (Replace with your actual object API name if different)
        // Assuming the lookup field points to an object named ISOC_Work_Engagement__c
        ISOC_Programs__c p = new ISOC_Programs__c(Name = 'test');
        insert p;
        ISOC_Work_Engagement__c parentWE = new ISOC_Work_Engagement__c(
            Name = 'Test Work Engagement',
            ISOC_Program__c = p.id
        );
        insert parentWE;

        // Create a Connectivity Solution record
        ISOC_Community_Centered_Connectivity__c solution = new ISOC_Community_Centered_Connectivity__c(
            Name = 'Test Connectivity Solution'
        );
        insert solution;

        // 2. Execute Method
        Test.startTest();
        ISOC_Community_Centered_Connectivity__c updatedSolution = 
            ISOC_ConnectivityManagerController.createWorkEngagementSolutionLink(solution.Id, parentWE.Id);
        Test.stopTest();

        // 3. Verify Results
        System.assertNotEquals(null, updatedSolution, 'The returned solution should not be null.');
        
        // Re-query from database to verify persistence
        ISOC_Community_Centered_Connectivity__c queriedSolution = [
            SELECT Id, ISOC_Work_Engagement__c 
            FROM ISOC_Community_Centered_Connectivity__c 
            WHERE Id = :solution.Id
        ];
        
        System.assertEquals(parentWE.Id, queriedSolution.ISOC_Work_Engagement__c, 
            'The Solution should be linked to the parent Work Engagement.');
    }

    @IsTest
    static void testCreateWorkEngagementSolutionLinkMissingIds() {
        // Test with null parameters to trigger the AuraHandledException
        Boolean caughtException = false;
        
        Test.startTest();
        try {
            ISOC_ConnectivityManagerController.createWorkEngagementSolutionLink(null, null);
        } catch (AuraHandledException e) {
            caughtException = true;
            
        }
        Test.stopTest();

        System.assert(caughtException, 'An AuraHandledException should have been thrown.');
    }

    
}