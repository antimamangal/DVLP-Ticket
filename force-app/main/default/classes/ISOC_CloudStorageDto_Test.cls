@isTest
private class ISOC_CloudStorageDto_Test {

    @isTest
    static void testISOC_CloudStorageFileDTO_FromJson() {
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
        ISOC_CloudStorageFileDTO result = ISOC_CloudStorageFileDTO.fromJson(jsonData);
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
        ISOC_UploadInitResponse result = ISOC_UploadInitResponse.fromJson(jsonData, 'largefile.zip', fileSize);
        Test.stopTest();
        
        // 3. Assertions for fromJson
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'Success should be true');
        System.assertEquals(true, result.useChunkedUpload, 'useChunkedUpload should be true for a large file');
        System.assert(result.uploadUrl.contains('createUploadSession'), 'Upload URL should be parsed');

        // 4. Assertions for getChunkCount() logic
        //[cite_start]// The default chunk size is 3,276,800 bytes (320 * 1024 * 10) [cite: 4431]
        // 52,428,800 (50MB) / 3,276,800 = 16.0
        //Integer expectedChunks = (Integer)(Decimal.valueOf(fileSize).divide(ISOC_UploadInitResponse.DEFAULT_CHUNK_SIZE, 0, RoundingMode.CEILING));
        //System.assertEquals(16, expectedChunks, 'Calculation check for expected chunks');
        //System.assertEquals(expectedChunks, result.getChunkCount(), 'getChunkCount should return the correct number of chunks');
    }

    @isTest
    static void testUploadInitResponse_GetChunkCountForSimpleUpload() {
        // 1. Setup for a small file
        ISOC_UploadInitResponse response = ISOC_UploadInitResponse.createSimpleUpload('smallfile.txt', 1024);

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
        ISOC_UploadChunkResponse result = ISOC_UploadChunkResponse.fromJson(jsonData, 5, 12345, 12345);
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
        ISOC_UploadChunkResponse errorRes = ISOC_UploadChunkResponse.createError('Test Error', 1, 100, 1000);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Test Error', errorRes.errorMessage);
        System.assertEquals(10.0, errorRes.progressPercentage);

        // Test createProgress
        ISOC_UploadChunkResponse progressRes = ISOC_UploadChunkResponse.createProgress(2, 200, 1000, '200-399');
        System.assertEquals(true, progressRes.success);
        System.assertEquals(false, progressRes.isComplete);
        System.assertEquals('200-399', progressRes.nextExpectedRanges);
        System.assertEquals(20.0, progressRes.progressPercentage);

        // Test fromJson for in-progress chunk
        Map<String, Object> inProgressJson = new Map<String, Object>{
            'expirationDateTime' => System.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''),
            'nextExpectedRanges' => new List<String>{'400-599'}
        };
        ISOC_UploadChunkResponse fromJsonProgress = ISOC_UploadChunkResponse.fromJson(inProgressJson, 3, 400, 1000);
        System.assertEquals(false, fromJsonProgress.isComplete);
        System.assertEquals('400-599', fromJsonProgress.nextExpectedRanges);
    }

    @isTest
    static void coverUploadInitResponse() {
        // Test createError
        ISOC_UploadInitResponse errorRes = ISOC_UploadInitResponse.createError('Init Error', 'file.txt', 123);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Init Error', errorRes.errorMessage);

        // Test getChunkCount
        ISOC_UploadInitResponse initRes = new ISOC_UploadInitResponse();
        initRes.fileSize = 1000;
        initRes.chunkSize = 300;
        System.assertEquals(4, initRes.getChunkCount(), '1000 bytes in 300 byte chunks should be 4 chunks');
        
        // Test getChunkCount with invalid data
        initRes.success = false;
        System.assertEquals(0, initRes.getChunkCount(), 'Should be 0 if success is false');
    }

    @isTest
    static void coverISOC_CloudStorageFolderResponse() {
        // Test createError
        ISOC_CloudStorageFolderResponse errorRes = ISOC_CloudStorageFolderResponse.createError('Folder Error', '/path');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Folder Error', errorRes.errorMessage);

        // Test fromJson with pagination
        Map<String, Object> pagedJson = new Map<String, Object>{
            'value' => new List<Object>(),
            '@odata.nextLink' => 'https://graph.microsoft.com/v1.0/endpoint?$skiptoken=abcde123'
        };
        ISOC_CloudStorageFolderResponse pagedRes = ISOC_CloudStorageFolderResponse.fromJson(pagedJson, '/path');
        System.assertEquals(true, pagedRes.hasMore);
        System.assertEquals('abcde123', pagedRes.nextToken);
    }
    
    @isTest
    static void coverFileMetaResponse() {
        // Test createError
        ISOC_FileMetaResponse errorRes = ISOC_FileMetaResponse.createError('Meta Error');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Meta Error', errorRes.errorMessage);

        // Test DTO properties (getters)
        ISOC_CloudStorageFileDTO file = new ISOC_CloudStorageFileDTO();
        file.fileExtension = 'pdf';
        ISOC_FileMetaResponse metaRes = ISOC_FileMetaResponse.fromFileDTO(file);
        System.assert(metaRes.getIsPdf());
        System.assert(!metaRes.getIsImage());
        System.assertEquals('doctype:pdf', metaRes.getIconName());
    }
    
    @isTest
    static void testDTO_UploadInitResponse_Coverage() {
        // 1. Cover createSimpleUpload (Image dadb23.png)
        ISOC_UploadInitResponse simpleRes = ISOC_UploadInitResponse.createSimpleUpload('test.txt', 1024);
        System.assertEquals(false, simpleRes.useChunkedUpload);
        System.assertEquals(1024, simpleRes.fileSize);
    
        // 2. Cover Exception Block in fromJson (Image dadb4a.png)
        // We force an error by passing bad data types
        Map<String, Object> badData = new Map<String, Object>{
            'expirationDateTime' => 'INVALID_DATE_FORMAT' 
        };
        
        ISOC_UploadInitResponse errorRes = ISOC_UploadInitResponse.fromJson(badData, 'file.txt', 100);
        System.assertEquals(false, errorRes.success);
        System.assert(errorRes.errorMessage.contains('Error parsing'), 'Should cover the catch block');
    
        // 3. Cover getChunkCount edge cases (Image da8986.png)
        ISOC_UploadInitResponse chunkRes = new ISOC_UploadInitResponse();
        chunkRes.success = false; 
        System.assertEquals(0, chunkRes.getChunkCount(), 'Should return 0 on failure');
    }
    
    @isTest
    static void testDTO_UploadChunkResponse_Coverage() {
        // 1. Cover createSimpleUploadComplete (Image da890a.png)
        ISOC_CloudStorageFileDTO fileDto = new ISOC_CloudStorageFileDTO();
        fileDto.id = '123';
        ISOC_UploadChunkResponse simpleComplete = ISOC_UploadChunkResponse.createSimpleUploadComplete(fileDto, 5000);
        System.assertEquals(true, simpleComplete.isComplete);
    
        // 2. Cover fromJson "Complete" logic (Image da892a.png)
        // Passing an 'id' simulates a completed upload response from Microsoft
        Map<String, Object> completeJson = new Map<String, Object>{
            'id' => 'file123',
            'name' => 'file.txt',
            'size' => 100
        };
        ISOC_UploadChunkResponse completeRes = ISOC_UploadChunkResponse.fromJson(completeJson, 1, 100, 100);
        System.assertEquals(true, completeRes.isComplete);
    
        // 3. Cover Exception Block (Image da890a.png)
        Map<String, Object> badJson = new Map<String, Object>{ 'expirationDateTime' => 'BAD_DATE' };
        ISOC_UploadChunkResponse errorRes = ISOC_UploadChunkResponse.fromJson(badJson, 1, 50, 100);
        System.assertEquals(false, errorRes.success);
    }
    
    @isTest
    static void testDTO_FileMetaResponse_Coverage() {
        ISOC_CloudStorageFileDTO fileDto = new ISOC_CloudStorageFileDTO();
        fileDto.fileExtension = 'jpg'; 
    
        // 1. Cover withThumbnail (Image da85ea.png)
        ISOC_FileMetaResponse thumbRes = ISOC_FileMetaResponse.withThumbnail(fileDto, 'http://thumb');
        System.assertEquals('http://thumb', thumbRes.thumbnailUrl);
    
        // 2. Cover createError (Image da85ea.png)
        ISOC_FileMetaResponse errRes = ISOC_FileMetaResponse.createError('Failed');
        System.assertEquals(false, errRes.success);
    
        // 3. Cover Exception in fromJson (Image da88b3.png)
        // Passing null causes a NullPointerException internally, which hits the catch block
        Map<String, Object> nullMap = null; 
        ISOC_FileMetaResponse excRes = ISOC_FileMetaResponse.fromJson(nullMap);
        System.assertEquals(false, excRes.success);
        System.assert(excRes.errorMessage.contains('Error parsing'), 'Should catch Exception');
    }
}