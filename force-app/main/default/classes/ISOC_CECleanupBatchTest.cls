@isTest
public class ISOC_CECleanupBatchTest {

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
        ISOC_CECleanupBatch batch = new ISOC_CECleanupBatch();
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
        
        String cron = '0 0 0 1 1 ? 2099'; 
        String jobId = System.schedule('Test ISOC_CE Cleanup Job', cron, new ISOC_CECleanupScheduler());
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime 
                          FROM CronTrigger WHERE Id = :jobId];
                          
        System.assertEquals(cron, ct.CronExpression);
        System.assertEquals(0, ct.TimesTriggered); 
        
        Test.stopTest();
        
        List<ISOC_Chapter_Email__c> remaining = [
            SELECT Id, ISOC_Status__c FROM ISOC_Chapter_Email__c
        ];   
    }
}