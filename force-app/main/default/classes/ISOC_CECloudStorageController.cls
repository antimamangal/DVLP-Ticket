/**
    * Controller class for Cloud Storage LWC components
    * Provides @AuraEnabled methods with proper security and sharing
    */
    global with sharing class ISOC_CECloudStorageController {

        @TestVisible
		private static ISOC_CECloudStorage_Mapping__mdt mockMapping;
        
        global class FileContentResponse {
            @AuraEnabled global Boolean success;
            @AuraEnabled global String errorMessage;
            @AuraEnabled global String base64Data;
            @AuraEnabled global String mimeType;
        }


        public static FileContentResponse createError(String message) {
            FileContentResponse res = new FileContentResponse();
            res.success = false;
            res.errorMessage = message;
            return res;
        }

        @RemoteAction
        global static FileContentResponse getFileContentForVF(String itemId) {
            return getFileContentAsBase64(itemId);
            
        }


        @AuraEnabled
        public static FileContentResponse getFileContentAsBase64(String itemId) {
            if (String.isBlank(itemId)) {
                return createError('Item ID is required.');
            }

            try {
                String downloadUrl = ISOC_CECloudStorageService.getDownloadUrl(itemId);
                if (String.isBlank(downloadUrl)) {
                    return createError('Could not retrieve a valid download URL.');
                }

                HttpRequest req = new HttpRequest();
                req.setEndpoint(downloadUrl);
                req.setMethod('GET');
                req.setTimeout(120000); 

                HttpResponse res = new Http().send(req);

                if (res.getStatusCode() == 200) {
                    Blob fileBlob = res.getBodyAsBlob();

                    if (fileBlob.size() > 4.5 * 1024 * 1024) {
                        return createError('File is too large for preview (> 4.5MB). Please download instead.');
                    }
                    
                    String base64Data = EncodingUtil.base64Encode(fileBlob);
                    String mimeType = res.getHeader('Content-Type');

                    FileContentResponse response = new FileContentResponse();
                    response.success = true;
                    response.base64Data = base64Data;
                    response.mimeType = String.isBlank(mimeType) ? 'application/octet-stream' : mimeType;
                    
                    return response;

                } else {
                    System.debug('getFileContentAsBase64 - Callout failed. Status: ' + res.getStatusCode() + ' Body: ' + res.getBody());
                    return createError('Failed to fetch file content. Status: ' + res.getStatus());
                }

            } catch (Exception e) {
                System.debug('getFileContentAsBase64 - EXCEPTION: ' + e.getMessage());
                return createError('An error occurred: ' + e.getMessage());
            }
        }

        @AuraEnabled(cacheable=true)
        public static ISOC_CECloudStorageFolderResponse getFiles(String objectApiName, Id recordId, Integer pageSize, String nextToken, String searchFilter,String cacheBuster) {
          
            try {
                if (String.isBlank(objectApiName) || recordId == null) {
                    return ISOC_CECloudStorageFolderResponse.createError('Invalid parameters: objectApiName and recordId are required', '');
                }
                
                if (!hasObjectAccess(objectApiName, recordId)) {
                    return ISOC_CECloudStorageFolderResponse.createError('Access denied to record', '');
                }
                
                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    return ISOC_CECloudStorageFolderResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, '');
                }
                
                if (!mapping.Active__c) {
                    return ISOC_CECloudStorageFolderResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, '');
                }
                
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                
                if (pageSize == null || pageSize <= 0) {
                    pageSize = Integer.valueOf(mapping.PageSize__c != null ? mapping.PageSize__c : 10);
                }
                
                ISOC_CECloudStorageFolderResponse response = ISOC_CECloudStorageService.listFiles(folderPath, pageSize, nextToken);
                
                if (String.isNotBlank(searchFilter) && response.success && response.files != null) {
                    Integer originalCount = response.files.size();
                    response.files = filterFiles(response.files, searchFilter);
                    response.totalCount = response.files.size();
                }
                
                return response;
                
            } catch (Exception e) {
                return ISOC_CECloudStorageFolderResponse.createError('Error retrieving files: ' + e.getMessage(), '');
            }
        }
        @AuraEnabled
        public static ISOC_CEUploadInitResponse initUpload(String objectApiName, Id recordId, String fileName, Long fileSize, String mimeType) {
            
            try {
                if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName) || fileSize == null) {
                    return ISOC_CEUploadInitResponse.createError('Invalid parameters', fileName, fileSize);
                }
                
                if (!hasObjectAccess(objectApiName, recordId)) {
                    return ISOC_CEUploadInitResponse.createError('Access denied to record', fileName, fileSize);
                }
                
                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    return ISOC_CEUploadInitResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, fileName, fileSize);
                }
                
                if (!mapping.Active__c) {
                    return ISOC_CEUploadInitResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, fileName, fileSize);
                }
                
                if (!mapping.Allow_Upload__c) {
                    return ISOC_CEUploadInitResponse.createError('Upload not allowed for object: ' + objectApiName, fileName, fileSize);
                }
                
                if (mapping.Max_File_Size_MB__c != null) {
                    Decimal maxSizeBytesDecimal = mapping.Max_File_Size_MB__c * 1024 * 1024;
                    Long maxSizeBytes = maxSizeBytesDecimal.longValue();
                    if (fileSize > maxSizeBytes) {
                        return ISOC_CEUploadInitResponse.createError(
                            'File size exceeds maximum allowed size of ' + mapping.Max_File_Size_MB__c + ' MB',
                            fileName,
                            fileSize
                        );
                    }
                }
                
                if (String.isNotBlank(mapping.Allowed_Mime_Types__c) && String.isNotBlank(mimeType)) {
                    List<String> allowedTypes = mapping.Allowed_Mime_Types__c.split(',');
                    Boolean isAllowed = false;
                    for (String allowedType : allowedTypes) {
                        if (mimeType.toLowerCase().contains(allowedType.trim().toLowerCase())) {
                            isAllowed = true;
                            break;
                        }
                    }
                    if (!isAllowed) {
                        return ISOC_CEUploadInitResponse.createError(
                            'File type not allowed. Allowed types: ' + mapping.Allowed_Mime_Types__c,
                            fileName,
                            fileSize
                        );
                    }
                }
                
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                if (fileSize > ISOC_CEUploadInitResponse.CHUNKED_UPLOAD_THRESHOLD) {
                    return ISOC_CECloudStorageService.createUploadSession(folderPath, fileName, fileSize);
                } else {
                    return ISOC_CEUploadInitResponse.createSimpleUpload(fileName, fileSize);
                }
                
            } catch (Exception e) {
                return ISOC_CEUploadInitResponse.createError('Error initializing upload: ' + e.getMessage(), fileName, fileSize);
            }
        }

        @AuraEnabled
        public static ISOC_CEUploadChunkResponse uploadChunk(
            String uploadUrl, String base64Data, Integer startByte, Integer endByte, Long totalSize, 
            String objectApiName, Id recordId, String fileName
        ) {
            if (String.isNotBlank(uploadUrl)) {
                return ISOC_CEUploadChunkResponse.createError('Invalid operation: Chunked uploads must be handled client-side.', 0, 0, totalSize);
            }

            try {
                if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName)) {
                    return ISOC_CEUploadChunkResponse.createError('Missing parameters for simple upload', 1, 0, totalSize);
                }
                if (String.isBlank(base64Data)) {
                    return ISOC_CEUploadChunkResponse.createError('No file data provided for simple upload', 0, 0, totalSize);
                }

                Blob fileData = EncodingUtil.base64Decode(base64Data);

                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    return ISOC_CEUploadChunkResponse.createError('No Cloud Storage mapping found', 1, 0, totalSize);
                }
                
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                ISOC_CECloudStorageFileDTO uploadedFile = ISOC_CECloudStorageService.simpleUpload(folderPath, fileName, fileData);
                if (uploadedFile != null) {
                    return ISOC_CEUploadChunkResponse.createSimpleUploadComplete(uploadedFile, totalSize);                     
                } else {
                    return ISOC_CEUploadChunkResponse.createError('Simple upload failed', 1, 0, totalSize);
                }
                
            } catch (Exception e) {
                return ISOC_CEUploadChunkResponse.createError('Error during simple upload: ' + e.getMessage(), 0, 0, totalSize);
            }
        }
        
  
        @AuraEnabled
        public static ISOC_CEFileMetaResponse getDownloadUrl(String itemId) {
            try {
                if (String.isBlank(itemId)) {
                    return ISOC_CEFileMetaResponse.createError('Item ID is required');
                }
                
                ISOC_CECloudStorageFileDTO file = ISOC_CECloudStorageService.getFile(itemId);
                if (file != null) {
                    String downloadUrl = ISOC_CECloudStorageService.getDownloadUrl(itemId);
                    ISOC_CEFileMetaResponse response = ISOC_CEFileMetaResponse.fromFileDTO(file);
                    response.downloadUrl = downloadUrl;
                    return response;
                } else {
                    return ISOC_CEFileMetaResponse.createError('File not found');
                }
                
            } catch (Exception e) {
                return ISOC_CEFileMetaResponse.createError('Error getting download URL: ' + e.getMessage());
            }
        }
        
       
        @AuraEnabled
        public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
        if (String.isBlank(itemId)) {
            return false;
        }

        if (!hasObjectAccess(objectApiName, recordId)) {
            return false;
        }
        ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        if (mapping == null || !mapping.Active__c) {
            return false;
        }

        try {
            ISOC_CECloudStorageFileDTO fileInfo = ISOC_CECloudStorageService.getFile(itemId);
            Boolean oneDriveMoveSuccess = ISOC_CECloudStorageService.moveFileToArchivedFolder(itemId);
            if (oneDriveMoveSuccess && fileInfo != null && String.isNotBlank(fileInfo.webUrl)) {

            } else if (oneDriveMoveSuccess) {
                System.debug('OneDrive file was archived, but its metadata could not be retrieved to update the SF record.');
            }

            return oneDriveMoveSuccess;

        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageController.archiveFile error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while archiving the file: ' + e.getMessage());
        }
        }
     
        @AuraEnabled(cacheable=true)
        public static ISOC_CECloudStorage_Mapping__mdt getMappingConfig(String objectApiName) {
            return getMappingForObject(objectApiName);
        }
		
		@TestVisible        
        private static ISOC_CECloudStorage_Mapping__mdt getMappingForObject(String objectApiName) {
            
            if (Test.isRunningTest() && mockMapping != null && objectApiName == mockMapping.Object_API_Name__c) {
                return mockMapping;
            }
            try {
                List<ISOC_CECloudStorage_Mapping__mdt> mappings = [
                    SELECT Id, DeveloperName, Object_API_Name__c, Folder_Template__c, Allow_Upload__c,
                        Allowed_Mime_Types__c, Max_File_Size_MB__c, Show_Columns__c, Sort_Default__c,
                        PageSize__c, Create_Folder_If_Not_Exist__c, Thumbnail_Support__c,
                        Public_Link_Type__c, Active__c
                    FROM ISOC_CECloudStorage_Mapping__mdt
                    WHERE Object_API_Name__c = :objectApiName AND Active__c = true
                    LIMIT 1
                ];
                
                ISOC_CECloudStorage_Mapping__mdt result = mappings.isEmpty() ? null : mappings[0];
                if (result != null) {
                } else {
                }
                return result;
            } catch (Exception e) {
                return null;
            }
        }
        
        private static Boolean hasObjectAccess(String objectApiName, Id recordId) {
            try {
                Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
                if (objectType == null) {
                    return false;
                }
                
                Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
                if (!objectDescribe.isAccessible()) {
                    return false;
                }
                
                String query = 'SELECT Id FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                List<SObject> records = Database.query(query);
                
                return !records.isEmpty();
            } catch (Exception e) {
                System.debug('Access check failed: ' + e.getMessage());
                return false;
            }
        }
       
        public static String buildFolderPath(String template, String objectApiName, Id recordId) {
            
            if (String.isBlank(template)) {
                String defaultPath = '/Salesforce/' + objectApiName + '/' + recordId;
                return defaultPath;
            }
            
            String folderPath = template;
            
            folderPath = folderPath.replace('{Object}', objectApiName);
            folderPath = folderPath.replace('{RecordId}', String.valueOf(recordId));
            
            Pattern directFieldPattern = Pattern.compile('\\{([A-Za-z_][A-Za-z0-9_]*)\\}');
            Matcher directFieldMatcher = directFieldPattern.matcher(folderPath);
            
            Set<String> fieldsToQuery = new Set<String>();
            while (directFieldMatcher.find()) {
                String fieldName = directFieldMatcher.group(1);
                if (!fieldName.equals('Object') && !fieldName.equals('RecordId')) {
                    fieldsToQuery.add(fieldName);
                }
            }
            System.debug('fieldsToQuery: '+fieldsToQuery);
            if (!fieldsToQuery.isEmpty()) {
                try {
                    String fieldList = String.join(new List<String>(fieldsToQuery), ', ');
                    String query = 'SELECT ' + fieldList + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        SObject record = records[0];
                        for (String fieldName : fieldsToQuery) {
                            Object fieldValue = record.get(fieldName);
                            String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                            fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                            folderPath = folderPath.replace('{' + fieldName + '}', fieldValueStr);
                        }
                    } else {
                        for (String fieldName : fieldsToQuery) {
                            folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                        }
                    }
                } catch (Exception e) {
                    System.debug('ISOC_CECloudStorageController.buildFolderPath - Error processing field tokens: ' + e.getMessage());
                    for (String fieldName : fieldsToQuery) {
                        folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                    }
                    System.debug('ISOC_CECloudStorageController.buildFolderPath - Fallback to recordId: ' + folderPath);
                }
            }
            
            Pattern fieldPattern = Pattern.compile('\\{Field:([^}]+)\\}');
            Matcher fieldMatcher = fieldPattern.matcher(folderPath);
            
            if (fieldMatcher.find()) {
                try {
                    String fieldName = fieldMatcher.group(1);
                    String query = 'SELECT ' + fieldName + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        Object fieldValue = records[0].get(fieldName);
                        String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                        fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                        folderPath = fieldMatcher.replaceAll(fieldValueStr);
                    } else {
                        System.debug('ISOC_CECloudStorageController.buildFolderPath - No records found for legacy field query');
                    }
                } catch (Exception e) {
                    folderPath = fieldMatcher.replaceAll(String.valueOf(recordId));
                }
            }
            
            if (!folderPath.startsWith('/')) {
                folderPath = '/' + folderPath;
            }
            
            return folderPath;
        }
      
        private static List<ISOC_CECloudStorageFileDTO> filterFiles(List<ISOC_CECloudStorageFileDTO> files, String searchFilter) {
            if (String.isBlank(searchFilter)) {
                return files;
            }
            
            List<ISOC_CECloudStorageFileDTO> filteredFiles = new List<ISOC_CECloudStorageFileDTO>();
            String lowerSearchFilter = searchFilter.toLowerCase();
            
            for (ISOC_CECloudStorageFileDTO file : files) {
                if (file.name != null && file.name.toLowerCase().contains(lowerSearchFilter)) {
                    filteredFiles.add(file);
                }
            }
            
            return filteredFiles;
        }

        @TestVisible
        private static Long getFolderTotalSize(String folderPath) {
            try {
                ISOC_CECloudStorageFolderResponse response = ISOC_CECloudStorageService.listFiles(folderPath, 1000, null);

                if (response.success && response.files != null) {
                    Long totalSize = 0;
                    for (ISOC_CECloudStorageFileDTO file : response.files) {
                        if (file.isFolder == false && file.size != null) {
                            totalSize += file.size;
                        }
                    }
                    return totalSize;
				} else if (!response.success && (response.errorMessage == null || !response.errorMessage.contains('404'))) {                   
                    System.debug('getFolderTotalSize - Error from listFiles: ' + response.errorMessage);
                    throw new AuraHandledException('Could not verify folder size: ' + response.errorMessage);
                }
                
                return 0;

            } catch (Exception e) {
                System.debug('getFolderTotalSize - EXCEPTION: ' + e.getMessage());
                throw new AuraHandledException('Failed to get folder size: ' + e.getMessage()); 
            }
        }

        public class AttachmentWrapper {
            @AuraEnabled public Id parentRecordId { get; set; }
            @AuraEnabled public String fileName { get; set; }
            @AuraEnabled public String fileUrl { get; set; }
            @AuraEnabled public String attachmentType { get; set; }
            @AuraEnabled public String oneDriveItemId { get; set; }
        }

        @AuraEnabled
        public static FileContentResponse getPreviewUrl(String itemId) {
            if (String.isBlank(itemId)) {
                return createError('Item ID is required.');
            }

            try {
                String embedUrl = ISOC_CECloudStorageService.getEmbeddablePreviewUrl(itemId);

                if (String.isNotBlank(embedUrl)) {
                    FileContentResponse res = new FileContentResponse();
                    res.success = true;
                    res.base64Data = embedUrl; 
                    return res;
                } else {
                    return createError('Could not retrieve an embeddable preview URL.');
                }

            } catch (Exception e) {
                return createError('An error occurred: ' + e.getMessage());
            }
        }
            
        

        @AuraEnabled(cacheable=true)
        public static Boolean isCurrentUserPortal() {
            try {
                Id userId = UserInfo.getUserId();
                
                if (userId == null) {
                    return true; 
                }
                
                User u = [SELECT IsPortalEnabled FROM User WHERE Id = :userId LIMIT 1];
                return u.IsPortalEnabled;

            } catch (Exception e) {
                return true;
            }
        }

        @AuraEnabled
        public static String checkBatchUpload(String objectApiName, Id recordId, Long totalBatchSize) {
            if (isCurrentUserPortal()) {
                try {
                    ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                    if (mapping == null) {
                        return 'No Cloud Storage mapping found for this object.'; 
                    }
                    
                    String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                    Long maxTotalFolderSize = 15 * 1024 * 1024; 
                    Long currentFolderSize = getFolderTotalSize(folderPath);
                    

                    if ((currentFolderSize + totalBatchSize) > maxTotalFolderSize) {
                        
                        String currentSizeDisplay = ISOC_CECloudStorageFileDTO.formatFileSize(currentFolderSize);
                        String batchSizeDisplay = ISOC_CECloudStorageFileDTO.formatFileSize(totalBatchSize);
                        
                        return 'Upload failed. Adding this batch (' + batchSizeDisplay + 
                            ') would exceed the 15 MB total limit for this folder. ' +
                            'Current folder size: ' + currentSizeDisplay + '.';
                    }
                    
                    
                } catch (Exception e) {
                    System.debug('ISOC_CECloudStorageController.checkBatchUpload - Error: ' + e.getMessage());
                    return 'An error occurred while verifying folder size: ' + e.getMessage();
                }
            }
            
            return null;
        }
}