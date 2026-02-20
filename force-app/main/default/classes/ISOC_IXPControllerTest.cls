@IsTest
public class ISOC_IXPControllerTest {

    @testSetup
    static void setupData() {

        // 1️⃣ Create Program (MASTER object)
        ISOC_Programs__c program = new ISOC_Programs__c(
            Name = 'Test Program'
        );
        insert program;

        // 2️⃣ Create Work Engagement (DETAIL → Program REQUIRED)
        ISOC_Work_Engagement__c workEngagement = new ISOC_Work_Engagement__c(
            Name = 'Test Work Engagement',
            ISOC_Program__c = program.Id
        );
        insert workEngagement;

        // 3️⃣ Create IXP (no required lookups)
        ISOC_IXP__c ixp = new ISOC_IXP__c(
            Name = 'Test IXP'
        );
        insert ixp;
    }

    // ---------------- SUCCESS CASE ----------------
    @IsTest
    static void testCreateWorkEngagementSolutionLink_Success() {

        ISOC_IXP__c ixp =
            [SELECT Id FROM ISOC_IXP__c LIMIT 1];

        ISOC_Work_Engagement__c workEngagement =
            [SELECT Id FROM ISOC_Work_Engagement__c LIMIT 1];

        Test.startTest();
        ISOC_IXPController.createWorkEngagementSolutionLink(
            ixp.Id,
            workEngagement.Id
        );
        Test.stopTest();

        ISOC_IXP__c updatedIxp = [
            SELECT ISOC_Work_Engagement__c
            FROM ISOC_IXP__c
            WHERE Id = :ixp.Id
        ];

        System.assertEquals(
            workEngagement.Id,
            updatedIxp.ISOC_Work_Engagement__c,
            'IXP should be linked to Work Engagement'
        );
    }

    // ---------------- NULL IXP ID ----------------
    @IsTest
    static void testNullIxpId() {

        ISOC_Work_Engagement__c workEngagement =
            [SELECT Id FROM ISOC_Work_Engagement__c LIMIT 1];

        Test.startTest();
        try {
            ISOC_IXPController.createWorkEngagementSolutionLink(
                null,
                workEngagement.Id
            );
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }

    // ---------------- NULL WORK ENGAGEMENT ----------------
    @IsTest
    static void testNullParentWorkEngagementId() {

        ISOC_IXP__c ixp =
            [SELECT Id FROM ISOC_IXP__c LIMIT 1];

        Test.startTest();
        try {
            ISOC_IXPController.createWorkEngagementSolutionLink(
                ixp.Id,
                null
            );
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }
}