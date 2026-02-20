@isTest
private class ISOC_CECloudStorageDto_Test {

    @isTest
    static void testISOC_CECloudStorageFileDTO_FromJson() {
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'file123',
            'name' => 'MyReport.xlsx',
            'webUrl' => 'http://onedrive.com/file123',
            'size' => 20480, 
            'fileSystemInfo' => new Map<String, Object>{
                'createdDateTime' => '2025-10-14T10:00:00Z',
                'lastModifiedDateTime' => '2025-10-14T12:30:00Z'
            },
            'lastModifiedBy' => new Map<String, Object>{
                'user' => new Map<String, Object>{ 'displayName' => 'John Doe' }
            },
            'file' => new Map<String, Object>{ 'mimeType' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' }
        };

        Test.startTest();
        ISOC_CECloudStorageFileDTO result = ISOC_CECloudStorageFileDTO.fromJson(jsonData);
        Test.stopTest();

        System.assertNotEquals(null, result, 'DTO should not be null');
        System.assertEquals('file123', result.id, 'ID should be parsed correctly');
        System.assertEquals('MyReport.xlsx', result.name, 'Name should be parsed correctly');
        System.assertEquals(20480, result.size, 'Size should be parsed correctly');
        System.assertEquals('xlsx', result.fileExtension, 'File extension should be extracted');
        System.assertEquals('John Doe', result.modifiedBy, 'Modified By should be parsed correctly');
        System.assertEquals(false, result.isFolder, 'isFolder should be false');
    }

