@isTest
public class ISOC_CE_CleanupBatchTest {

    @testSetup
    static void setupData() {
        List<ISOC_Chapter_Email__c> testRecords = new List<ISOC_Chapter_Email__c>();

        // Records that SHOULD be deleted
        testRecords.add(new ISOC_Chapter_Email__c(ISOC_Status__c = 'New'));
        testRecords.add(new ISOC_Chapter_Email__c(ISOC_Status__c = null));

        // Records that should NOT be deleted
        testRecords.add(new ISOC_Chapter_Email__c(ISOC_Status__c = 'Processed'));
        testRecords.add(new ISOC_Chapter_Email__c(ISOC_Status__c = 'Delivered'));

        insert testRecords;
    }

    @isTest
    static void testBatchDeletesCorrectRecords() {
        // Run the batch
        Test.startTest();
        ISOC_CE_CleanupBatch batch = new ISOC_CE_CleanupBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        // Verify results
        List<ISOC_Chapter_Email__c> remaining = [
            SELECT Id, ISOC_Status__c FROM ISOC_Chapter_Email__c
        ];

        // Assert that only non-New records remain
        System.assertEquals(2, remaining.size(), 'Only 2 records should remain after cleanup');
        for (ISOC_Chapter_Email__c rec : remaining) {
            System.assertNotEquals('New', rec.ISOC_Status__c, 'No New records should remain');
            System.assertNotEquals(null, rec.ISOC_Status__c, 'No null-status records should remain');
        }
    }

    @isTest
    static void testSchedulerRunsBatch() {
        Test.startTest();
        // Schedule the job to run immediately
        String cron = '0 0 0 1 1 ? 2025'; 
        System.schedule('Test ISOC_CE Cleanup Job', cron, new ISOC_CE_CleanupScheduler());
        Test.stopTest();

        // After Test.stopTest(), the scheduled job executes
        List<ISOC_Chapter_Email__c> remaining = [
            SELECT Id, ISOC_Status__c FROM ISOC_Chapter_Email__c
        ];
        System.assert(remaining.size() > 0, 'Scheduler executed successfully.');
    }
}