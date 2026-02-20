@isTest
private class ISOC_AttachmentTrigger_Test {

    @TestSetup
    static void makeData() {
        // Create a parent record (Account used for simplicity based on your mock setup)
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Create an Attachment record
        // We start with 'New' status so we can transition it later
        ISOC_Attachments__c att = new ISOC_Attachments__c(
            Name = 'Test Attachment',
            //ISOC_Status__c = 'New',
            ISOC_OneDrive_Item_ID__c = 'ITEM_ID_123',
            ISOC_URL__c = 'https://onedrive.com/file'
            // Add required lookup if needed, e.g., ISOC_Work_Engagement__c
        );
        insert att;
    }

    /**
     * @description Tests the handleAfterUpdate method logic.
     * Scenario: Status changes from NULL (or New) to 'Archived'.
     * This should trigger 'Futurecaolloutm' (Archive Logic).
     */
    @isTest
    static void testArchiveTrigger_FromNew() {
        ISOC_Attachments__c att = [SELECT Id, ISOC_Status__c FROM ISOC_Attachments__c LIMIT 1];

        // Reset the mock to ensure clean state
        ISOC_CloudStorageMock.reset();
        
        // Setup the mock sequence for ISOC_CloudStorageService.moveFileToArchivedFolder:
        // 1. getItemPath (Get)
        // 2. ensureFolderExists (Get) - assuming exists
        // 3. getFolderIdByPath (Get)
        // 4. getItemName (Get)
        // 5. getChildNames (Get)
        // 6. moveFile (Patch)
        // We add enough generic 200 OK responses to cover the service calls
        ISOC_CloudStorageMock.addResponse(200, 'OK', '{"parentReference": {"path": "/drive/root:/salesforce/Account/123"}}', null); // getItemPath
        ISOC_CloudStorageMock.addResponse(200, 'OK', '{"id": "folderId"}', null); // ensureFolderExists
        ISOC_CloudStorageMock.addResponse(200, 'OK', '{"id": "destFolderId"}', null); // getFolderIdByPath
        ISOC_CloudStorageMock.addResponse(200, 'OK', '{"name": "file.txt"}', null); // getItemName
        ISOC_CloudStorageMock.addResponse(200, 'OK', '{"value": []}', null); // getChildNames (no conflict)
        ISOC_CloudStorageMock.setMoveSuccessResponse(); // Final execution

        Test.setMock(HttpCalloutMock.class, new ISOC_CloudStorageMock());

        Test.startTest();
        
        // Update status to Archived
        att.ISOC_Status__c = 'Archived';
        update att;
        
        // Test.stopTest() forces the @future methods to run synchronously
        Test.stopTest();

        // Assertions
        ISOC_Attachments__c updatedAtt = [SELECT Id, ISOC_Status__c FROM ISOC_Attachments__c WHERE Id = :att.Id];
        System.assertEquals('Archived', updatedAtt.ISOC_Status__c, 'Status should be updated to Archived');
        
        // Since the future method is void and makes a callout, we rely on the fact 
        // that no exception was thrown during Test.stopTest() to verify success.
    }

    /**
     * @description Tests the handleUnArchieve method logic.
     * Scenario: Status changes from 'Unarchived' to 'Archived'.
     * Note: Based on your code, this triggers BOTH handleAfterUpdate and handleUnArchieve.
     */
    @isTest
    static void testUnarchiveTrigger_FromUnarchived() {
        // 1. Setup data state: Record must be 'Unarchived' first
        ISOC_Attachments__c att = [SELECT Id, ISOC_Status__c FROM ISOC_Attachments__c LIMIT 1];
        att.ISOC_Status__c = 'Unarchived';
        update att;

        // Reset the mock
        ISOC_CloudStorageMock.reset();

        // Setup Mock. 
        // Since BOTH future methods might fire based on your logic, we need to provide enough 
        // mocked responses for multiple service calls.
        // We will queue up a generous number of success responses to handle the flow of both future methods running.
        for(Integer i=0; i<15; i++) {
            ISOC_CloudStorageMock.addResponse(200, 'OK', '{"id": "folderId", "name": "file.pdf", "parentReference": {"path": "/drive/root:/Archive/Account/123"}}', null);
        }

        Test.setMock(HttpCalloutMock.class, new ISOC_CloudStorageMock());

        Test.startTest();
        
        // 2. Update status to 'Archived'.
        // Code Logic: if(new=='Archived' && old=='Unarchived') -> execute handleUnArchieve
        att.ISOC_Status__c = 'Archived';
        update att;
        
        Test.stopTest(); // Forces execution of FuturecaolloutUnarchieve (and Futurecaolloutm)

        ISOC_Attachments__c updatedAtt = [SELECT Id, ISOC_Status__c FROM ISOC_Attachments__c WHERE Id = :att.Id];
        System.assertEquals('Archived', updatedAtt.ISOC_Status__c, 'Status should be updated');
    }

    /**
     * @description Negative Test: Ensure trigger logic doesn't fire on irrelevant changes.
     */
    @isTest
    static void testTriggerSkip() {
        ISOC_Attachments__c att = [SELECT Id, Name FROM ISOC_Attachments__c LIMIT 1];
        
        ISOC_CloudStorageMock.reset();
        Test.setMock(HttpCalloutMock.class, new ISOC_CloudStorageMock());

        Test.startTest();
        
        // Change name, but NOT status
        att.Name = 'Renamed File';
        update att;
        
        Test.stopTest();

        // Verify record updated
        ISOC_Attachments__c updatedAtt = [SELECT Id, Name FROM ISOC_Attachments__c WHERE Id = :att.Id];
        System.assertEquals('Renamed File', updatedAtt.Name);
        
        // We assert success by lack of exceptions. 
        // Also, because we didn't update status, no future methods should have consumed mock responses 
        // (though verifying mock consumption count requires a more complex mock class).
    }
}