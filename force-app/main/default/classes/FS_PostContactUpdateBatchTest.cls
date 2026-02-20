@IsTest
private class FS_PostContactUpdateBatchTest {

    @TestSetup
    static void setupTestData() {
        // Create test contacts with FS_Suppress_Background_Comms__c set to true
        List<Contact> testContacts = new List<Contact>();
        for (Integer i = 0; i < 100; i++) {
            Boolean suppress = Math.mod(i, 5) == 0; // 1 true for every 5 records
            testContacts.add(new Contact(
                    FirstName = 'Test',
                    LastName = 'Contact ' + i,
                    MailingCountry = 'United States',
                    Email = 'test' + i + '@testcompany.com',
                    FS_Suppress_Background_Comms__c = suppress
            ));
        }
        insert testContacts;

    }

    @IsTest
    static void testBatchProcessing() {
        // Get the test contacts
        List<Contact> contacts = [
                SELECT Id
                FROM Contact
                WHERE FS_Suppress_Background_Comms__c = TRUE
        ];

        List<Id> contactIds = new List<Id>();
        for (Contact c : contacts) {
            contactIds.add(c.Id);
        }

        Test.startTest();
        FS_PostContactUpdateBatch batch = new FS_PostContactUpdateBatch(contactIds);
        Database.executeBatch(batch);
        Test.stopTest();

        // Verify results
        List<Contact> updatedContacts = [
                SELECT Id, FS_Suppress_Background_Comms__c
                FROM Contact
                WHERE Id IN :contactIds
        ];

        for (Contact c : updatedContacts) {
            System.assertEquals(false, c.FS_Suppress_Background_Comms__c,
                    'FS_Suppress_Background_Comms__c should be false');
        }
    }

    @IsTest
    static void testSchedulableExecution() {
        // Get test contacts
        List<Contact> contacts = [
                SELECT Id
                FROM Contact
                WHERE FS_Suppress_Background_Comms__c = TRUE
        ];

        List<Id> contactIds = new List<Id>();
        for (Contact c : contacts) {
            contactIds.add(c.Id);
        }

        Test.startTest();
        // Schedule the job
        FS_PostContactUpdateBatch scheduledBatch = new FS_PostContactUpdateBatch(contactIds);
        String cronExp = '0 0 23 * * ?';  // Schedule for 11 PM daily
        String jobId = System.schedule('Test Scheduled Job',
                cronExp,
                scheduledBatch);
        Test.stopTest();

        // Verify that the job was scheduled
        CronTrigger ct = [
                SELECT Id, CronExpression, TimesTriggered
                FROM CronTrigger
                WHERE Id = :jobId
        ];
        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
    }
}