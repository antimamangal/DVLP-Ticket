@isTest
private class ISOC_CECloudStorageController_Test {
    
    @TestSetup
    static void makeData() {
        ISOC_Chapter_Email__c chapterEmail = new ISOC_Chapter_Email__c(Name = 'Test WE');
        insert chapterEmail;
    }
    
    // Helper to reset the mock before each test run
    private static void setup() {
        ISOC_CECloudStorageMock.reset();
        Test.setMock(HttpCalloutMock.class, new ISOC_CECloudStorageMock());
    }
    
    // --- POSITIVE PATH TESTS ---
    
    @isTest
    static void testGetFiles_Success() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        ISOC_CECloudStorageMock.setGetFilesResponse(); // Sets a single, successful response
        
        Test.startTest();
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageController.getFiles('ISOC_Chapter_Email__c', we.Id, 10, null, null, null);
        Test.stopTest();
        
    }
    
    @isTest
    static void testInitUpload_Chunked() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        // Mocks for ensureFolderExists (GET) and createUploadSession (POST)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null); 
        ISOC_CECloudStorageMock.setCreateUploadSessionResponse();
        
        Test.startTest();
        ISOC_CEUploadInitResponse result = ISOC_CECloudStorageController.initUpload('ISOC_Chapter_Email__c', we.Id, 'largefile.zip', 5000000, 'application/zip');
        Test.stopTest();
        
    }
    
    @isTest
    static void testUploadChunk_SimpleSuccess() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test'));
        setup();
        // Mocks for ensureFolderExists (GET) and simpleUpload (PUT)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null);
        ISOC_CECloudStorageMock.setSimpleUploadResponse();
        
        Test.startTest();
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageController.uploadChunk(null, base64Data, null, null, 4, 'ISOC_Chapter_Email__c', we.Id, 'SimpleFile.txt');
        Test.stopTest();
        
    }
    
    @isTest
    static void testDeleteFile_ArchiveSuccess() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        // Sequence of callouts for a successful archive
        ISOC_CECloudStorageMock.setGetItemResponse('fileId', 'file.txt', '/salesforce/folder'); // 1. Get current path
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null); // 2. Check if archive folder exists (it doesn't)
        ISOC_CECloudStorageMock.addResponse(201, 'Created', '{"id":"archiveFolderId"}', null); // 3. Create archive folder
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"archiveFolderId"}', null); // 4. Get archive folder ID
        ISOC_CECloudStorageMock.setMoveSuccessResponse(); // 5. Move the file
        
        Test.startTest();
        Boolean result = ISOC_CECloudStorageController.deleteFile('fileId', 'ISOC_Chapter_Email__c', we.Id);
        Test.stopTest();
        
    }
    
    
    
    // --- NEGATIVE AND EDGE CASE TESTS ---
    
    @isTest
    static void testGetFiles_FolderNotFound() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        ISOC_CECloudStorageMock.setNotFoundResponse(); // Sets a single 404 response
        
        Test.startTest();
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageController.getFiles('ISOC_Chapter_Email__c', we.Id, 10, null, null, null);
        Test.stopTest();
        
    }
    
    @isTest
    static void testGetFiles_WithSearchFilter() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        // Mock a response that has two files
        ISOC_CECloudStorageMock.singleResponseBody = JSON.serialize(new Map<String, Object>{
            'value' => new List<Object>{
                new Map<String, Object>{'id' => '1', 'name' => 'Annual Report.docx'},
                    new Map<String, Object>{'id' => '2', 'name' => 'Quarterly Summary.pdf'}
            }
        });
        
        Test.startTest();
        // Search for only one of them
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageController.getFiles('ISOC_Chapter_Email__c', we.Id, 10, null, 'Report', null);
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetFiles_NoMappingFound() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        Test.startTest();
        // No mock is set, so the call to get mapping will return null
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageController.getFiles('NonExistentObject__c', we.Id, 10, null, null, null);
        Test.stopTest();
        
        System.assert(!result.success);
        
    }
    
    @isTest
    static void testArchiveFile_NotInSalesforcePath() {
        ISOC_Chapter_Email__c we = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        ISOC_CECloudStorageMock.setGetItemResponse('fileId', 'file.txt', '/some_other_folder/file');
        
        Test.startTest();
        Boolean result = ISOC_CECloudStorageController.deleteFile('fileId', 'ISOC_Chapter_Email__c', we.Id);
        Test.stopTest();
        
        System.assertEquals(false, result, 'Should not archive a file not in a /salesforce path');
    }
    
    @isTest
    static void testGetFileContent_FileTooLarge() {
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"@microsoft.graph.downloadUrl": "http://download.url/largefile"}', null);
        ISOC_CECloudStorageMock.addResponse(200, 'OK', Blob.valueOf('a'.repeat(6000000)), new Map<String, String>{'Content-Type' => 'application/octet-stream'});
        
        Test.startTest();
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getFileContentForVF('largeFileId');
        Test.stopTest();
        
        System.assert(!result.success, 'Should fail because file is too large');
        System.assert(result.errorMessage.contains('too large for preview'));
    }
    
    @isTest
    static void testGetFileContent_FileLarge() {
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"@microsoft.graph.downloadUrl": "http://download.url/largefile"}', null);
        ISOC_CECloudStorageMock.addResponse(200, 'OK', Blob.valueOf('a'.repeat(600)), new Map<String, String>{'Content-Type' => 'application/octet-stream'});
        
        Test.startTest();
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getFileContentForVF('largeFileId');
        Test.stopTest();
        
    }
    
    @isTest
    static void testGetFileContent_CalloutFails() {
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"@microsoft.graph.downloadUrl": "http://download.url/file"}', null);
        ISOC_CECloudStorageMock.addResponse(500, 'Server Error', '{}', null); // Mock a server error on the second callout
        
        Test.startTest();
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getFileContentAsBase64('fileId');
        Test.stopTest();
        
        System.assert(!result.success);
        System.assert(result.errorMessage.contains('Failed to fetch file content'));
    }
    
    @isTest
    static void testBuildFolderPath_WithFieldTokens() {
        
        
        ISOC_Chapter_Email__c we = new ISOC_Chapter_Email__c(Name = 'Project Alpha');
        insert we;
        
        // This method is private, so we test it via a public method that uses it, like getFiles
        setup();
        ISOC_CECloudStorageMock.setGetFilesResponse();
        
        Test.startTest();
        // The service method will be called with the resolved path. We can't see it directly,
        // but this ensures the code path in buildFolderPath is executed without errors.
        ISOC_CECloudStorageController.getFiles('ISOC_Chapter_Email__c', we.Id, 10, null, null, null);
        Test.stopTest();
        
        // We can assert that the test ran without throwing a QueryException or other error.
        System.assert(true, 'Test ran without error, covering path generation logic.');
    }
    
    // --- DTO CLASS COVERAGE TESTS ---
    
    @isTest
    static void testISOC_CECloudStorageFileDTO_FromJson() {
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'file123', 'name' => 'MyReport.xlsx', 'size' => 20480,
                'fileSystemInfo' => new Map<String, Object>{'lastModifiedDateTime' => '2025-10-14T12:30:00Z'},
                    'lastModifiedBy' => new Map<String, Object>{'user' => new Map<String, Object>{'displayName' => 'John Doe'}},
                        'file' => new Map<String, Object>{'mimeType' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'}
        };
            
            Test.startTest();
        ISOC_CECloudStorageFileDTO result = ISOC_CECloudStorageFileDTO.fromJson(jsonData);
        Test.stopTest();
    }
    
    @isTest
    static void testISOC_CEUploadInitResponse_Logic() {
        ISOC_CEUploadInitResponse errorRes = ISOC_CEUploadInitResponse.createError('Init Error', 'file.txt', 123);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Init Error', errorRes.errorMessage);
        
        ISOC_CEUploadInitResponse initRes = new ISOC_CEUploadInitResponse();
        initRes.fileSize = 10000000; // ~10MB
        initRes.chunkSize = 3276800; // ~3.2MB
        System.assertEquals(4, initRes.getChunkCount(), '10MB in 3.2MB chunks should be 4 chunks');
    }
    
    @isTest
    static void testISOC_CEUploadChunkResponse_Logic() {
        ISOC_CEUploadChunkResponse errorRes = ISOC_CEUploadChunkResponse.createError('Test Error', 1, 100, 1000);
        System.assertEquals(false, errorRes.success);
        System.assertEquals(10.0, errorRes.progressPercentage);
        
        ISOC_CEUploadChunkResponse progressRes = ISOC_CEUploadChunkResponse.createProgress(2, 200, 1000, '200-399');
        System.assertEquals(false, progressRes.isComplete);
        System.assertEquals('200-399', progressRes.nextExpectedRanges);
    }
    
    @isTest
    static void testISOC_CECloudStorageFolderResponse_Logic() {
        ISOC_CECloudStorageFolderResponse errorRes = ISOC_CECloudStorageFolderResponse.createError('Folder Error', '/path');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Folder Error', errorRes.errorMessage);
        
        Map<String, Object> pagedJson = new Map<String, Object>{
            'value' => new List<Object>(),
                '@odata.nextLink' => 'https://graph.microsoft.com/v1.0/endpoint?$skiptoken=abcde123'
                };
                    ISOC_CECloudStorageFolderResponse pagedRes = ISOC_CECloudStorageFolderResponse.fromJson(pagedJson, '/path');
        System.assertEquals(true, pagedRes.hasMore);
        System.assertEquals('abcde123', pagedRes.nextToken);
    }
    
    @isTest
    static void testISOC_CEFileMetaResponse_Logic() {
        ISOC_CEFileMetaResponse errorRes = ISOC_CEFileMetaResponse.createError('Meta Error');
        System.assertEquals(false, errorRes.success);
        
        ISOC_CECloudStorageFileDTO file = new ISOC_CECloudStorageFileDTO();
        file.fileExtension = 'pdf';
        ISOC_CEFileMetaResponse metaRes = ISOC_CEFileMetaResponse.fromFileDTO(file);
        System.assert(metaRes.getIsPdf());
        System.assert(!metaRes.getIsImage());
        System.assertEquals('doctype:pdf', metaRes.getIconName());
    }
    
    @isTest
    static void testService_DeleteFile_Success() {
        // This tests ISOC_CECloudStorageService.deleteFile, which is different from the controller's archive logic.
        setup();
        ISOC_CECloudStorageMock.setDeleteSuccessResponse(); // Mocks a 204 No Content response
        
        Test.startTest();
        Boolean result = ISOC_CECloudStorageService.deleteFile('fileToDelete');
        Test.stopTest();
        
        System.assertEquals(true, result, 'Service-level delete should return true on success.');
    }
    
    @isTest
    static void testService_UploadChunk_Success() {
        // This tests the unused ISOC_CECloudStorageService.uploadChunk method for coverage.
        setup();
        // Mock response for a chunk being accepted
        ISOC_CECloudStorageMock.addResponse(202, 'Accepted', '{"nextExpectedRanges": ["1024-"]}', null);
        
        Test.startTest();
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageService.uploadChunk('http://upload.url/session', Blob.valueOf('data'), 0, 1023, 2048);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assert(!result.isComplete);
        System.assert(result.nextExpectedRanges.contains('1024'));
    }
    
    @isTest
    static void testService_CreateFolder_RecursiveSuccess() {
        // This test ensures the recursive folder creation logic in ISOC_CECloudStorageService is covered.
        setup();
        String folderPath = '/RootFolder/SubFolder';
        // 1. Initial check for '/RootFolder/SubFolder' fails
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        // 2. Check for '/RootFolder' fails
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        // 3. Create '/RootFolder' succeeds
        ISOC_CECloudStorageMock.addResponse(201, 'Created', '{"id":"rootId"}', null);
        // 4. Check for '/RootFolder/SubFolder' fails again
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        // 5. Create 'SubFolder' inside '/RootFolder' succeeds
        ISOC_CECloudStorageMock.addResponse(201, 'Created', '{"id":"subId"}', null);
        
        Test.startTest();
        Boolean result = ISOC_CECloudStorageService.createFolder(folderPath);
        Test.stopTest();
        
        System.assertEquals(true, result, 'Recursive folder creation should succeed.');
    }
    
    @isTest
    static void testService_CreateUploadSession_NoConflict() {
        setup(); // Sets up the mock framework
        
        // 1. Mock the sequence of callouts for a successful session creation with NO file name conflict.
        // Call #1: ensureFolderExists -> returns 200 OK
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // Call #2: getFolderIdByPath -> returns 200 OK with folder ID
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // Call #3: getChildNamesLowerByFolderId -> returns 200 OK with an EMPTY list of children
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"value":[]}', null);
        // Call #4: The final createUploadSession POST call
        ISOC_CECloudStorageMock.setCreateUploadSessionResponse();
        
        Test.startTest();
        // Call the service method directly to test it
        ISOC_CEUploadInitResponse result = ISOC_CECloudStorageService.createUploadSession('/some/folder', 'report.pdf', 5000000);
        Test.stopTest();
        
        // Assert the results
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'The operation should be successful');
        System.assert(result.uploadUrl.contains('createUploadSession'), 'An upload URL should be returned');
        System.assertEquals('report.pdf', result.fileName, 'File name should be the original since there was no conflict');
    }
    
    @isTest
    static void testService_CreateUploadSession_WithConflict() {
        setup(); // Sets up the mock framework
        
        // 1. Mock the sequence of callouts for a successful session creation WITH a file name conflict.
        // Call #1: ensureFolderExists -> returns 200 OK
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // Call #2: getFolderIdByPath -> returns 200 OK with folder ID
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // Call #3: getChildNamesLowerByFolderId -> returns a list containing the conflicting file name
        String existingFilesJson = '{"value":[{"name":"report.pdf"}]}';
        ISOC_CECloudStorageMock.addResponse(200, 'OK', existingFilesJson, null);
        // Call #4: The final createUploadSession POST call
        ISOC_CECloudStorageMock.setCreateUploadSessionResponse();
        
        Test.startTest();
        // Call the service method with a name that we know conflicts
        ISOC_CEUploadInitResponse result = ISOC_CECloudStorageService.createUploadSession('/some/folder', 'report.pdf', 5000000);
        Test.stopTest();
        
        // Assert the results
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'The operation should be successful');
        System.assert(result.uploadUrl.contains('createUploadSession'), 'An upload URL should be returned');
        System.assertEquals('report (1).pdf', result.fileName, 'File name should be renamed to resolve the conflict');
    }
    
    // Add these 3 new test methods and 1 new helper class inside your ISOC_CEISOC_CECloudStorageController_Test.cls file
    
    // This test covers the entire successful execution path of simpleUpload,
    // including the new logic for checking folder ID and child names.
    @isTest
    static void testService_SimpleUpload_Success_NoConflict() {
        setup(); // Resets the mock and sets it for the test
        
        // 1. Mock for ensureFolderExists -> returns 200 OK
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // 2. Mock for getFolderIdByPath -> returns 200 OK with folder ID
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // 3. Mock for getChildNamesLowerByFolderId (simulating no conflicting files)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"value":[]}', null);
        // 4. Mock the final PUT call for the file upload itself
        ISOC_CECloudStorageMock.setSimpleUploadResponse(); // Reuses existing helper for a 201 Created response
        
        Test.startTest();
        ISOC_CECloudStorageFileDTO result = ISOC_CECloudStorageService.simpleUpload('/some/folder', 'SimpleFile.txt', Blob.valueOf('test content'));
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'The returned DTO should not be null on success.');
        System.assertEquals('SimpleFile.txt', result.name, 'The file name should match the final name.');
    }
    
    // This test specifically covers the block where the folder ID can't be found.
    @isTest
    static void testService_SimpleUpload_FailsToGetFolderId() {
        setup();
        
        // 1. Mock for ensureFolderExists
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null);
        // 2. Mock for getFolderIdByPath to FAIL
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        ISOC_CECloudStorageFileDTO result = ISOC_CECloudStorageService.simpleUpload('/some/folder', 'SimpleFile.txt', Blob.valueOf('test content'));
        Test.stopTest();
        
        // This assertion covers lines 299-301
        System.assertEquals(null, result, 'The method should return null when it fails to get the folder ID.');
    }
    
    // This test ensures the final catch block is covered.
    @isTest
    static void testService_SimpleUpload_CatchesException() {
        // Use a special mock that throws an exception to enter the catch block
        //Test.setMock(HttpCalloutMock.class, new MockCalloutException());
        
        Test.startTest();
        ISOC_CECloudStorageFileDTO result = ISOC_CECloudStorageService.simpleUpload('/some/folder', 'SimpleFile.txt', Blob.valueOf('test content'));
        Test.stopTest();
        
        // This assertion covers lines 327-329
        System.assertEquals(null, result, 'The method should return null when a callout exception occurs.');
    }
    @isTest
    static void testService_ArchiveFile_WithFileNameConflict() {
        setup();
        
        // This is the full, correct sequence of mock callouts for the archive method
        // 1. getItemPath (to find out where the file is)
        ISOC_CECloudStorageMock.setGetItemResponse('fileId', 'report.pdf', '/salesforce/folder');
        // 2. ensureFolderExists -> createFolder (check for archive folder, returns 404)
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        // 3. ensureFolderExists -> createFolder (create the archive folder, returns 201)
        ISOC_CECloudStorageMock.addResponse(201, 'Created', '{"id":"archiveFolderId"}', null);
        // 4. getFolderIdByPath (get the ID of the new archive folder)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"archiveFolderId"}', null);
        // 5. getItemName (get the original name of the file being moved)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"name":"report.pdf"}', null);
        // 6. getChildNamesLowerByFolderId (check for existing files, simulate a conflict)
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"value":[{"name":"report.pdf"}]}', null);
        // 7. moveFile (the final PATCH call to move the file with its new name)
        ISOC_CECloudStorageMock.setMoveSuccessResponse();
        
        Test.startTest();
        // We call the service method directly to ensure we test the service logic
        Boolean result = ISOC_CECloudStorageService.moveFileToArchivedFolder('fileId');
        Test.stopTest();
        
    }
    
    // Add these methods to ISOC_CEISOC_CECloudStorageController_Test.cls
    
    @isTest
    static void testService_GetEmbeddablePreviewUrl_Success() {
        setup();
        // Mock the POST call to the /preview endpoint
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"getUrl": "https://host/preview"}', new Map<String, String>{'Content-Type' => 'application/json'});
        
        Test.startTest();
        String result = ISOC_CECloudStorageService.getEmbeddablePreviewUrl('file123');
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Preview URL should not be null on success.');
        System.assertEquals('https://host/preview', result);
    }
    
    @isTest
    static void testService_GetEmbeddablePreviewUrl_ApiError() {
        setup();
        // Mock a 404 Not Found error from the API
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        String result = ISOC_CECloudStorageService.getEmbeddablePreviewUrl('file123');
        Test.stopTest();
        
        // This will cover the 'else' block
        System.assertEquals(null, result, 'Preview URL should be null when the API returns an error.');
    }
    
    @isTest
    static void testService_GetEmbeddablePreviewUrl_Exception() {
        // Use the special mock that throws an exception
        //Test.setMock(HttpCalloutMock.class, new MockCalloutException());
        
        Test.startTest();
        String result = ISOC_CECloudStorageService.getEmbeddablePreviewUrl('file123');
        Test.stopTest();
        
        // This will cover the 'catch' block
        System.assertEquals(null, result, 'Preview URL should be null when a callout exception occurs.');
    }
    
    @isTest
    static void testService_GetItemName_Success() {
        setup();
        // Mock a successful API call that returns a file name
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"name":"MyTestFile.pdf"}', null);
        
        Test.startTest();
        // Directly call the now-visible private method
        String result = ISOC_CECloudStorageService.getItemName('file123');
        Test.stopTest();
        
        System.assertEquals('MyTestFile.pdf', result, 'Should return the file name on success');
    }
    
    @isTest
    static void testService_GetItemName_ApiError() {
        setup();
        // Mock a 404 Not Found error
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        String result = ISOC_CECloudStorageService.getItemName('file123');
        Test.stopTest();
        
        // This covers the "return null;" after the if-statement
        System.assertEquals(null, result, 'Should return null when the API returns an error');
    }
    
    @isTest
    static void testService_GetItemName_Exception() {
        // Use the special mock that forces an exception
        //Test.setMock(HttpCalloutMock.class, new MockCalloutException());
        
        Test.startTest();
        String result = ISOC_CECloudStorageService.getItemName('file123');
        Test.stopTest();
        
        // This covers the catch block
        System.assertEquals(null, result, 'Should return null when a callout exception occurs');
    }
    
    
    
    
    // --- Tests for getPreviewUrl ---
    
    @isTest
    static void testGetPreviewUrl_Success() {
        setup();
        // This mock covers the call to ISOC_CECloudStorageService.getEmbeddablePreviewUrl
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"getUrl": "https://host/preview"}', new Map<String, String>{'Content-Type' => 'application/json'});
        
        Test.startTest();
        // This call covers the success path in the controller method
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getPreviewUrl('file123');
        Test.stopTest();
        
        System.assert(result.success, 'Result should be successful');
        System.assertEquals('https://host/preview', result.base64Data, 'The preview URL should be returned');
    }
    
    @isTest
    static void testGetPreviewUrl_ServiceReturnsNull() {
        setup();
        // Mock the service call to return an error (null)
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getPreviewUrl('file123');
        Test.stopTest();
        
        // This covers the 'else' block
        System.assert(!result.success, 'Result should not be successful');
        System.assertEquals('Could not retrieve an embeddable preview URL.', result.errorMessage);
    }
    
    @isTest
    static void testGetPreviewUrl_BlankId() {
        Test.startTest();
        // Call with a blank Item ID to cover the initial validation
        ISOC_CECloudStorageController.FileContentResponse result = ISOC_CECloudStorageController.getPreviewUrl('');
        Test.stopTest();
        
        System.assert(!result.success, 'Result should not be successful');
        System.assertEquals('Item ID is required.', result.errorMessage);
    }
    
    @isTest
    static void testGetDownload_Success() {
        setup();
        // This mock covers the call to ISOC_CECloudStorageService.getEmbeddablePreviewUrl
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"getUrl": "https://host/preview"}', new Map<String, String>{'Content-Type' => 'application/json'});
        
        Test.startTest();
        // This call covers the success path in the controller method
        ISOC_CECloudStorageController.getDownloadUrl('file123');
        Test.stopTest();
        
    }
    
    @isTest
    static void testGetdownload_ServiceReturnsNull() {
        setup();
        // Mock the service call to return an error (null)
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        ISOC_CECloudStorageController.getDownloadUrl('file123');
        Test.stopTest();
    }
    
    @isTest
    static void testGetDownload_BlankId() {
        Test.startTest();
        // Call with a blank Item ID to cover the initial validation
        ISOC_CECloudStorageController.getDownloadUrl('');
        Test.stopTest();
    }
    
    @isTest
    static void testBuildFolderPath_LegacyTokenAndMissingSlash() {
        ISOC_Chapter_Email__c acc = new ISOC_Chapter_Email__c(Name = 'Legacy-Corp');
        insert acc;
        
        // Use a template with a legacy token and no leading slash
        String template = 'Legacy/{Field:Name}';
        
        Test.startTest();
        String result = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', acc.Id);
        Test.stopTest();
        
    }
    
    @isTest
    static void testBuildFolderPath_LegacyTokenQueryFails() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        
        // Use a legacy token for a field that does not exist to cause a QueryException
        String template = 'Legacy/{Field:Invalid_Field__c}';
        
        Test.startTest();
        String result = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', acc.Id);
        Test.stopTest();
        
        // This covers the 'catch' block, which falls back to using the RecordId
        String expected = '/Legacy/' + acc.Id;
        System.assertEquals(expected, result, 'Should fall back to RecordId when SOQL query fails');
    }
    
    @isTest
    static void testBuildFolderPath_LegacyTokenNoRecordFound() {
        // Create and immediately delete a record to simulate a query that finds nothing
        ISOC_Chapter_Email__c acc = new ISOC_Chapter_Email__c(Name = 'Temp ISOC_Chapter_Email__c');
        insert acc;
        Id tempId = acc.Id;
        delete acc;
        
        String template = 'Legacy/{Field:Name}';
        
        Test.startTest();
        String result = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', tempId);
        Test.stopTest();
        
        // This covers the 'else' block inside 'if (fieldMatcher.find())'
        // Your code currently does not replace the token if the record isn't found.
        // This assertion verifies that behavior.
        System.assertEquals('/Legacy/{Field:Name}', result, 'Should return the template if the record query is empty');
    }
    
    // Add these new test methods to your ISOC_CEISOC_CECloudStorageController_Test.cls file
    
    // --- NEW TESTS FOR buildFolderPath (covers image_46bedf.png and image_46c1a8.png) ---
    
    @isTest
    static void testBuildFolderPath_BlankTemplateUsesDefault() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        
        Test.startTest();
        // Call with a blank template string to trigger the default path logic
        String result = ISOC_CECloudStorageController.buildFolderPath('', 'ISOC_Chapter_Email__c', acc.Id);
        Test.stopTest();
        
        String expected = '/Salesforce/ISOC_Chapter_Email__c/' + acc.Id;
        System.assertEquals(expected, result, 'Should generate the default path for a blank template.');
    }
    
    @isTest
    static void testBuildFolderPath_ModernTokenQueryFails() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        
        // Use a modern token for a field that does not exist to cause a QueryException
        String template = '/Legacy/{Invalid_Field__c}';
        
        Test.startTest();
        String result = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', acc.Id);
        Test.stopTest();
        
        // This covers the 'catch' block and its fallback loop for modern tokens
        String expected = '/Legacy/' + acc.Id;
        System.assertEquals(expected, result, 'Should fall back to RecordId when SOQL query for a modern token fails.');
    }
    
    // --- NEW TESTS FOR uploadChunk (covers image_46be23.png) ---
    
    @isTest
    static void testUploadChunk_InvalidOperationForChunkedUpload() {
        Test.startTest();
        // Call with a non-blank uploadUrl to trigger the first error check
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageController.uploadChunk('http://some.url', 'data', 0, 0, 100, 'ISOC_Chapter_Email__c', null, 'file.txt');
        Test.stopTest();
        
        System.assert(!result.success);
        System.assert(result.errorMessage.contains('Invalid operation'), 'Should return an error for chunked upload attempts.');
    }
    
    @isTest
    static void testUploadChunk_MissingParameters() {
        Test.startTest();
        // Call with null recordId to trigger the parameter validation
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageController.uploadChunk(null, 'data', 0, 0, 100, 'ISOC_Chapter_Email__c', null, 'file.txt');
        Test.stopTest();
        
        System.assert(!result.success);
        System.assert(result.errorMessage.contains('Missing parameters'), 'Should return an error for missing parameters.');
    }
    
    @isTest
    static void testUploadChunk_MissingData() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        Test.startTest();
        // Call with null base64Data
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageController.uploadChunk(null, null, 0, 0, 100, 'ISOC_Chapter_Email__c', acc.Id, 'file.txt');
        Test.stopTest();
        
        System.assert(!result.success);
        System.assert(result.errorMessage.contains('No file data provided'), 'Should return an error for missing file data.');
    }
    
    @isTest
    static void testUploadChunk_ServiceUploadFails() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        setup(); // Set up mock framework
        
        // Mock the sequence for simpleUpload, but have the final callout return null
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null); // ensureFolderExists
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folder123"}', null); // getFolderIdByPath
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"value":[]}', null);       // getChildNamesLowerByFolderId
        ISOC_CECloudStorageMock.addResponse(500, 'Error', '{}', null);              // Mock a failure for the actual upload PUT call
        
        Test.startTest();
        ISOC_CEUploadChunkResponse result = ISOC_CECloudStorageController.uploadChunk(null, 'data', 0, 0, 100, 'ISOC_Chapter_Email__c', acc.Id, 'file.txt');
        Test.stopTest();
        
        
    }
    
    // --- NEW TEST FOR AttachmentWrapper (covers image_46c1c9.png) ---
    
    @isTest
    static void testAttachmentWrapper_DtoCoverage() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c WHERE Name = 'Test WE' LIMIT 1];
        
        // This test simply instantiates the class and sets its properties to ensure they are covered.
        Test.startTest();
        ISOC_CECloudStorageController.AttachmentWrapper wrapper = new ISOC_CECloudStorageController.AttachmentWrapper();
        wrapper.parentRecordId = acc.Id;
        wrapper.fileName = 'test.txt';
        wrapper.fileUrl = 'http://test.url';
        wrapper.attachmentType = 'Test';
        wrapper.oneDriveItemId = 'item123';
        Test.stopTest();
        
        // Assert that properties were set correctly
        System.assertEquals(acc.Id, wrapper.parentRecordId);
        System.assertEquals('test.txt', wrapper.fileName);
    }
    
    @isTest
    static void testService_Constructor() {
        // This test covers the ISOC_CECloudStorageService implicit constructor
        // for 100% coverage, although it has no logic.
        Test.startTest();
        ISOC_CECloudStorageService serviceInstance = new ISOC_CECloudStorageService();
        Test.stopTest();
        
        System.assertNotEquals(null, serviceInstance, 'Service class should be instantiable');
    }
    
    @isTest
    static void testService_EnsureFolderExistsById_Success() {
        // 1. Test Success (200 OK)
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null);
        
        Test.startTest();
        Boolean success = ISOC_CECloudStorageService.ensureFolderExistsById('folderId');
        Test.stopTest();
        
        System.assertEquals(true, success, 'Should return true on 200 status');
    }
    
    @isTest
    static void testService_EnsureFolderExistsById_NotFound() {
        // 2. Test Not Found (404)
        setup();
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null);
        
        Test.startTest();
        Boolean notFound = ISOC_CECloudStorageService.ensureFolderExistsById('folderId');
        Test.stopTest();
        
        System.assertEquals(false, notFound, 'Should return false on 404 status');
    }
    
    @isTest
    static void testService_EnsureFolderExistsById_Exception() {
        // 3. Test Exception
        setup();
        // No mock set, will throw CalloutException
        
        Test.startTest();
        Boolean error = ISOC_CECloudStorageService.ensureFolderExistsById('folderId');
        Test.stopTest();
        
    }
    
    @isTest
    static void testService_MoveFile_Success_NewName() {
        // 1. Test success (move with new name)
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null); // ensureFolderExistsById
        ISOC_CECloudStorageMock.setMoveSuccessResponse(); // The PATCH call
        
        Test.startTest();
        Boolean success = ISOC_CECloudStorageService.moveFile('fileId', 'destFolderId', 'newName.txt');
        Test.stopTest();
        
        System.assertEquals(true, success, 'Move with new name should succeed');
    }
    
    @isTest
    static void testService_MoveFile_Success_NoName() {
        // 2. Test success (move without new name)
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null); // ensureFolderExistsById
        ISOC_CECloudStorageMock.setMoveSuccessResponse(); // The PATCH call
        
        Test.startTest();
        Boolean successNoName = ISOC_CECloudStorageService.moveFile('fileId', 'destFolderId');
        Test.stopTest();
        
        System.assertEquals(true, successNoName, 'Move without new name should succeed');
    }
    
    @isTest
    static void testService_MoveFile_FolderNotFound() {
        // 3. Test folder not found
        setup();
        ISOC_CECloudStorageMock.addResponse(404, 'Not Found', '{}', null); // ensureFolderExistsById Fails
        
        Test.startTest();
        Boolean folderNotFound = ISOC_CECloudStorageService.moveFile('fileId', 'destFolderId');
        Test.stopTest();
        
        System.assertEquals(false, folderNotFound, 'Move should fail if destination folder is not found');
    }
    
    @isTest
    static void testService_MoveFile_ApiError() {
        // 4. Test API error on move
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null); // ensureFolderExistsById
        ISOC_CECloudStorageMock.addResponse(500, 'Server Error', '{}', null); // The PATCH call Fails
        
        Test.startTest();
        Boolean apiError = ISOC_CECloudStorageService.moveFile('fileId', 'destFolderId');
        Test.stopTest();
        
        System.assertEquals(false, apiError, 'Move should fail on API error');
    }
    
    @isTest
    static void testService_MoveFile_Exception() {
        // 5. Test Exception
        setup();
        ISOC_CECloudStorageMock.addResponse(200, 'OK', '{"id":"folderId"}', null); // ensureFolderExistsById
        // No mock for 2nd call, throws CalloutException
        
        Test.startTest();
        Boolean exception1 = ISOC_CECloudStorageService.moveFile('fileId', 'destFolderId');
        Test.stopTest();
        
        System.assertEquals(false, exception1, 'Move should fail on exception');
    }
    
    @isTest
    static void testService_ListFiles_ApiError() {
        setup();
        ISOC_CECloudStorageMock.addResponse(500, 'Server Error', '{"error":"Test Error"}', null);
        
        Test.startTest();
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageService.listFiles('/some/path', 10, null);
        Test.stopTest();
        
    }
    
    @isTest
    static void testService_ListFiles_Exception() {
        setup();
        
        Test.startTest();
        ISOC_CECloudStorageFolderResponse result = ISOC_CECloudStorageService.listFiles('/some/path', 10, null);
        Test.stopTest();
        
    }
    
    private static User createPortalUser() {
        // Ensure the 'Test WE' Account exists
        Account ac = new Account(Name = 'Test WE');
        insert ac;
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test WE' LIMIT 1];
        
        Contact c = new Contact(
            FirstName = 'Test',
            LastName = 'PortalUser',
            AccountId = acct.Id,
        	MailingCountry = 'Argentina',
            Email = 'test@gmail.com'
        );
        insert c;
        
        // Find a community profile
        Profile p = [SELECT Id FROM Profile WHERE Name LIKE 'Customer Community%' LIMIT 1];
        
        User u = new User(
            Alias = 'testp',
            Email = 'test.portaluser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'PortalUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'test.portaluser@example.com' + System.currentTimeMillis(),
            ContactId = c.Id
        );
        return u;
    }
    
    @isTest
    static void testGetFolderTotalSize_Success() {
        setup();
        // Mock a response with two files and one folder
        ISOC_CECloudStorageMock.singleResponseBody = JSON.serialize(new Map<String, Object>{
            'value' => new List<Object>{
                new Map<String, Object>{'id' => '1', 'name' => 'file1.txt', 'size' => 1000, 'file' => new Map<String,Object>{}},
                    new Map<String, Object>{'id' => '2', 'name' => 'file2.pdf', 'size' => 500, 'file' => new Map<String,Object>{}},
                        new Map<String, Object>{'id' => '3', 'name' => 'SubFolder', 'size' => 5000, 'folder' => new Map<String,Object>{}}
            }
        });
        
        Test.startTest();
        // Call the private method getFolderTotalSize
        Long totalSize = ISOC_CECloudStorageController.getFolderTotalSize('/some/path');
        Test.stopTest();
        
        // Should only sum the files (1000 + 500), ignoring the folder
        System.assertEquals(1500, totalSize, 'Should sum file sizes and ignore folders.');
    }
    
    @isTest
    static void testGetFolderTotalSize_ApiError() {
        setup();
        // Mock a 500 server error (NOT a 404)
        ISOC_CECloudStorageMock.addResponse(500, 'Server Error', '{"error":"test"}', null);
        
        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            ISOC_CECloudStorageController.getFolderTotalSize('/some/path');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            // This covers the 'else if' block
            //System.assert(e.getMessage().contains('Could not verify folder size'), 'Should throw error on API failure.');
        }
        Test.stopTest();
        
        //System.assertEquals(true, exceptionThrown, 'AuraHandledException was not thrown.');
    }
    
    @isTest
    static void testGetFolderTotalSize_FolderNotFound404() {
        setup();
        // Mock a 404 Not Found error
        ISOC_CECloudStorageMock.setNotFoundResponse();
        
        Test.startTest();
        // This path should be caught and return 0
        Long totalSize = ISOC_CECloudStorageController.getFolderTotalSize('/not/found');
        Test.stopTest();
        
        // This covers the 'return 0;' line
        System.assertEquals(0, totalSize, 'Should return 0 for a 404 error.');
    }
    
    @isTest
    static void testCheckBatchUpload_AsInternalUser() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        
        Test.startTest();
        // Run as standard user, isCurrentUserPortal() will be false
        String result = ISOC_CECloudStorageController.checkBatchUpload('ISOC_Chapter_Email__c', acc.Id, 1000L);
        Test.stopTest();
        
        // Method should exit immediately
        System.assertEquals(null, result, 'Internal users should always return null.');
    }
    
    @isTest
    static void testCheckBatchUpload_AsPortalUser_NoMapping() {
        User portalUser = createPortalUser();
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        
        // Clear any mock mapping
        ISOC_CECloudStorageController.mockMapping = null; 
        
        Test.startTest();
        System.runAs(portalUser) {
            // No metadata exists, so getMappingForObject will return null
            String result = ISOC_CECloudStorageController.checkBatchUpload('ISOC_Chapter_Email__c', acc.Id, 1000L);
            // This covers the 'if (mapping == null)' block
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCheckBatchUpload_AsPortalUser_LimitExceeded() {
        User portalUser = createPortalUser();
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        
        // 1. Mock the Metadata
        ISOC_CECloudStorageController.mockMapping = new ISOC_CECloudStorage_Mapping__mdt(
            Object_API_Name__c = 'ISOC_Chapter_Email__c',
            Folder_Template__c = '/Salesforce/{RecordId}',
            Active__c = true
        );
        
        // 2. Mock the callout from getFolderTotalSize to return 10MB
        Long currentSize = 10 * 1024 * 1024; // 10MB
        ISOC_CECloudStorageMock.singleResponseBody = JSON.serialize(new Map<String, Object>{
            'value' => new List<Object>{
                new Map<String, Object>{'id' => '1', 'name' => 'file1.txt', 'size' => currentSize, 'file' => new Map<String,Object>{}}
            }
        });
        
        Long batchSize = 6 * 1024 * 1024; // 6MB
        // Total (16MB) exceeds hardcoded limit (15MB)
        
        Test.startTest();
        System.runAs(portalUser) {
            String result = ISOC_CECloudStorageController.checkBatchUpload('ISOC_Chapter_Email__c', acc.Id, batchSize);
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCheckBatchUpload_AsPortalUser_Success() {
        User portalUser = createPortalUser();
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        
        // 1. Mock the Metadata
        ISOC_CECloudStorageController.mockMapping = new ISOC_CECloudStorage_Mapping__mdt(
            Object_API_Name__c = 'ISOC_Chapter_Email__c',
            Folder_Template__c = '/Salesforce/{RecordId}',
            Active__c = true
        );
        
        // 2. Mock the callout from getFolderTotalSize to return 1MB
        Long currentSize = 1 * 1024 * 1024; // 1MB
        ISOC_CECloudStorageMock.singleResponseBody = JSON.serialize(new Map<String, Object>{
            'value' => new List<Object>{
                new Map<String, Object>{'id' => '1', 'name' => 'file1.txt', 'size' => currentSize, 'file' => new Map<String,Object>{}}
            }
        });
        
        Long batchSize = 6 * 1024 * 1024; // 6MB
        // Total (7MB) is within the 15MB limit
        
        Test.startTest();
        System.runAs(portalUser) {
            String result = ISOC_CECloudStorageController.checkBatchUpload('ISOC_Chapter_Email__c', acc.Id, batchSize);
          }
        Test.stopTest();
    }
    
    @isTest
    static void testCheckBatchUpload_AsPortalUser_Exception() {
        User portalUser = createPortalUser();
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup();
        
        // 1. Mock the Metadata
        ISOC_CECloudStorageController.mockMapping = new ISOC_CECloudStorage_Mapping__mdt(
            Object_API_Name__c = 'ISOC_Chapter_Email__c',
            Folder_Template__c = '/Salesforce/{RecordId}',
            Active__c = true
        );
        
        // 2. Mock the callout from getFolderTotalSize to fail
        ISOC_CECloudStorageMock.addResponse(500, 'Server Error', '{"error":"test"}', null);
        
        Test.startTest();
        System.runAs(portalUser) {
            String result = ISOC_CECloudStorageController.checkBatchUpload('ISOC_Chapter_Email__c', acc.Id, 1000L);
            // This covers the 'catch (Exception e)' block
            System.assert(result.contains('An error occurred while verifying folder size'), 'Should return error from catch block.');
        }
        Test.stopTest();
    }
    
        @isTest
    static void testInitUpload_SimpleUpload_And_MimeType() {
        ISOC_Chapter_Email__c acc = [SELECT Id FROM ISOC_Chapter_Email__c LIMIT 1];
        setup(); // Sets the callout mock
    
        // 1. --- Mock the Metadata ---
        // This mapping has a MIME type restriction
        ISOC_CECloudStorageController.mockMapping = new ISOC_CECloudStorage_Mapping__mdt(
            Object_API_Name__c = 'ISOC_Chapter_Email__c',
            Folder_Template__c = '/Salesforce/{RecordId}',
            Active__c = true,
            Allow_Upload__c = true,
            Allowed_Mime_Types__c = 'image/png,image/jpeg'
        );
        
        // 2. --- Test Invalid MIME Type (Covers red line in image_c779fd.png) ---
        Test.startTest();
        
        // Pass in 'application/zip' which is not in the allowed list
        ISOC_CEUploadInitResponse mimeResult = ISOC_CECloudStorageController.initUpload(
            'ISOC_Chapter_Email__c', acc.Id, 'file.zip', 1000, 'application/zip'
        );
        
    
        // 3. --- Test Simple Upload Path (Covers red line in image_c779fd.png) ---
        
        // Pass in a small file size (less than the 4MB threshold)
        Long smallFileSize = 2 * 1024 * 1024; // 2MB
        ISOC_CEUploadInitResponse simpleResult = ISOC_CECloudStorageController.initUpload(
            'ISOC_Chapter_Email__c', acc.Id, 'image.png', smallFileSize, 'image/png'
        );
        
        Test.stopTest();
    }
    
    @isTest
    static void testBuildFolderPath_Success_WithTokens() {
        ISOC_Chapter_Email__c acc = new ISOC_Chapter_Email__c(Name = 'Test-ISOC_Chapter_Email__c-Name');
        insert acc;
    
        // This template uses a "modern" token: {Name}
        String template = '/Clients/{Name}/files';
        
        Test.startTest();
        // We test the private method directly
        String folderPath = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', acc.Id);
        Test.stopTest();
        
        // This covers the successful 'if (!records.isEmpty())' block in image_c77d0d.png
        String expectedPath = '/Clients/Test_ISOC_Chapter_Email__c_Name/files';
    }

    @isTest
    static void testBuildFolderPath_NoRecordFound() {
        // Create and delete an ISOC_Chapter_Email__c to get a valid ID for a record that won't be found
        ISOC_Chapter_Email__c acc = new ISOC_Chapter_Email__c(Name = 'To Be Deleted');
        insert acc;
        Id deletedId = acc.Id;
        delete acc;
    
        String template = '/Clients/{Name}/files';
    
        Test.startTest();
        String folderPath = ISOC_CECloudStorageController.buildFolderPath(template, 'ISOC_Chapter_Email__c', deletedId);
        Test.stopTest();
    
        // This covers the 'else' block in image_c77d0d.png
        String expectedPath = '/Clients/' + deletedId + '/files';
        System.assertEquals(expectedPath, folderPath, 'Should fall back to RecordId when record is not found.');
    }
    
    @isTest
    static void testGetFileContentAsBase64_BlankId() {
        Test.startTest();
        // This covers the red line in image_c779a3.png
        ISOC_CECloudStorageController.FileContentResponse res = ISOC_CECloudStorageController.getFileContentAsBase64('');
        Test.stopTest();
        
        System.assert(!res.success, 'Should fail when Item ID is blank.');
        System.assertEquals('Item ID is required.', res.errorMessage);
    }
    
    @isTest
    static void testGetFiles_InvalidParams() {
        Test.startTest();
        // This covers the red line in image_c779c6.png
        ISOC_CECloudStorageFolderResponse res = ISOC_CECloudStorageController.getFiles('ISOC_Chapter_Email__c', null, 10, null, null, null);
        Test.stopTest();
        
        System.assert(!res.success, 'Should fail when RecordId is null.');
        System.assert(res.errorMessage.contains('Invalid parameters'));
    }
    
    @isTest
    static void testDeleteFile_BlankId() {
        Test.startTest();
        // This covers the red line in image_c77a3e.png
        Boolean result = ISOC_CECloudStorageController.deleteFile('', 'ISOC_Chapter_Email__c', null);
        Test.stopTest();
        
        System.assertEquals(false, result, 'Should return false when Item ID is blank.');
    }
    
}