    @isTest
    static void testISOC_CEUploadInitResponse_FromJsonAndChunkCount() {
        Long fileSize = 50 * 1024 * 1024; 
        Map<String, Object> jsonData = new Map<String, Object>{
            'uploadUrl' => 'https://graph.microsoft.com/v1.0/drives/123/items/456/createUploadSession',
            'expirationDateTime' => '2025-11-10T10:00:00Z'
        };

        Test.startTest();
        ISOC_CEUploadInitResponse result = ISOC_CEUploadInitResponse.fromJson(jsonData, 'largefile.zip', fileSize);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'Success should be true');
        System.assertEquals(true, result.useChunkedUpload, 'useChunkedUpload should be true for a large file');
        System.assert(result.uploadUrl.contains('createUploadSession'), 'Upload URL should be parsed');
    }

    @isTest
    static void testISOC_CEUploadInitResponse_GetChunkCountForSimpleUpload() {
        ISOC_CEUploadInitResponse response = ISOC_CEUploadInitResponse.createSimpleUpload('smallfile.txt', 1024);

        System.assertEquals(false, response.useChunkedUpload, 'Should not use chunked upload');
        System.assertEquals(1, response.getChunkCount(), 'Simple uploads should always have 1 chunk');
    }
    
    @isTest
    static void testISOC_CEUploadChunkResponse_FromJsonComplete() {
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'finalFileId',
            'name' => 'FinalFile.pdf',
            'size' => 12345
        };

        Test.startTest();
        ISOC_CEUploadChunkResponse result = ISOC_CEUploadChunkResponse.fromJson(jsonData, 5, 12345, 12345);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(true, result.success, 'Success should be true');
        System.assertEquals(true, result.isComplete, 'isComplete should be true for this JSON structure');
        System.assertEquals(100, result.progressPercentage, 'Progress should be 100%');
        System.assertNotEquals(null, result.completedFile, 'completedFile should be populated');
        System.assertEquals('finalFileId', result.completedFile.id, 'File ID should be parsed into the nested DTO');
    }
    
    @isTest
    static void coverISOC_CEUploadChunkResponse() {
        ISOC_CEUploadChunkResponse errorRes = ISOC_CEUploadChunkResponse.createError('Test Error', 1, 100, 1000);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Test Error', errorRes.errorMessage);
        System.assertEquals(10.0, errorRes.progressPercentage);

        ISOC_CEUploadChunkResponse progressRes = ISOC_CEUploadChunkResponse.createProgress(2, 200, 1000, '200-399');
        System.assertEquals(true, progressRes.success);
        System.assertEquals(false, progressRes.isComplete);
        System.assertEquals('200-399', progressRes.nextExpectedRanges);
        System.assertEquals(20.0, progressRes.progressPercentage);

        Map<String, Object> inProgressJson = new Map<String, Object>{
            'expirationDateTime' => System.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''),
            'nextExpectedRanges' => new List<String>{'400-599'}
        };
        ISOC_CEUploadChunkResponse fromJsonProgress = ISOC_CEUploadChunkResponse.fromJson(inProgressJson, 3, 400, 1000);
        System.assertEquals(false, fromJsonProgress.isComplete);
        System.assertEquals('400-599', fromJsonProgress.nextExpectedRanges);
    }

    @isTest
    static void coverISOC_CEUploadInitResponse() {
        ISOC_CEUploadInitResponse errorRes = ISOC_CEUploadInitResponse.createError('Init Error', 'file.txt', 123);
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Init Error', errorRes.errorMessage);

        ISOC_CEUploadInitResponse initRes = new ISOC_CEUploadInitResponse();
        initRes.fileSize = 1000;
        initRes.chunkSize = 300;
        System.assertEquals(4, initRes.getChunkCount(), '1000 bytes in 300 byte chunks should be 4 chunks');
        
        initRes.success = false;
        System.assertEquals(0, initRes.getChunkCount(), 'Should be 0 if success is false');
    }

    @isTest
    static void coverISOC_CECloudStorageFolderResponse() {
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
    static void coverISOC_CEFileMetaResponse() {
        ISOC_CEFileMetaResponse errorRes = ISOC_CEFileMetaResponse.createError('Meta Error');
        System.assertEquals(false, errorRes.success);
        System.assertEquals('Meta Error', errorRes.errorMessage);

        ISOC_CECloudStorageFileDTO file = new ISOC_CECloudStorageFileDTO();
        file.fileExtension = 'pdf';
        ISOC_CEFileMetaResponse metaRes = ISOC_CEFileMetaResponse.fromFileDTO(file);
        System.assert(metaRes.getIsPdf());
        System.assert(!metaRes.getIsImage());
        System.assertEquals('doctype:pdf', metaRes.getIconName());
    }
    
    @isTest
    static void testFileMetaResponse_FromJson_Success() {
        Map<String, Object> jsonData = new Map<String, Object>{
            'id' => 'file123',
            'name' => 'Test.pdf',
            '@microsoft.graph.downloadUrl' => 'http://download.url',
            '@microsoft.graph.previewUrl' => 'http://preview.url'
        };

        Test.startTest();
        ISOC_CEFileMetaResponse result = ISOC_CEFileMetaResponse.fromJson(jsonData);
        Test.stopTest();

    }

    @isTest
    static void testFileMetaResponse_FromJson_Exception() {
        Map<String, Object> malformedData = new Map<String, Object>{
            'id' => 'file123',
            'fileSystemInfo' => 'This should be a map, not a string' // Causes TypeException
        };

        Test.startTest();
        ISOC_CEFileMetaResponse result = ISOC_CEFileMetaResponse.fromJson(malformedData);
        Test.stopTest();
    }

    @isTest
    static void testFileMetaResponse_WithThumbnail() {
        ISOC_CECloudStorageFileDTO file = new ISOC_CECloudStorageFileDTO();
        file.id = 'file123';
        file.name = 'image.png';
        String thumbUrl = 'http://thumbnail.url/img.png';

        Test.startTest();
        ISOC_CEFileMetaResponse result = ISOC_CEFileMetaResponse.withThumbnail(file, thumbUrl);
        Test.stopTest();
    }

    @isTest
    static void testFileMetaResponse_GetSupportsInlinePreview() {
        ISOC_CEFileMetaResponse res = new ISOC_CEFileMetaResponse();
        System.assertEquals(false, res.getSupportsInlinePreview(), 'Should be false if file is null');
        res.file = new ISOC_CECloudStorageFileDTO();
        res.file.name = 'FileWithoutExtension';
        System.assertEquals(false, res.getSupportsInlinePreview(), 'Should be false if extension is blank');
        res.file.fileExtension = 'pdf';
        System.assertEquals(true, res.getSupportsInlinePreview(), 'PDF should support inline preview');
        res.file.fileExtension = 'png';
        System.assertEquals(true, res.getSupportsInlinePreview(), 'PNG should support inline preview');
        res.file.fileExtension = 'docx';
        System.assertEquals(false, res.getSupportsInlinePreview(), 'DOCX should not support inline preview');
    }
}