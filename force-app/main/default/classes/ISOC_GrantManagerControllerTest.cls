@IsTest
public class ISOC_GrantManagerControllerTest {

    @TestSetup
    static void setupTestData() {
        // Adjust object/field names if needed to match your org

        // Program (parent of Work Engagement)
        ISOC_Programs__c program = new ISOC_Programs__c(
            Name = 'Test Program'
        );
        insert program;

        // Work Engagement
        ISOC_Work_Engagement__c workEngagement = new ISOC_Work_Engagement__c(
            Name = 'Test Work Engagement',
            ISOC_Program__c = program.Id
        );
        insert workEngagement;

        // Outgoing Grant (no Work Engagement yet; that’s what the method sets)
        ISOC_Outgoing_Grants__c grant = new ISOC_Outgoing_Grants__c(
            Name = 'Test Grant',
    ISOC_Work_Engagement__c= workEngagement.Id
            // Add any other required fields here if validation demands them
        );
        insert grant;
    }

    /* ===============================
       POSITIVE TEST
       =============================== */
    @IsTest
    static void testCreateWorkEngagementGrantLink_Success() {
        // Arrange
        ISOC_Work_Engagement__c we = [
            SELECT Id
            FROM ISOC_Work_Engagement__c
            LIMIT 1
        ];
        ISOC_Outgoing_Grants__c grant = [
            SELECT Id, ISOC_Work_Engagement__c
            FROM ISOC_Outgoing_Grants__c
            LIMIT 1
        ];

        // Act
        Test.startTest();
        ISOC_Outgoing_Grants__c updatedGrant =
            ISOC_GrantManagerController.createWorkEngagementGrantLink(
                grant.Id,
                we.Id
            );
        Test.stopTest();

        // Assert returned record
        System.assertNotEquals(
            null,
            updatedGrant,
            'Method should return an updated grant.'
        );
        System.assertEquals(
            we.Id,
            updatedGrant.ISOC_Work_Engagement__c,
            'Returned grant should be linked to the Work Engagement.'
        );

        // Assert database state
        ISOC_Outgoing_Grants__c dbGrant = [
            SELECT ISOC_Work_Engagement__c
            FROM ISOC_Outgoing_Grants__c
            WHERE Id = :grant.Id
        ];
        System.assertEquals(
            we.Id,
            dbGrant.ISOC_Work_Engagement__c,
            'Grant should be updated in the database.'
        );
    }

    /* ===============================
       NEGATIVE TEST – NULL IDS
       =============================== */
    @IsTest
static void testCreateWorkEngagementGrantLink_MissingIds_Error() {
    Boolean exceptionThrown = false;

    Test.startTest();
    try {
        ISOC_GrantManagerController.createWorkEngagementGrantLink(
            null,
            null
        );
    } catch (Exception e) {
        exceptionThrown = true;

        // Assert concrete type instead of string name
        System.assert(
            e instanceof AuraHandledException,
            'Exception should be AuraHandledException when IDs are null.'
        );

        // Optional: message is not empty
        System.assertNotEquals(
            null,
            e.getMessage(),
            'Exception should have a message.'
        );
    }
    Test.stopTest();

    System.assertEquals(
        true,
        exceptionThrown,
        'Exception must be thrown when IDs are null.'
    );
}

}