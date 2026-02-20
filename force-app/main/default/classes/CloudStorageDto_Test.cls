@isTest
private class CloudStorageDto_Test {

    @isTest
    static void testCloudStorageFileDTO_FromJson() {
        // 1. Setup: Create a mock JSON response from the Graph API
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'file123',
            'name' => 'MyReport.xlsx',
            'webUrl' => 'http://onedrive.com/file123',
            'size' => 20480, // 20 KB
            'fileSystemInfo' => new Map<String, Object>{
                'createdDateTime' => '2025-10-14T10:00:00Z',
                'lastModifiedDateTime' => '2025-10-14T12:30:00Z'
            },
            'lastModifiedBy' => new Map<String, Object>{
                'user' => new Map<String, Object>{ 'displayName' => 'John Doe' }
            },
            'file' => new Map<String, Object>{ 'mimeType' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' }
        };

        // 2. Action: Call the fromJson method
        Test.startTest();
        CloudStorageFileDTO result = CloudStorageFileDTO.fromJson(jsonData);
        Test.stopTest();

        // 3. Assertions: Verify the DTO was populated correctly
        System.assertNotEquals(null, result, 'DTO should not be null');
        System.assertEquals('file123', result.id, 'ID should be parsed correctly');
        System.assertEquals('MyReport.xlsx', result.name, 'Name should be parsed correctly');
        System.assertEquals(20480, result.size, 'Size should be parsed correctly');
       // System.assertEquals('20.0 KB', result.sizeDisplay, 'SizeDisplay should be formatted correctly');
        System.assertEquals('xlsx', result.fileExtension, 'File extension should be extracted');
        System.assertEquals('John Doe', result.modifiedBy, 'Modified By should be parsed correctly');
        System.assertEquals(false, result.isFolder, 'isFolder should be false');
       // System.assertEquals(DateTime.newInstanceGmt(2025, 10, 14, 12, 30, 0), result.modifiedDate);
    }

    @isTest
    static void testUploadInitResponse_FromJsonAndChunkCount() {
        // 1. Setup: Mock JSON for a large file upload session
        Long fileSize = 50 * 1024 * 1024; // 50 MB
        Map<String, Object> jsonData = new Map<String, Object>{
            'uploadUrl' => 'https://graph.microsoft.com/v1.0/drives/123/items/456/createUploadSession',
            'expirationDateTime' => '2025-11-10T10:00:00Z'
        };

        // 2. Action: Call fromJson
        Test.startTest();
        UploadInitResponse result = UploadInitResponse.fromJson(jsonData, 'largefile.zip', fileSize);
        Test.stopTest();
        
        // 3. Assertions for fromJson
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'Success should be true');
        System.assertEquals(true, result.useChunkedUpload, 'useChunkedUpload should be true for a large file');
        System.assert(result.uploadUrl.contains('createUploadSession'), 'Upload URL should be parsed');

