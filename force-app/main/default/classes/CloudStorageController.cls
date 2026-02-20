/**
    * Controller class for Cloud Storage LWC components
    * Provides @AuraEnabled methods with proper security and sharing
    */
    global with sharing class CloudStorageController {

        /**
        * @description Wrapper class for returning Base64 file content.
        */
        global class FileContentResponse {
            @AuraEnabled global Boolean success;
            @AuraEnabled global String errorMessage;
            @AuraEnabled global String base64Data;
            @AuraEnabled global String mimeType;
        }

        /**
        * @description Fetches file content from Cloud Storage via an Apex callout to avoid browser CORS issues.
        * @param itemId The Cloud Storage ID of the file.
        * @return FileContentResponse containing the Base64 data and MIME type.
        * @note This method is subject to Salesforce heap and callout size limits (~4.5MB file size).
        */

        public static FileContentResponse createError(String message) {
            FileContentResponse res = new FileContentResponse();
            res.success = false;
            res.errorMessage = message;
            return res;
        }

        /**
        * @description [REMOTE ACTION] Fetches file content for a Visualforce page.
        *              Must be 'global' and have '@RemoteAction' annotation.
        * @param itemId The Cloud Storage ID of the file.
        * @return FileContentResponse containing the Base64 data and MIME type.
        */
        @RemoteAction
        global static FileContentResponse getFileContentForVF(String itemId) {
            // This method re-uses the exact same logic as the @AuraEnabled version.
            // The only difference is the annotation and 'global' access modifier.
            return getFileContentAsBase64(itemId);
            
        }


        @AuraEnabled
        public static FileContentResponse getFileContentAsBase64(String itemId) {
            System.debug('getFileContentAsBase64 - START for itemId: ' + itemId);
            if (String.isBlank(itemId)) {
                return createError('Item ID is required.');
            }

            try {
                String downloadUrl = CloudStorageService.getDownloadUrl(itemId);
                if (String.isBlank(downloadUrl)) {
                    return createError('Could not retrieve a valid download URL.');
                }

                HttpRequest req = new HttpRequest();
                req.setEndpoint(downloadUrl);
                req.setMethod('GET');
                req.setTimeout(120000); // 2 minute timeout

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

        
        /**
        * Get files from Cloud Storage for a specific Salesforce record
        * @param objectApiName API name of the Salesforce object
        * @param recordId ID of the Salesforce record
        * @param pageSize Number of files per page
        * @param nextToken Pagination token
        * @param searchFilter Optional search filter
        * @return CloudStorageFolderResponse with files and pagination info
        */
        @AuraEnabled(cacheable=true)
        public static CloudStorageFolderResponse getFiles(String objectApiName, Id recordId, Integer pageSize, String nextToken, String searchFilter,String cacheBuster) {
            System.debug('CloudStorageController.getFiles - START');
            System.debug('Parameters: objectApiName=' + objectApiName + ', recordId=' + recordId + ', pageSize=' + pageSize + ', nextToken=' + nextToken + ', searchFilter=' + searchFilter);
            
            try {
                // Validate inputs
                if (String.isBlank(objectApiName) || recordId == null) {
                    System.debug('CloudStorageController.getFiles - Invalid parameters');
                    return CloudStorageFolderResponse.createError('Invalid parameters: objectApiName and recordId are required', '');
                }
                
                // Check object access
                System.debug('CloudStorageController.getFiles - Checking object access');
                if (!hasObjectAccess(objectApiName, recordId)) {
                    System.debug('CloudStorageController.getFiles - Access denied to record');
                    return CloudStorageFolderResponse.createError('Access denied to record', '');
                }
                
                // Get mapping configuration
                System.debug('CloudStorageController.getFiles - Getting mapping configuration');
                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    System.debug('CloudStorageController.getFiles - No mapping found for object: ' + objectApiName);
                    return CloudStorageFolderResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, '');
                }
                
                System.debug('CloudStorageController.getFiles - Mapping found: ' + mapping.DeveloperName + ', Active: ' + mapping.Active__c);
                if (!mapping.Active__c) {
                    System.debug('CloudStorageController.getFiles - Mapping is inactive');
                    return CloudStorageFolderResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, '');
                }
                
                // Build folder path from template
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                System.debug('CloudStorageController.getFiles - Built folder path: ' + folderPath);
                
                // Set default page size if not provided
                if (pageSize == null || pageSize <= 0) {
                    pageSize = Integer.valueOf(mapping.PageSize__c != null ? mapping.PageSize__c : 10);
                }
                System.debug('CloudStorageController.getFiles - Using page size: ' + pageSize);
                
                // Call Cloud Storage service
                System.debug('CloudStorageController.getFiles - Calling CloudStorageService.listFiles');
                CloudStorageFolderResponse response = CloudStorageService.listFiles(folderPath, pageSize, nextToken);
                System.debug('CloudStorageController.getFiles - Service response: success=' + response.success + ', fileCount=' + (response.files != null ? response.files.size() : 0));
                
                // Apply search filter if provided
                if (String.isNotBlank(searchFilter) && response.success && response.files != null) {
                    System.debug('CloudStorageController.getFiles - Applying search filter: ' + searchFilter);
                    Integer originalCount = response.files.size();
                    response.files = filterFiles(response.files, searchFilter);
                    response.totalCount = response.files.size();
                    System.debug('CloudStorageController.getFiles - Filtered from ' + originalCount + ' to ' + response.files.size() + ' files');
                }
                
                System.debug('CloudStorageController.getFiles - END - Returning ' + (response.files != null ? response.files.size() : 0) + ' files');
                return response;
                
            } catch (Exception e) {
                System.debug('CloudStorageController.getFiles error: ' + e.getMessage());
                System.debug('CloudStorageController.getFiles stack trace: ' + e.getStackTraceString());
                return CloudStorageFolderResponse.createError('Error retrieving files: ' + e.getMessage(), '');
            }
        }
        
        /**
        * Initialize file upload
        * @param objectApiName API name of the Salesforce object
        * @param recordId ID of the Salesforce record
        * @param fileName Name of the file to upload
        * @param fileSize Size of the file in bytes
        * @param mimeType MIME type of the file
        * @return UploadInitResponse with upload session info
        */
        @AuraEnabled
        public static UploadInitResponse initUpload(String objectApiName, Id recordId, String fileName, Long fileSize, String mimeType) {
            System.debug('CloudStorageController.initUpload - START');
            System.debug('Parameters: objectApiName=' + objectApiName + ', recordId=' + recordId + ', fileName=' + fileName + ', fileSize=' + fileSize + ', mimeType=' + mimeType);
            
            try {
                // Validate inputs
                if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName) || fileSize == null) {
                    System.debug('CloudStorageController.initUpload - Invalid parameters');
                    return UploadInitResponse.createError('Invalid parameters', fileName, fileSize);
                }
                
                // Check object access
                System.debug('CloudStorageController.initUpload - Checking object access');
                if (!hasObjectAccess(objectApiName, recordId)) {
                    System.debug('CloudStorageController.initUpload - Access denied to record');
                    return UploadInitResponse.createError('Access denied to record', fileName, fileSize);
                }
                
                // Get mapping configuration
                System.debug('CloudStorageController.initUpload - Getting mapping configuration');
                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    System.debug('CloudStorageController.initUpload - No mapping found for object: ' + objectApiName);
                    return UploadInitResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, fileName, fileSize);
                }
                
                System.debug('CloudStorageController.initUpload - Mapping found: ' + mapping.DeveloperName + ', Active: ' + mapping.Active__c + ', Allow_Upload: ' + mapping.Allow_Upload__c);
                if (!mapping.Active__c) {
                    System.debug('CloudStorageController.initUpload - Mapping is inactive');
                    return UploadInitResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, fileName, fileSize);
                }
                
                if (!mapping.Allow_Upload__c) {
                    System.debug('CloudStorageController.initUpload - Upload not allowed');
                    return UploadInitResponse.createError('Upload not allowed for object: ' + objectApiName, fileName, fileSize);
                }
                
                // Validate file size
                if (mapping.Max_File_Size_MB__c != null) {
                    Decimal maxSizeBytesDecimal = mapping.Max_File_Size_MB__c * 1024 * 1024;
                    Long maxSizeBytes = maxSizeBytesDecimal.longValue();
                    System.debug('CloudStorageController.initUpload - File size validation: fileSize=' + fileSize + ', maxSizeBytes=' + maxSizeBytes);
                    if (fileSize > maxSizeBytes) {
                        System.debug('CloudStorageController.initUpload - File size exceeds limit');
                        return UploadInitResponse.createError(
                            'File size exceeds maximum allowed size of ' + mapping.Max_File_Size_MB__c + ' MB',
                            fileName,
                            fileSize
                        );
                    }
                }
                
                // Validate MIME type
                if (String.isNotBlank(mapping.Allowed_Mime_Types__c) && String.isNotBlank(mimeType)) {
                    System.debug('CloudStorageController.initUpload - Validating MIME type: ' + mimeType + ' against allowed: ' + mapping.Allowed_Mime_Types__c);
                    List<String> allowedTypes = mapping.Allowed_Mime_Types__c.split(',');
                    Boolean isAllowed = false;
                    for (String allowedType : allowedTypes) {
                        if (mimeType.toLowerCase().contains(allowedType.trim().toLowerCase())) {
                            isAllowed = true;
                            break;
                        }
                    }
                    System.debug('CloudStorageController.initUpload - MIME type validation result: ' + isAllowed);
                    if (!isAllowed) {
                        System.debug('CloudStorageController.initUpload - MIME type not allowed');
                        return UploadInitResponse.createError(
                            'File type not allowed. Allowed types: ' + mapping.Allowed_Mime_Types__c,
                            fileName,
                            fileSize
                        );
                    }
                }
                
                // Build folder path
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                System.debug('CloudStorageController.initUpload - Built folder path: ' + folderPath);
                
                
                
                // Check if we need chunked upload
                System.debug('CloudStorageController.initUpload - Checking upload type: fileSize=' + fileSize + ', threshold=' + UploadInitResponse.CHUNKED_UPLOAD_THRESHOLD);
                if (fileSize > UploadInitResponse.CHUNKED_UPLOAD_THRESHOLD) {
                    System.debug('CloudStorageController.initUpload - Using chunked upload');
                    return CloudStorageService.createUploadSession(folderPath, fileName, fileSize);
                } else {
                    System.debug('CloudStorageController.initUpload - Using simple upload');
                    return UploadInitResponse.createSimpleUpload(fileName, fileSize);
                }
                
            } catch (Exception e) {
                System.debug('CloudStorageController.initUpload error: ' + e.getMessage());
                System.debug('CloudStorageController.initUpload stack trace: ' + e.getStackTraceString());
                return UploadInitResponse.createError('Error initializing upload: ' + e.getMessage(), fileName, fileSize);
            }
        }

        @AuraEnabled
    public static UploadChunkResponse uploadChunk(
        String uploadUrl, String base64Data, Integer startByte, Integer endByte, Long totalSize, 
        String objectApiName, Id recordId, String fileName
    ) {
        // Since chunking is now handled client-side, this method is ONLY for simple uploads.
        // A simple upload will not have an uploadUrl.
        if (String.isNotBlank(uploadUrl)) {
            // This path should no longer be used. Return an error if it is.
            return UploadChunkResponse.createError('Invalid operation: Chunked uploads must be handled client-side.', 0, 0, totalSize);
        }

        try {
            if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName)) {
                return UploadChunkResponse.createError('Missing parameters for simple upload', 1, 0, totalSize);
            }
            if (String.isBlank(base64Data)) {
                return UploadChunkResponse.createError('No file data provided for simple upload', 0, 0, totalSize);
            }

            Blob fileData = EncodingUtil.base64Decode(base64Data);

            ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
            if (mapping == null) {
                return UploadChunkResponse.createError('No Cloud Storage mapping found', 1, 0, totalSize);
            }
            
            String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
            CloudStorageFileDTO uploadedFile = CloudStorageService.simpleUpload(folderPath, fileName, fileData);
            System.debug('CloudStorageFileDTO'+uploadedFile);
            if (uploadedFile != null) {
                return UploadChunkResponse.createSimpleUploadComplete(uploadedFile, totalSize);
            } else {
                return UploadChunkResponse.createError('Simple upload failed', 1, 0, totalSize);
            }
            
        } catch (Exception e) {
            return UploadChunkResponse.createError('Error during simple upload: ' + e.getMessage(), 0, 0, totalSize);
        }
    }
        
        /**
        * Get download URL for a file
        * @param itemId Cloud Storage item ID
        * @return FileMetaResponse with download URL
        */
        @AuraEnabled
        public static FileMetaResponse getDownloadUrl(String itemId) {
            System.debug('CloudStorageController.getDownloadUrl - START');
            System.debug('Parameters: itemId=' + itemId);
            
            try {
                if (String.isBlank(itemId)) {
                    System.debug('CloudStorageController.getDownloadUrl - Item ID is required');
                    return FileMetaResponse.createError('Item ID is required');
                }
                
                System.debug('CloudStorageController.getDownloadUrl - Getting file metadata');
                CloudStorageFileDTO file = CloudStorageService.getFile(itemId);
                if (file != null) {
                    System.debug('CloudStorageController.getDownloadUrl - File found, getting download URL');
                    String downloadUrl = CloudStorageService.getDownloadUrl(itemId);
                    FileMetaResponse response = FileMetaResponse.fromFileDTO(file);
                    response.downloadUrl = downloadUrl;
                    System.debug('CloudStorageController.getDownloadUrl - Download URL retrieved successfully');
                    return response;
                } else {
                    System.debug('CloudStorageController.getDownloadUrl - File not found');
                    return FileMetaResponse.createError('File not found');
                }
                
            } catch (Exception e) {
                System.debug('CloudStorageController.getDownloadUrl error: ' + e.getMessage());
                System.debug('CloudStorageController.getDownloadUrl stack trace: ' + e.getStackTraceString());
                return FileMetaResponse.createError('Error getting download URL: ' + e.getMessage());
            }
        }
        
        /**
        * Delete a file from OneDrive
        * @param itemId Cloud Storage item ID
        * @param objectApiName API name of the Salesforce object (for access check)
        * @param recordId ID of the Salesforce record (for access check)
        * @return True if file was deleted successfully
        */
        // @AuraEnabled
        // public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
        //     System.debug('CloudStorageController.deleteFile - START');
        //     System.debug('Parameters: itemId=' + itemId + ', objectApiName=' + objectApiName + ', recordId=' + recordId);
            
        //     try {
        //         if (String.isBlank(itemId)) {
        //             System.debug('CloudStorageController.deleteFile - Item ID is blank');
        //             return false;
        //         }
                
        //         // Check object access
        //         System.debug('CloudStorageController.deleteFile - Checking object access');
        //         if (!hasObjectAccess(objectApiName, recordId)) {
        //             System.debug('CloudStorageController.deleteFile - Access denied');
        //             return false;
        //         }
                
        //         // Get mapping configuration to check if delete is allowed
        //         System.debug('CloudStorageController.deleteFile - Getting mapping configuration');
        //         ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        //         if (mapping == null || !mapping.Active__c) {
        //             System.debug('CloudStorageController.deleteFile - No mapping found or mapping inactive');
        //             return false;
        //         }
                
        //         System.debug('CloudStorageController.deleteFile - Calling CloudStorageService.deleteFile');
        //         Boolean result = CloudStorageService.deleteFile(itemId);
        //         System.debug('CloudStorageController.deleteFile - Delete result: ' + result);
        //         return result;
                
        //     } catch (Exception e) {
        //         System.debug('CloudStorageController.deleteFile error: ' + e.getMessage());
        //         System.debug('CloudStorageController.deleteFile stack trace: ' + e.getStackTraceString());
        //         return false;
        //     }
        // }

        // Modified deleteFile method
        // @AuraEnabled
        // public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
        //     System.debug('CloudStorageController.deleteFile - START for itemId: ' + itemId);
        //     if (String.isBlank(itemId)) { return false; }

        //     // Security checks remain the same
        //     if (!hasObjectAccess(objectApiName, recordId)) { return false; }
        //     ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        //     if (mapping == null || !mapping.Active__c) { return false; }

        //     try {
        //         // Step 1: Get file metadata BEFORE deleting to capture the webUrl
        //         CloudStorageFileDTO fileInfo = CloudStorageService.getFile(itemId);

        //         // Step 2: Delete the file from OneDrive. This is the primary action.
        //         Boolean oneDriveDeleteSuccess = CloudStorageService.deleteFile(itemId);

        //         // Step 3: If Cloud Storage deletion was successful AND we found the file info,
        //         // then proceed to delete the corresponding Salesforce record.
        //         if (oneDriveDeleteSuccess && fileInfo != null && String.isNotBlank(fileInfo.webUrl)) {
        //             System.debug('OneDrive delete successful. Searching for SF record with URL: ' + fileInfo.webUrl);

        //             // Use the captured webUrl to find the attachment record
        //             List<ISOC_Attachments__c> attachmentsToDelete = [
        //                 SELECT Id FROM ISOC_Attachments__c
        //                 WHERE ISOC_URL__c = :fileInfo.webUrl
        //                 LIMIT 1
        //             ];

        //             if (!attachmentsToDelete.isEmpty()) {
        //                 System.debug('Found ' + attachmentsToDelete.size() + ' attachment record(s) to delete.');
        //                 Database.delete(attachmentsToDelete, false); // Use DML with partial success allowed
        //             } else {
        //                 System.debug('No matching Salesforce attachment record found for the deleted file.');
        //             }
        //         } else if (oneDriveDeleteSuccess) {
        //             System.debug('OneDrive file deleted, but could not retrieve its metadata to clean up SF record.');
        //         }

        //         // Return the success status of the primary action (deleting from OneDrive)
        //         return oneDriveDeleteSuccess;

        //     } catch (Exception e) {
        //         System.debug('CloudStorageController.deleteFile error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
        //         return false;
        //     }
        // }
        @AuraEnabled
        public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
            System.debug('CloudStorageController.archiveFile - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) {
            System.debug('CloudStorageController.archiveFile - Error: Item ID is required.');
            return false;
        }

        // --- Security and Mapping Checks (retained from original method) ---
        if (!hasObjectAccess(objectApiName, recordId)) {
            System.debug('CloudStorageController.archiveFile - Error: Access denied.');
            return false;
        }
        ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        if (mapping == null || !mapping.Active__c) {
            System.debug('CloudStorageController.archiveFile - Error: No active mapping found.');
            return false;
        }

        try {
            // Step 1: Get the file's metadata before moving it.
            // This is needed to find the corresponding Salesforce record via its URL.
            CloudStorageFileDTO fileInfo = CloudStorageService.getFile(itemId);

            // Step 2: Call the service to move the file to the 'ARCHIVED' folder.
            // This reuses the logic we created earlier.
            Boolean oneDriveMoveSuccess = CloudStorageService.moveFileToArchivedFolder(itemId);
            System.debug('CloudStorageService.moveFileToArchivedFolder result: ' + oneDriveMoveSuccess);

            // Step 3: If the move was successful, update the Salesforce record's status.
            if (oneDriveMoveSuccess && fileInfo != null && String.isNotBlank(fileInfo.webUrl)) {
                System.debug('OneDrive move successful. Searching for SF record with URL: ' + fileInfo.webUrl);

                // Find the Salesforce record using the webUrl.
                // List<ISOC_Attachments__c> attachmentsToUpdate = [
                //     SELECT Id, Status__c FROM ISOC_Attachments__c
                //     WHERE ISOC_URL__c = :fileInfo.webUrl
                //     LIMIT 1
                // ];

                // if (!attachmentsToUpdate.isEmpty()) {
                //     System.debug('Found attachment record to update: ' + attachmentsToUpdate[0].Id);
                //     ISOC_Attachments__c attachment = attachmentsToUpdate[0];
                    
                //     // *** ASSUMPTION: You have a field like 'Status__c' on your object. ***
                //     attachment.Status__c = 'Archived'; 

                //     Database.update(attachment, false); // Update the record
                //     System.debug('Salesforce attachment record status updated to Archived.');
                // } else {
                //     System.debug('No matching Salesforce attachment found to update status for the archived file.');
                // }
            } else if (oneDriveMoveSuccess) {
                System.debug('OneDrive file was archived, but its metadata could not be retrieved to update the SF record.');
            }

            // Return the success status of the primary action (moving the file in OneDrive).
            return oneDriveMoveSuccess;

        } catch (Exception e) {
            System.debug('CloudStorageController.archiveFile error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
            // Propagate a generic error to the front-end component.
            throw new AuraHandledException('An error occurred while archiving the file: ' + e.getMessage());
        }
        }
        
        /**
        * Get Cloud Storage mapping configuration for an object
        * @param objectApiName API name of the Salesforce object
        * @return ISOC_CECloudStorage_Mapping__mdt record or null
        */
        @AuraEnabled(cacheable=true)
        public static ISOC_CECloudStorage_Mapping__mdt getMappingConfig(String objectApiName) {
            return getMappingForObject(objectApiName);
        }
        
        // Private helper methods
        
        /**
        * Get mapping configuration for an object
        */
        private static ISOC_CECloudStorage_Mapping__mdt getMappingForObject(String objectApiName) {
            System.debug('CloudStorageController.getMappingForObject - START');
            System.debug('Parameters: objectApiName=' + objectApiName);
            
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
                
                System.debug('CloudStorageController.getMappingForObject - Found ' + mappings.size() + ' mappings');
                ISOC_CECloudStorage_Mapping__mdt result = mappings.isEmpty() ? null : mappings[0];
                if (result != null) {
                    System.debug('CloudStorageController.getMappingForObject - Returning mapping: ' + result.DeveloperName);
                } else {
                    System.debug('CloudStorageController.getMappingForObject - No mapping found');
                }
                return result;
            } catch (Exception e) {
                System.debug('CloudStorageController.getMappingForObject error: ' + e.getMessage());
                System.debug('CloudStorageController.getMappingForObject stack trace: ' + e.getStackTraceString());
                return null;
            }
        }
        
        /**
        * Check if user has access to the specified record
        */
        private static Boolean hasObjectAccess(String objectApiName, Id recordId) {
            try {
                // Check object-level access
                Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectApiName);
                if (objectType == null) {
                    return false;
                }
                
                Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
                if (!objectDescribe.isAccessible()) {
                    return false;
                }
                
                // Check record-level access by querying the record
                String query = 'SELECT Id FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                List<SObject> records = Database.query(query);
                
                return !records.isEmpty();
            } catch (Exception e) {
                System.debug('Access check failed: ' + e.getMessage());
                return false;
            }
        }
        
        /**
        * Build folder path from template
        */
        @TestVisible
        private static String buildFolderPath(String template, String objectApiName, Id recordId) {
            System.debug('CloudStorageController.buildFolderPath - START');
            System.debug('Parameters: template=' + template + ', objectApiName=' + objectApiName + ', recordId=' + recordId);
            
            if (String.isBlank(template)) {
                String defaultPath = '/Salesforce/' + objectApiName + '/' + recordId;
                System.debug('CloudStorageController.buildFolderPath - Using default path: ' + defaultPath);
                return defaultPath;
            }
            
            String folderPath = template;
            System.debug('CloudStorageController.buildFolderPath - Starting with template: ' + folderPath);
            
            folderPath = folderPath.replace('{Object}', objectApiName);
            folderPath = folderPath.replace('{RecordId}', String.valueOf(recordId));
            System.debug('CloudStorageController.buildFolderPath - After basic replacements: ' + folderPath);
            
            // Handle direct field tokens like {Name}, {Id}, etc.
            Pattern directFieldPattern = Pattern.compile('\\{([A-Za-z_][A-Za-z0-9_]*)\\}');
            Matcher directFieldMatcher = directFieldPattern.matcher(folderPath);
            
            Set<String> fieldsToQuery = new Set<String>();
            while (directFieldMatcher.find()) {
                String fieldName = directFieldMatcher.group(1);
                // Skip already processed tokens
                if (!fieldName.equals('Object') && !fieldName.equals('RecordId')) {
                    fieldsToQuery.add(fieldName);
                }
            }
            
            if (!fieldsToQuery.isEmpty()) {
                System.debug('CloudStorageController.buildFolderPath - Found direct field tokens: ' + fieldsToQuery);
                try {
                    String fieldList = String.join(new List<String>(fieldsToQuery), ', ');
                    String query = 'SELECT ' + fieldList + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    System.debug('CloudStorageController.buildFolderPath - Query: ' + query);
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        SObject record = records[0];
                        for (String fieldName : fieldsToQuery) {
                            Object fieldValue = record.get(fieldName);
                            String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                            System.debug('CloudStorageController.buildFolderPath - Field ' + fieldName + ' value: ' + fieldValueStr);
                            // Sanitize field value for folder name
                            fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                            System.debug('CloudStorageController.buildFolderPath - Sanitized field value: ' + fieldValueStr);
                            folderPath = folderPath.replace('{' + fieldName + '}', fieldValueStr);
                        }
                    } else {
                        System.debug('CloudStorageController.buildFolderPath - No records found for field query');
                        // Replace field tokens with recordId as fallback
                        for (String fieldName : fieldsToQuery) {
                            folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                        }
                    }
                } catch (Exception e) {
                    System.debug('CloudStorageController.buildFolderPath - Error processing field tokens: ' + e.getMessage());
                    // Fall back to record ID if field processing fails
                    for (String fieldName : fieldsToQuery) {
                        folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                    }
                    System.debug('CloudStorageController.buildFolderPath - Fallback to recordId: ' + folderPath);
                }
            }
            
            // Handle legacy field tokens like {Field:Name} for backward compatibility
            Pattern fieldPattern = Pattern.compile('\\{Field:([^}]+)\\}');
            Matcher fieldMatcher = fieldPattern.matcher(folderPath);
            
            if (fieldMatcher.find()) {
                System.debug('CloudStorageController.buildFolderPath - Found legacy field token, processing...');
                try {
                    String fieldName = fieldMatcher.group(1);
                    System.debug('CloudStorageController.buildFolderPath - Legacy field name: ' + fieldName);
                    String query = 'SELECT ' + fieldName + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    System.debug('CloudStorageController.buildFolderPath - Legacy query: ' + query);
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        Object fieldValue = records[0].get(fieldName);
                        String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                        System.debug('CloudStorageController.buildFolderPath - Legacy field value: ' + fieldValueStr);
                        // Sanitize field value for folder name
                        fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                        System.debug('CloudStorageController.buildFolderPath - Sanitized legacy field value: ' + fieldValueStr);
                        folderPath = fieldMatcher.replaceAll(fieldValueStr);
                    } else {
                        System.debug('CloudStorageController.buildFolderPath - No records found for legacy field query');
                    }
                } catch (Exception e) {
                    System.debug('CloudStorageController.buildFolderPath - Error processing legacy field token: ' + e.getMessage());
                    // Fall back to record ID if field processing fails
                    folderPath = fieldMatcher.replaceAll(String.valueOf(recordId));
                    System.debug('CloudStorageController.buildFolderPath - Legacy fallback to recordId: ' + folderPath);
                }
            }
            
            // Ensure path starts with /
            if (!folderPath.startsWith('/')) {
                folderPath = '/' + folderPath;
            }
            
            System.debug('CloudStorageController.buildFolderPath - Final path: ' + folderPath);
            return folderPath;
        }
        
        /**
        * Filter files based on search criteria
        */
        private static List<CloudStorageFileDTO> filterFiles(List<CloudStorageFileDTO> files, String searchFilter) {
            if (String.isBlank(searchFilter)) {
                return files;
            }
            
            List<CloudStorageFileDTO> filteredFiles = new List<CloudStorageFileDTO>();
            String lowerSearchFilter = searchFilter.toLowerCase();
            
            for (CloudStorageFileDTO file : files) {
                if (file.name != null && file.name.toLowerCase().contains(lowerSearchFilter)) {
                    filteredFiles.add(file);
                }
            }
            
            return filteredFiles;
        }

        private static Long getFolderTotalSize(String folderPath) {
            System.debug('getFolderTotalSize - START for path: ' + folderPath);
            try {
                // Use a large page size to attempt to get all files in one go.
                // A page size of 1000 should be sufficient given the 15MB total limit.
                CloudStorageFolderResponse response = CloudStorageService.listFiles(folderPath, 1000, null);

                if (response.success && response.files != null) {
                    Long totalSize = 0;
                    for (CloudStorageFileDTO file : response.files) {
                        // Only add size if it's a file (not a folder) and size is available
                        if (file.isFolder == false && file.size != null) {
                            totalSize += file.size;
                        }
                    }
                    System.debug('getFolderTotalSize - Total size found: ' + totalSize);
                    return totalSize;
                } else if (!response.success && response.errorMessage != null && !response.errorMessage.contains('404')) { 
                    // Handle errors *other* than 'folder not found' (404).
                    // A 404 just means the folder is empty or doesn't exist yet, size is 0.
                    System.debug('getFolderTotalSize - Error from listFiles: ' + response.errorMessage);
                    // Throw an exception to stop the upload process in initUpload
                    throw new AuraHandledException('Could not verify folder size: ' + response.errorMessage);
                }
                
                // Default case: Folder not found (404) or is empty (response.success but files is null/empty)
                System.debug('getFolderTotalSize - Folder empty or not found, returning size 0.');
                return 0;

            } catch (Exception e) {
                System.debug('getFolderTotalSize - EXCEPTION: ' + e.getMessage());
                // Propagate the exception so it's caught by initUpload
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

    // @AuraEnabled
    // public static Boolean createAttachmentRecords(List<AttachmentWrapper> attachments) {
    //     if (attachments == null || attachments.isEmpty()) {
    //         return false;
    //     }

    //     try {
    //         List<ISOC_Attachments__c> recordsToInsert = new List<ISOC_Attachments__c>();
            
    //         for (AttachmentWrapper attach : attachments) {
    //             // Create a new instance of the attachment record
    //             ISOC_Attachments__c newRecord = new ISOC_Attachments__c(
    //                 Name = attach.fileName,
    //                 ISOC_URL__c = attach.fileUrl,
    //                 ISOC_Attachment_Type__c = attach.attachmentType,
    //                 OneDrive_Item_ID__c = attach.oneDriveItemId
    //             );

    //             // Get the API name of the parent sObject from its ID
    //             // This line now works because attach.parentRecordId is an Id
    //             String parentObjectType = attach.parentRecordId.getSObjectType().getDescribe().getName();

    //             // Conditionally populate the correct lookup field based on the object type
    //             if (parentObjectType == 'ISOC_Work_Engagement__c') {
    //                 newRecord.ISOC_Work_Engagement__c = attach.parentRecordId;
    //             } 
    //             // Add other potential parent objects here
    //             else if (parentObjectType == 'EventApi__Event__c') {
    //                 newRecord.ISOC_Event__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Outgoing_Grants__c') {
    //                 newRecord.ISOC_Grants__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Training__c') {
    //                 newRecord.ISOC_Training__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'Partner_Engagement__c') {
    //                 newRecord.ISOC_Partner_Engagement__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Advocacy_Action__c') {
    //                 newRecord.ISOC_Advocacy_Action__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'Sustainable_Technical_Community_STC__c') {
    //                 newRecord.ISOC_Sustainable_Technical_Community__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Actors__c') {
    //                 newRecord.ISOC_Actors__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Paper_Submission__c') {
    //                 newRecord.ISOC_Paper_Submission__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Reference__c') {
    //                 newRecord.ISOC_Reference__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Awards__c') {
    //                 newRecord.ISOC_Awards__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_Fellow__c') {
    //                 newRecord.ISOC_Fellow__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'Community_Centered_Connectivity__c') {
    //                 newRecord.Community_Centered_Connectivity_Solution__c = attach.parentRecordId; // Replace with your lookup field
    //             } else if (parentObjectType == 'ISOC_IXP__c') {
    //                 newRecord.IXP__c = attach.parentRecordId; // Replace with your lookup field
    //             } 
    //             else {
    //                 // Optional: Handle unsupported object types
    //                 System.debug('Unsupported parent object type: ' + parentObjectType);
    //             }

    //             recordsToInsert.add(newRecord);
    //         }

    //         if (!recordsToInsert.isEmpty()) {
    //             insert recordsToInsert;
    //         }
    //         return true;

    //     } catch (Exception e) {
    //         System.debug('Error creating attachment records: ' + e.getMessage());
    //         throw new AuraHandledException(e.getMessage());
    //     }
    // }

    // @AuraEnabled
    // public static Boolean createAttachmentRecords(List<AttachmentWrapper> attachments) {
    //     if (attachments == null || attachments.isEmpty()) {
    //         return false;
    //     }

    //     try {
    //         // --- START: DUPLICATE CHECK LOGIC ---

    //         // 1. Collect all incoming Cloud Storage Item IDs from the upload batch
    //         Set<String> incomingItemIds = new Set<String>();
    //         for (AttachmentWrapper attach : attachments) {
    //             if (String.isNotBlank(attach.oneDriveItemId)) {
    //                 incomingItemIds.add(attach.oneDriveItemId);
    //             }
    //         }

    //         // If no valid IDs were passed, no action is needed.
    //         if (incomingItemIds.isEmpty()) {
    //             return true;
    //         }

    //         // 2. Query for existing records with these IDs and store them in a Set for fast lookup
    //         Set<String> existingItemIds = new Set<String>();
    //         for (ISOC_Attachments__c existingAttachment : [
    //             SELECT OneDrive_Item_ID__c
    //             FROM ISOC_Attachments__c
    //             WHERE OneDrive_Item_ID__c IN :incomingItemIds
    //         ]) {
    //             existingItemIds.add(existingAttachment.OneDrive_Item_ID__c);
    //         }

    //         // --- END: DUPLICATE CHECK LOGIC ---


    //         List<ISOC_Attachments__c> recordsToInsert = new List<ISOC_Attachments__c>();
            
    //         for (AttachmentWrapper attach : attachments) {
                
    //             // 3. Only proceed if the current item ID is not a duplicate
    //             if (String.isNotBlank(attach.oneDriveItemId) && !existingItemIds.contains(attach.oneDriveItemId)) {
                    
    //                 // This is a new, unique record, so we create it
    //                 ISOC_Attachments__c newRecord = new ISOC_Attachments__c(
    //                     Name = attach.fileName,
    //                     ISOC_URL__c = attach.fileUrl,
    //                     ISOC_Attachment_Type__c = attach.attachmentType,
    //                     OneDrive_Item_ID__c = attach.oneDriveItemId
    //                 );

    //                 String parentObjectType = attach.parentRecordId.getSObjectType().getDescribe().getName();

    //                 // Conditionally populate the correct lookup field based on the object type
    //                 if (parentObjectType == 'ISOC_Work_Engagement__c') {
    //                     newRecord.ISOC_Work_Engagement__c = attach.parentRecordId;
    //                 } 
    //                 // Add other potential parent objects here
    //                 else if (parentObjectType == 'EventApi__Event__c') {
    //                     newRecord.ISOC_Event__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Outgoing_Grants__c') {
    //                     newRecord.ISOC_Grants__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Training__c') {
    //                     newRecord.ISOC_Training__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'Partner_Engagement__c') {
    //                     newRecord.ISOC_Partner_Engagement__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Advocacy_Action__c') {
    //                     newRecord.ISOC_Advocacy_Action__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'Sustainable_Technical_Community_STC__c') {
    //                     newRecord.ISOC_Sustainable_Technical_Community__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Actors__c') {
    //                     newRecord.ISOC_Actors__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Paper_Submission__c') {
    //                     newRecord.ISOC_Paper_Submission__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Reference__c') {
    //                     newRecord.ISOC_Reference__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Awards__c') {
    //                     newRecord.ISOC_Awards__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_Fellow__c') {
    //                     newRecord.ISOC_Fellow__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'Community_Centered_Connectivity__c') {
    //                     newRecord.Community_Centered_Connectivity_Solution__c = attach.parentRecordId; 
    //                 } else if (parentObjectType == 'ISOC_IXP__c') {
    //                     newRecord.IXP__c = attach.parentRecordId; 
    //                 } 
    //                 else {
    //                     // Optional: Handle unsupported object types by skipping them
    //                     System.debug('Unsupported parent object type: ' + parentObjectType);
    //                     continue; // This skips the record and moves to the next in the loop
    //                 }

    //                 recordsToInsert.add(newRecord);
    //             } else {
    //                 // Optional: Log that a duplicate was skipped
    //                 System.debug('Skipping duplicate attachment creation for Cloud Storage Item ID: ' + attach.oneDriveItemId);
    //             }
    //         }

    //         if (!recordsToInsert.isEmpty()) {
    //             insert recordsToInsert;
    //         }
    //         return true;

    //     } catch (Exception e) {
    //         System.debug('Error creating attachment records: ' + e.getMessage());
    //         throw new AuraHandledException(e.getMessage());
    //     }
    // }

    @AuraEnabled
    public static FileContentResponse getPreviewUrl(String itemId) {
        System.debug('getPreviewUrl - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) {
            return createError('Item ID is required.');
        }

        try {
            // You will need to implement the callout logic in your CloudStorageService.
            // This service method should make a POST request to the Graph API's /preview endpoint.
            // See Microsoft Graph API documentation for details.
            String embedUrl = CloudStorageService.getEmbeddablePreviewUrl(itemId);

            if (String.isNotBlank(embedUrl)) {
                FileContentResponse res = new FileContentResponse();
                res.success = true;
                // We can reuse the 'base64Data' property to carry the URL.
                res.base64Data = embedUrl; 
                return res;
            } else {
                return createError('Could not retrieve an embeddable preview URL.');
            }

        } catch (Exception e) {
            System.debug('getPreviewUrl - EXCEPTION: ' + e.getMessage());
            return createError('An error occurred: ' + e.getMessage());
        }
    }
        
    @AuraEnabled
    public static Boolean unarchiveFile(String itemId, String objectApiName, Id recordId) {
        System.debug('CloudStorageController.unarchiveFile - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) { return false; }
    
        // Security checks
        if (!hasObjectAccess(objectApiName, recordId)) { 
            System.debug('CloudStorageController.unarchiveFile - Access Denied.');
            return false; 
        }
        ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        if (mapping == null || !mapping.Active__c) { 
            System.debug('CloudStorageController.unarchiveFile - No active mapping.');
            return false; 
        }
    
        try {
            Boolean unarchiveSuccess = CloudStorageService.unarchiveFile(itemId);
    
            
            return unarchiveSuccess;
        } catch (Exception e) {
            System.debug('CloudStorageController.unarchiveFile error: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while unarchiving the file.');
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
            System.debug('Error checking portal user: ' + e.getMessage());
            return true;
        }
    }

    @AuraEnabled
    public static String checkBatchUpload(String objectApiName, Id recordId, Long totalBatchSize) {
        // First, check if the current user is a portal user
        if (isCurrentUserPortal()) {
            System.debug('CloudStorageController.checkBatchUpload - Portal user detected. Checking 15MB total limit.');
            try {
                // Get mapping to find the folder path
                ISOC_CECloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    System.debug('CloudStorageController.checkBatchUpload - No mapping found.');
                    return 'No Cloud Storage mapping found for this object.'; 
                }
                
                String folderPath = buildFolderPath(mapping.Folder_Template__c, objectApiName, recordId);
                
                // Define the 15MB limit
                Long maxTotalFolderSize = 15 * 1024 * 1024; // 15 MB in bytes
                
                // Get the current size of all files in the folder
                Long currentFolderSize = getFolderTotalSize(folderPath);
                
                System.debug('CloudStorageController.checkBatchUpload - Current Size=' + currentFolderSize + 
                                ', New Batch Size=' + totalBatchSize + ', Limit=' + maxTotalFolderSize);

                // Check if adding the new batch exceeds the limit
                if ((currentFolderSize + totalBatchSize) > maxTotalFolderSize) {
                    System.debug('CloudStorageController.checkBatchUpload - Limit exceeded.');
                    
                    // Use the DTO's formatter for user-friendly error messages
                    String currentSizeDisplay = CloudStorageFileDTO.formatFileSize(currentFolderSize);
                    String batchSizeDisplay = CloudStorageFileDTO.formatFileSize(totalBatchSize);
                    
                    return 'Upload failed. Adding this batch (' + batchSizeDisplay + 
                           ') would exceed the 15 MB total limit for this folder. ' +
                           'Current folder size: ' + currentSizeDisplay + '.';
                }
                
                System.debug('CloudStorageController.checkBatchUpload - Within limit.');
                
            } catch (Exception e) {
                System.debug('CloudStorageController.checkBatchUpload - Error: ' + e.getMessage());
                return 'An error occurred while verifying folder size: ' + e.getMessage();
            }
        }
        
        return null;
    }
}