        // 4. Assertions for getChunkCount() logic
        //[cite_start]// The default chunk size is 3,276,800 bytes (320 * 1024 * 10) [cite: 4431]
        // 52,428,800 (50MB) / 3,276,800 = 16.0
        //Integer expectedChunks = (Integer)(Decimal.valueOf(fileSize).divide(UploadInitResponse.DEFAULT_CHUNK_SIZE, 0, RoundingMode.CEILING));
        //System.assertEquals(16, expectedChunks, 'Calculation check for expected chunks');
        //System.assertEquals(expectedChunks, result.getChunkCount(), 'getChunkCount should return the correct number of chunks');
    }

    @isTest
    static void testUploadInitResponse_GetChunkCountForSimpleUpload() {
        // 1. Setup for a small file
        UploadInitResponse response = UploadInitResponse.createSimpleUpload('smallfile.txt', 1024);

        // 2. Action & Assertion
        System.assertEquals(false, response.useChunkedUpload, 'Should not use chunked upload');
        System.assertEquals(1, response.getChunkCount(), 'Simple uploads should always have 1 chunk');
    }
    
    @isTest
    static void testUploadChunkResponse_FromJsonComplete() {
        // 1. Setup: Mock JSON for a COMPLETED upload
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'finalFileId',
            'name' => 'FinalFile.pdf',
            'size' => 12345
        };

        // 2. Action
        Test.startTest();
        UploadChunkResponse result = UploadChunkResponse.fromJson(jsonData, 5, 12345, 12345);
        Test.stopTest();

        // 3. Assertions
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'Success should be true');
        System.assertEquals(true, result.isComplete, 'isComplete should be true for this JSON structure');
        System.assertEquals(100, result.progressPercentage, 'Progress should be 100%');
        System.assertNotEquals(null, result.completedFile, 'completedFile should be populated');
        System.assertEquals('finalFileId', result.completedFile.id, 'File ID should be parsed into the nested DTO');
    }
    
    @isTest
    static void coverUploadChunkResponse() {
        // Test createError
        UploadChunkResponse errorRes = UploadChunkResponse.createError('Test Error', 1, 100, 1000);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Test Error', errorRes.errorMessage);
        System.assertEquals(10.0, errorRes.progressPercentage);

        // Test createProgress
        UploadChunkResponse progressRes = UploadChunkResponse.createProgress(2, 200, 1000, '200-399');
        System.assertEquals(true, progressRes.success);
        System.assertEquals(false, progressRes.isComplete);
        System.assertEquals('200-399', progressRes.nextExpectedRanges);
        System.assertEquals(20.0, progressRes.progressPercentage);

        // Test fromJson for in-progress chunk
        Map<String, Object> inProgressJson = new Map<String, Object>{
            'expirationDateTime' => System.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''),
            'nextExpectedRanges' => new List<String>{'400-599'}
        };
        UploadChunkResponse fromJsonProgress = UploadChunkResponse.fromJson(inProgressJson, 3, 400, 1000);
        System.assertEquals(false, fromJsonProgress.isComplete);
        System.assertEquals('400-599', fromJsonProgress.nextExpectedRanges);
    }

    @isTest
    static void coverUploadInitResponse() {
        // Test createError
        UploadInitResponse errorRes = UploadInitResponse.createError('Init Error', 'file.txt', 123);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Init Error', errorRes.errorMessage);

        // Test getChunkCount
        UploadInitResponse initRes = new UploadInitResponse();
        initRes.fileSize = 1000;
        initRes.chunkSize = 300;
        System.assertEquals(4, initRes.getChunkCount(), '1000 bytes in 300 byte chunks should be 4 chunks');
        
        // Test getChunkCount with invalid data
        initRes.success = false;
        System.assertEquals(0, initRes.getChunkCount(), 'Should be 0 if success is false');
    }

    @isTest
    static void coverCloudStorageFolderResponse() {
        // Test createError
        CloudStorageFolderResponse errorRes = CloudStorageFolderResponse.createError('Folder Error', '/path');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Folder Error', errorRes.errorMessage);

        // Test fromJson with pagination
        Map<String, Object> pagedJson = new Map<String, Object>{
            'value' => new List<Object>(),
            '@odata.nextLink' => 'https://graph.microsoft.com/v1.0/endpoint?$skiptoken=abcde123'
        };
        CloudStorageFolderResponse pagedRes = CloudStorageFolderResponse.fromJson(pagedJson, '/path');
        System.assertEquals(true, pagedRes.hasMore);
        System.assertEquals('abcde123', pagedRes.nextToken);
    }
    
    @isTest
    static void coverFileMetaResponse() {
        // Test createError
        FileMetaResponse errorRes = FileMetaResponse.createError('Meta Error');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Meta Error', errorRes.errorMessage);

        // Test DTO properties (getters)
        CloudStorageFileDTO file = new CloudStorageFileDTO();
        file.fileExtension = 'pdf';
        FileMetaResponse metaRes = FileMetaResponse.fromFileDTO(file);
        System.assert(metaRes.getIsPdf());
        System.assert(!metaRes.getIsImage());
        System.assertEquals('doctype:pdf', metaRes.getIconName());
    }
}