/**
    * Controller class for Cloud Storage LWC components
    * Provides @AuraEnabled methods with proper security and sharing
    */
    global with sharing class ISOC_CloudStorageController {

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
                String downloadUrl = ISOC_CloudStorageService.getDownloadUrl(itemId);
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
        * @return ISOC_CloudStorageFolderResponse with files and pagination info
        */
        @AuraEnabled(cacheable=true)
        public static ISOC_CloudStorageFolderResponse getFiles(String objectApiName, Id recordId, Integer pageSize, String nextToken, String searchFilter,String cacheBuster) {
            System.debug('ISOC_CloudStorageController.getFiles - START');
            System.debug('Parameters: objectApiName=' + objectApiName + ', recordId=' + recordId + ', pageSize=' + pageSize + ', nextToken=' + nextToken + ', searchFilter=' + searchFilter);
            
            try {
                // Validate inputs
                if (String.isBlank(objectApiName) || recordId == null) {
                    System.debug('ISOC_CloudStorageController.getFiles - Invalid parameters');
                    return ISOC_CloudStorageFolderResponse.createError('Invalid parameters: objectApiName and recordId are required', '');
                }
                
                // Check object access
                System.debug('ISOC_CloudStorageController.getFiles - Checking object access');
                if (!hasObjectAccess(objectApiName, recordId)) {
                    System.debug('ISOC_CloudStorageController.getFiles - Access denied to record');
                    return ISOC_CloudStorageFolderResponse.createError('Access denied to record', '');
                }
                
                // Get mapping configuration
                System.debug('ISOC_CloudStorageController.getFiles - Getting mapping configuration');
                ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    System.debug('ISOC_CloudStorageController.getFiles - No mapping found for object: ' + objectApiName);
                    return ISOC_CloudStorageFolderResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, '');
                }
                
                System.debug('ISOC_CloudStorageController.getFiles - Mapping found: ' + mapping.DeveloperName + ', Active: ' + mapping.ISOC_Active__c);
                if (!mapping.ISOC_Active__c) {
                    System.debug('ISOC_CloudStorageController.getFiles - Mapping is inactive');
                    return ISOC_CloudStorageFolderResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, '');
                }
                
                // Build folder path from template
                String folderPath = buildFolderPath(mapping.ISOC_Folder_Template__c, objectApiName, recordId);
                System.debug('ISOC_CloudStorageController.getFiles - Built folder path: ' + folderPath);
                
                // Set default page size if not provided
                if (pageSize == null || pageSize <= 0) {
                    pageSize = Integer.valueOf(mapping.ISOC_PageSize__c != null ? mapping.ISOC_PageSize__c : 10);
                }
                System.debug('ISOC_CloudStorageController.getFiles - Using page size: ' + pageSize);
                
                // Call Cloud Storage service
                System.debug('ISOC_CloudStorageController.getFiles - Calling ISOC_CloudStorageService.listFiles');
                ISOC_CloudStorageFolderResponse response = ISOC_CloudStorageService.listFiles(folderPath, pageSize, nextToken);
                System.debug('ISOC_CloudStorageController.getFiles - Service response: success=' + response.success + ', fileCount=' + (response.files != null ? response.files.size() : 0));
                
                // Apply search filter if provided
                if (String.isNotBlank(searchFilter) && response.success && response.files != null) {
                    System.debug('ISOC_CloudStorageController.getFiles - Applying search filter: ' + searchFilter);
                    Integer originalCount = response.files.size();
                    response.files = filterFiles(response.files, searchFilter);
                    response.totalCount = response.files.size();
                    System.debug('ISOC_CloudStorageController.getFiles - Filtered from ' + originalCount + ' to ' + response.files.size() + ' files');
                }
                
                System.debug('ISOC_CloudStorageController.getFiles - END - Returning ' + (response.files != null ? response.files.size() : 0) + ' files');
                return response;
                
            } catch (Exception e) {
                System.debug('ISOC_CloudStorageController.getFiles error: ' + e.getMessage());
                System.debug('ISOC_CloudStorageController.getFiles stack trace: ' + e.getStackTraceString());
                return ISOC_CloudStorageFolderResponse.createError('Error retrieving files: ' + e.getMessage(), '');
            }
        }
        
        /**
        * Initialize file upload
        * @param objectApiName API name of the Salesforce object
        * @param recordId ID of the Salesforce record
        * @param fileName Name of the file to upload
        * @param fileSize Size of the file in bytes
        * @param mimeType MIME type of the file
        * @return ISOC_UploadInitResponse with upload session info
        */
        @AuraEnabled
        public static ISOC_UploadInitResponse initUpload(String objectApiName, Id recordId, String fileName, Long fileSize, String mimeType) {
            System.debug('ISOC_CloudStorageController.initUpload - START');
            System.debug('Parameters: objectApiName=' + objectApiName + ', recordId=' + recordId + ', fileName=' + fileName + ', fileSize=' + fileSize + ', mimeType=' + mimeType);
            
            try {
                // Validate inputs
                if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName) || fileSize == null) {
                    System.debug('ISOC_CloudStorageController.initUpload - Invalid parameters');
                    return ISOC_UploadInitResponse.createError('Invalid parameters', fileName, fileSize);
                }
                
                // Check object access
                System.debug('ISOC_CloudStorageController.initUpload - Checking object access');
                if (!hasObjectAccess(objectApiName, recordId)) {
                    System.debug('ISOC_CloudStorageController.initUpload - Access denied to record');
                    return ISOC_UploadInitResponse.createError('Access denied to record', fileName, fileSize);
                }
                
                // Get mapping configuration
                System.debug('ISOC_CloudStorageController.initUpload - Getting mapping configuration');
                ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
                if (mapping == null) {
                    System.debug('ISOC_CloudStorageController.initUpload - No mapping found for object: ' + objectApiName);
                    return ISOC_UploadInitResponse.createError('No Cloud Storage mapping found for object: ' + objectApiName, fileName, fileSize);
                }
                
                System.debug('ISOC_CloudStorageController.initUpload - Mapping found: ' + mapping.DeveloperName + ', Active: ' + mapping.ISOC_Active__c + ', Allow_Upload: ' + mapping.ISOC_Allow_Upload__c);
                if (!mapping.ISOC_Active__c) {
                    System.debug('ISOC_CloudStorageController.initUpload - Mapping is inactive');
                    return ISOC_UploadInitResponse.createError('OneDrive mapping is inactive for object: ' + objectApiName, fileName, fileSize);
                }
                
                if (!mapping.ISOC_Allow_Upload__c) {
                    System.debug('ISOC_CloudStorageController.initUpload - Upload not allowed');
                    return ISOC_UploadInitResponse.createError('Upload not allowed for object: ' + objectApiName, fileName, fileSize);
                }
                
                // Validate file size
                if (mapping.ISOC_Max_File_Size_MB__c != null) {
                    Decimal maxSizeBytesDecimal = mapping.ISOC_Max_File_Size_MB__c * 1024 * 1024;
                    Long maxSizeBytes = maxSizeBytesDecimal.longValue();
                    System.debug('ISOC_CloudStorageController.initUpload - File size validation: fileSize=' + fileSize + ', maxSizeBytes=' + maxSizeBytes);
                    if (fileSize > maxSizeBytes) {
                        System.debug('ISOC_CloudStorageController.initUpload - File size exceeds limit');
                        return ISOC_UploadInitResponse.createError(
                            'File size exceeds maximum allowed size of ' + mapping.ISOC_Max_File_Size_MB__c + ' MB',
                            fileName,
                            fileSize
                        );
                    }
                }
                
                // Validate MIME type
                if (String.isNotBlank(mapping.ISOC_Allowed_Mime_Types__c) && String.isNotBlank(mimeType)) {
                    System.debug('ISOC_CloudStorageController.initUpload - Validating MIME type: ' + mimeType + ' against allowed: ' + mapping.ISOC_Allowed_Mime_Types__c);
                    List<String> allowedTypes = mapping.ISOC_Allowed_Mime_Types__c.split(',');
                    Boolean isAllowed = false;
                    for (String allowedType : allowedTypes) {
                        if (mimeType.toLowerCase().contains(allowedType.trim().toLowerCase())) {
                            isAllowed = true;
                            break;
                        }
                    }
                    System.debug('ISOC_CloudStorageController.initUpload - MIME type validation result: ' + isAllowed);
                    if (!isAllowed) {
                        System.debug('ISOC_CloudStorageController.initUpload - MIME type not allowed');
                        return ISOC_UploadInitResponse.createError(
                            'File type not allowed. Allowed types: ' + mapping.ISOC_Allowed_Mime_Types__c,
                            fileName,
                            fileSize
                        );
                    }
                }
                
                // Build folder path
                String folderPath = buildFolderPath(mapping.ISOC_Folder_Template__c, objectApiName, recordId);
                System.debug('ISOC_CloudStorageController.initUpload - Built folder path: ' + folderPath);
                
                // Check if we need chunked upload
                System.debug('ISOC_CloudStorageController.initUpload - Checking upload type: fileSize=' + fileSize + ', threshold=' + ISOC_UploadInitResponse.CHUNKED_UPLOAD_THRESHOLD);
                if (fileSize > ISOC_UploadInitResponse.CHUNKED_UPLOAD_THRESHOLD) {
                    System.debug('ISOC_CloudStorageController.initUpload - Using chunked upload');
                    return ISOC_CloudStorageService.createUploadSession(folderPath, fileName, fileSize);
                } else {
                    System.debug('ISOC_CloudStorageController.initUpload - Using simple upload');
                    return ISOC_UploadInitResponse.createSimpleUpload(fileName, fileSize);
                }
                
            } catch (Exception e) {
                System.debug('ISOC_CloudStorageController.initUpload error: ' + e.getMessage());
                System.debug('ISOC_CloudStorageController.initUpload stack trace: ' + e.getStackTraceString());
                return ISOC_UploadInitResponse.createError('Error initializing upload: ' + e.getMessage(), fileName, fileSize);
            }
        }

        @AuraEnabled
    public static ISOC_UploadChunkResponse uploadChunk(
        String uploadUrl, String base64Data, Integer startByte, Integer endByte, Long totalSize, 
        String objectApiName, Id recordId, String fileName
    ) {
        // Since chunking is now handled client-side, this method is ONLY for simple uploads.
        // A simple upload will not have an uploadUrl.
        if (String.isNotBlank(uploadUrl)) {
            // This path should no longer be used. Return an error if it is.
            return ISOC_UploadChunkResponse.createError('Invalid operation: Chunked uploads must be handled client-side.', 0, 0, totalSize);
        }

        try {
            if (String.isBlank(objectApiName) || recordId == null || String.isBlank(fileName)) {
                return ISOC_UploadChunkResponse.createError('Missing parameters for simple upload', 1, 0, totalSize);
            }
            if (String.isBlank(base64Data)) {
                return ISOC_UploadChunkResponse.createError('No file data provided for simple upload', 0, 0, totalSize);
            }

            Blob fileData = EncodingUtil.base64Decode(base64Data);

            ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
            if (mapping == null) {
                return ISOC_UploadChunkResponse.createError('No Cloud Storage mapping found', 1, 0, totalSize);
            }
            
            String folderPath = buildFolderPath(mapping.ISOC_Folder_Template__c, objectApiName, recordId);
            ISOC_CloudStorageFileDTO uploadedFile = ISOC_CloudStorageService.simpleUpload(folderPath, fileName, fileData);
            System.debug('ISOC_CloudStorageFileDTO'+uploadedFile);
            if (uploadedFile != null) {
                return ISOC_UploadChunkResponse.createSimpleUploadComplete(uploadedFile, totalSize);
            } else {
                return ISOC_UploadChunkResponse.createError('Simple upload failed', 1, 0, totalSize);
            }
            
        } catch (Exception e) {
            return ISOC_UploadChunkResponse.createError('Error during simple upload: ' + e.getMessage(), 0, 0, totalSize);
        }
    }
        
        /**
        * Get download URL for a file
        * @param itemId Cloud Storage item ID
        * @return ISOC_FileMetaResponse with download URL
        */
        @AuraEnabled
        public static ISOC_FileMetaResponse getDownloadUrl(String itemId) {
            System.debug('ISOC_CloudStorageController.getDownloadUrl - START');
            System.debug('Parameters: itemId=' + itemId);
            
            try {
                if (String.isBlank(itemId)) {
                    System.debug('ISOC_CloudStorageController.getDownloadUrl - Item ID is required');
                    return ISOC_FileMetaResponse.createError('Item ID is required');
                }
                
                System.debug('ISOC_CloudStorageController.getDownloadUrl - Getting file metadata');
                ISOC_CloudStorageFileDTO file = ISOC_CloudStorageService.getFile(itemId);
                if (file != null) {
                    System.debug('ISOC_CloudStorageController.getDownloadUrl - File found, getting download URL');
                    String downloadUrl = ISOC_CloudStorageService.getDownloadUrl(itemId);
                    ISOC_FileMetaResponse response = ISOC_FileMetaResponse.fromFileDTO(file);
                    response.downloadUrl = downloadUrl;
                    System.debug('ISOC_CloudStorageController.getDownloadUrl - Download URL retrieved successfully');
                    return response;
                } else {
                    System.debug('ISOC_CloudStorageController.getDownloadUrl - File not found');
                    return ISOC_FileMetaResponse.createError('File not found');
                }
                
            } catch (Exception e) {
                System.debug('ISOC_CloudStorageController.getDownloadUrl error: ' + e.getMessage());
                System.debug('ISOC_CloudStorageController.getDownloadUrl stack trace: ' + e.getStackTraceString());
                return ISOC_FileMetaResponse.createError('Error getting download URL: ' + e.getMessage());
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
        //     System.debug('ISOC_CloudStorageController.deleteFile - START');
        //     System.debug('Parameters: itemId=' + itemId + ', objectApiName=' + objectApiName + ', recordId=' + recordId);
            
        //     try {
        //         if (String.isBlank(itemId)) {
        //             System.debug('ISOC_CloudStorageController.deleteFile - Item ID is blank');
        //             return false;
        //         }
                
        //         // Check object access
        //         System.debug('ISOC_CloudStorageController.deleteFile - Checking object access');
        //         if (!hasObjectAccess(objectApiName, recordId)) {
        //             System.debug('ISOC_CloudStorageController.deleteFile - Access denied');
        //             return false;
        //         }
                
        //         // Get mapping configuration to check if delete is allowed
        //         System.debug('ISOC_CloudStorageController.deleteFile - Getting mapping configuration');
        //         ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        //         if (mapping == null || !mapping.ISOC_Active__c) {
        //             System.debug('ISOC_CloudStorageController.deleteFile - No mapping found or mapping inactive');
        //             return false;
        //         }
                
        //         System.debug('ISOC_CloudStorageController.deleteFile - Calling ISOC_CloudStorageService.deleteFile');
        //         Boolean result = ISOC_CloudStorageService.deleteFile(itemId);
        //         System.debug('ISOC_CloudStorageController.deleteFile - Delete result: ' + result);
        //         return result;
                
        //     } catch (Exception e) {
        //         System.debug('ISOC_CloudStorageController.deleteFile error: ' + e.getMessage());
        //         System.debug('ISOC_CloudStorageController.deleteFile stack trace: ' + e.getStackTraceString());
        //         return false;
        //     }
        // }

        // Modified deleteFile method
        // @AuraEnabled
        // public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
        //     System.debug('ISOC_CloudStorageController.deleteFile - START for itemId: ' + itemId);
        //     if (String.isBlank(itemId)) { return false; }

        //     // Security checks remain the same
        //     if (!hasObjectAccess(objectApiName, recordId)) { return false; }
        //     ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        //     if (mapping == null || !mapping.ISOC_Active__c) { return false; }

        //     try {
        //         // Step 1: Get file metadata BEFORE deleting to capture the webUrl
        //         ISOC_CloudStorageFileDTO fileInfo = ISOC_CloudStorageService.getFile(itemId);

        //         // Step 2: Delete the file from OneDrive. This is the primary action.
        //         Boolean oneDriveDeleteSuccess = ISOC_CloudStorageService.deleteFile(itemId);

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
        //         System.debug('ISOC_CloudStorageController.deleteFile error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
        //         return false;
        //     }
        // }
        @AuraEnabled
        public static Boolean deleteFile(String itemId, String objectApiName, Id recordId) {
            System.debug('ISOC_CloudStorageController.archiveFile - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) {
            System.debug('ISOC_CloudStorageController.archiveFile - Error: Item ID is required.');
            return false;
        }

        // --- Security and Mapping Checks (retained from original method) ---
        if (!hasObjectAccess(objectApiName, recordId)) {
            System.debug('ISOC_CloudStorageController.archiveFile - Error: Access denied.');
            return false;
        }
        ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        if (mapping == null || !mapping.ISOC_Active__c) {
            System.debug('ISOC_CloudStorageController.archiveFile - Error: No active mapping found.');
            return false;
        }

        try {
            // Step 1: Get the file's metadata before moving it.
            // This is needed to find the corresponding Salesforce record via its URL.
            ISOC_CloudStorageFileDTO fileInfo = ISOC_CloudStorageService.getFile(itemId);

            // Step 2: Call the service to move the file to the 'ARCHIVED' folder.
            // This reuses the logic we created earlier.
            Boolean oneDriveMoveSuccess = ISOC_CloudStorageService.moveFileToArchivedFolder(itemId);
            System.debug('ISOC_CloudStorageService.moveFileToArchivedFolder result: ' + oneDriveMoveSuccess);

            // Step 3: If the move was successful, update the Salesforce record's status.
            if (oneDriveMoveSuccess && fileInfo != null && String.isNotBlank(fileInfo.webUrl)) {
                System.debug('OneDrive move successful. Searching for SF record with URL: ' + fileInfo.webUrl);

                // Find the Salesforce record using the webUrl.
                List<ISOC_Attachments__c> attachmentsToUpdate = [
                    SELECT Id FROM ISOC_Attachments__c
                    WHERE ISOC_URL__c = :fileInfo.webUrl
                    LIMIT 1
                ];

                if (!attachmentsToUpdate.isEmpty()) {
                    System.debug('Found attachment record to update: ' + attachmentsToUpdate[0].Id);
                    ISOC_Attachments__c attachment = attachmentsToUpdate[0];
                    
                    // *** ASSUMPTION: You have a field like 'Status__c' on your object. ***
                    attachment.ISOC_Status__c = 'Archived'; 

                    Database.update(attachment, false); // Update the record
                    System.debug('Salesforce attachment record status updated to Archived.');
                } else {
                    System.debug('No matching Salesforce attachment found to update status for the archived file.');
                }
            } else if (oneDriveMoveSuccess) {
                System.debug('OneDrive file was archived, but its metadata could not be retrieved to update the SF record.');
            }

            // Return the success status of the primary action (moving the file in OneDrive).
            return oneDriveMoveSuccess;

        } catch (Exception e) {
            System.debug('ISOC_CloudStorageController.archiveFile error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
            // Propagate a generic error to the front-end component.
            throw new AuraHandledException('An error occurred while archiving the file: ' + e.getMessage());
        }
        }
        
        /**
        * Get Cloud Storage mapping configuration for an object
        * @param objectApiName API name of the Salesforce object
        * @return ISOC_CloudStorage_Mapping__mdt record or null
        */
        @AuraEnabled(cacheable=true)
        public static ISOC_CloudStorage_Mapping__mdt getMappingConfig(String objectApiName) {
            return getMappingForObject(objectApiName);
        }
        
        // Private helper methods
        
        /**
        * Get mapping configuration for an object
        */
        private static ISOC_CloudStorage_Mapping__mdt getMappingForObject(String objectApiName) {
            System.debug('ISOC_CloudStorageController.getMappingForObject - START');
            System.debug('Parameters: objectApiName=' + objectApiName);
            
            try {
                List<ISOC_CloudStorage_Mapping__mdt> mappings = [
                    SELECT Id, DeveloperName, ISOC_Object_API_Name__c, ISOC_Folder_Template__c, ISOC_Allow_Upload__c,
                        ISOC_Allowed_Mime_Types__c, ISOC_Max_File_Size_MB__c, ISOC_Show_Columns__c, ISOC_Sort_Default__c,
                        ISOC_PageSize__c, ISOC_Create_Folder_If_Not_Exist__c, ISOC_Thumbnail_Support__c,
                        ISOC_Public_Link_Type__c, ISOC_Active__c
                    FROM ISOC_CloudStorage_Mapping__mdt
                    WHERE ISOC_Object_API_Name__c = :objectApiName AND ISOC_Active__c = true
                    LIMIT 1
                ];
                
                System.debug('ISOC_CloudStorageController.getMappingForObject - Found ' + mappings.size() + ' mappings');
                ISOC_CloudStorage_Mapping__mdt result = mappings.isEmpty() ? null : mappings[0];
                if (result != null) {
                    System.debug('ISOC_CloudStorageController.getMappingForObject - Returning mapping: ' + result.DeveloperName);
                } else {
                    System.debug('ISOC_CloudStorageController.getMappingForObject - No mapping found');
                }
                return result;
            } catch (Exception e) {
                System.debug('ISOC_CloudStorageController.getMappingForObject error: ' + e.getMessage());
                System.debug('ISOC_CloudStorageController.getMappingForObject stack trace: ' + e.getStackTraceString());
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
            System.debug('ISOC_CloudStorageController.buildFolderPath - START');
            System.debug('Parameters: template=' + template + ', objectApiName=' + objectApiName + ', recordId=' + recordId);
            
            if (String.isBlank(template)) {
                String defaultPath = '/Salesforce/' + objectApiName + '/' + recordId;
                System.debug('ISOC_CloudStorageController.buildFolderPath - Using default path: ' + defaultPath);
                return defaultPath;
            }
            
            String folderPath = template;
            System.debug('ISOC_CloudStorageController.buildFolderPath - Starting with template: ' + folderPath);
            
            folderPath = folderPath.replace('{Object}', objectApiName);
            folderPath = folderPath.replace('{RecordId}', String.valueOf(recordId));
            System.debug('ISOC_CloudStorageController.buildFolderPath - After basic replacements: ' + folderPath);
            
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
                System.debug('ISOC_CloudStorageController.buildFolderPath - Found direct field tokens: ' + fieldsToQuery);
                try {
                    String fieldList = String.join(new List<String>(fieldsToQuery), ', ');
                    String query = 'SELECT ' + fieldList + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Query: ' + query);
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        SObject record = records[0];
                        for (String fieldName : fieldsToQuery) {
                            Object fieldValue = record.get(fieldName);
                            String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                            System.debug('ISOC_CloudStorageController.buildFolderPath - Field ' + fieldName + ' value: ' + fieldValueStr);
                            // Sanitize field value for folder name
                            fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                            System.debug('ISOC_CloudStorageController.buildFolderPath - Sanitized field value: ' + fieldValueStr);
                            folderPath = folderPath.replace('{' + fieldName + '}', fieldValueStr);
                        }
                    } else {
                        System.debug('ISOC_CloudStorageController.buildFolderPath - No records found for field query');
                        // Replace field tokens with recordId as fallback
                        for (String fieldName : fieldsToQuery) {
                            folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                        }
                    }
                } catch (Exception e) {
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Error processing field tokens: ' + e.getMessage());
                    // Fall back to record ID if field processing fails
                    for (String fieldName : fieldsToQuery) {
                        folderPath = folderPath.replace('{' + fieldName + '}', String.valueOf(recordId));
                    }
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Fallback to recordId: ' + folderPath);
                }
            }
            
            // Handle legacy field tokens like {Field:Name} for backward compatibility
            Pattern fieldPattern = Pattern.compile('\\{Field:([^}]+)\\}');
            Matcher fieldMatcher = fieldPattern.matcher(folderPath);
            
            if (fieldMatcher.find()) {
                System.debug('ISOC_CloudStorageController.buildFolderPath - Found legacy field token, processing...');
                try {
                    String fieldName = fieldMatcher.group(1);
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Legacy field name: ' + fieldName);
                    String query = 'SELECT ' + fieldName + ' FROM ' + objectApiName + ' WHERE Id = :recordId LIMIT 1';
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Legacy query: ' + query);
                    List<SObject> records = Database.query(query);
                    
                    if (!records.isEmpty()) {
                        Object fieldValue = records[0].get(fieldName);
                        String fieldValueStr = fieldValue != null ? String.valueOf(fieldValue) : 'Unknown';
                        System.debug('ISOC_CloudStorageController.buildFolderPath - Legacy field value: ' + fieldValueStr);
                        // Sanitize field value for folder name
                        fieldValueStr = fieldValueStr.replaceAll('[^a-zA-Z0-9\\-_\\s]', '_');
                        System.debug('ISOC_CloudStorageController.buildFolderPath - Sanitized legacy field value: ' + fieldValueStr);
                        folderPath = fieldMatcher.replaceAll(fieldValueStr);
                    } else {
                        System.debug('ISOC_CloudStorageController.buildFolderPath - No records found for legacy field query');
                    }
                } catch (Exception e) {
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Error processing legacy field token: ' + e.getMessage());
                    // Fall back to record ID if field processing fails
                    folderPath = fieldMatcher.replaceAll(String.valueOf(recordId));
                    System.debug('ISOC_CloudStorageController.buildFolderPath - Legacy fallback to recordId: ' + folderPath);
                }
            }
            
            // Ensure path starts with /
            if (!folderPath.startsWith('/')) {
                folderPath = '/' + folderPath;
            }
            
            System.debug('ISOC_CloudStorageController.buildFolderPath - Final path: ' + folderPath);
            return folderPath;
        }
        
        /**
        * Filter files based on search criteria
        */
        private static List<ISOC_CloudStorageFileDTO> filterFiles(List<ISOC_CloudStorageFileDTO> files, String searchFilter) {
            if (String.isBlank(searchFilter)) {
                return files;
            }
            
            List<ISOC_CloudStorageFileDTO> filteredFiles = new List<ISOC_CloudStorageFileDTO>();
            String lowerSearchFilter = searchFilter.toLowerCase();
            
            for (ISOC_CloudStorageFileDTO file : files) {
                if (file.name != null && file.name.toLowerCase().contains(lowerSearchFilter)) {
                    filteredFiles.add(file);
                }
            }
            
            return filteredFiles;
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
    //                 ISOC_OneDrive_Item_ID__c = attach.oneDriveItemId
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
    //             } else if (parentObjectType == 'ISOC_Sustainable_Technical_Community__c') {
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

    @AuraEnabled
    public static Boolean createAttachmentRecords(List<AttachmentWrapper> attachments) {
        if (attachments == null || attachments.isEmpty()) {
            return false;
        }

        try {
            // --- START: DUPLICATE CHECK LOGIC ---

            // 1. Collect all incoming Cloud Storage Item IDs from the upload batch
            Set<String> incomingItemIds = new Set<String>();
            for (AttachmentWrapper attach : attachments) {
                if (String.isNotBlank(attach.oneDriveItemId)) {
                    incomingItemIds.add(attach.oneDriveItemId);
                }
            }

            // If no valid IDs were passed, no action is needed.
            if (incomingItemIds.isEmpty()) {
                return true;
            }

            // 2. Query for existing records with these IDs and store them in a Set for fast lookup
            Set<String> existingItemIds = new Set<String>();
            for (ISOC_Attachments__c existingAttachment : [
                SELECT ISOC_OneDrive_Item_ID__c
                FROM ISOC_Attachments__c
                WHERE ISOC_OneDrive_Item_ID__c IN :incomingItemIds
            ]) {
                existingItemIds.add(existingAttachment.ISOC_OneDrive_Item_ID__c);
            }

            // --- END: DUPLICATE CHECK LOGIC ---


            List<ISOC_Attachments__c> recordsToInsert = new List<ISOC_Attachments__c>();
            
            for (AttachmentWrapper attach : attachments) {
                
                // 3. Only proceed if the current item ID is not a duplicate
                if (String.isNotBlank(attach.oneDriveItemId) && !existingItemIds.contains(attach.oneDriveItemId)) {
                    
                    // This is a new, unique record, so we create it
                    ISOC_Attachments__c newRecord = new ISOC_Attachments__c(
                        Name = attach.fileName,
                        ISOC_URL__c = attach.fileUrl,
                        ISOC_Attachment_Type__c = attach.attachmentType,
                        ISOC_OneDrive_Item_ID__c = attach.oneDriveItemId
                    );

                    String parentObjectType = attach.parentRecordId.getSObjectType().getDescribe().getName();

                    // Conditionally populate the correct lookup field based on the object type
                    if (parentObjectType == 'ISOC_Work_Engagement__c') {
                        newRecord.ISOC_Work_Engagement__c = attach.parentRecordId;
                    } 
                    // Add other potential parent objects here
                    else if (parentObjectType == 'EventApi__Event__c') {
                        newRecord.ISOC_Event__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Outgoing_Grants__c') {
                        newRecord.ISOC_Grants__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Training__c') {
                        newRecord.ISOC_Training__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'Partner_Engagement__c') {
                        newRecord.ISOC_Partner_Engagement__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Advocacy_Action__c') {
                        newRecord.ISOC_Advocacy_Action__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Sustainable_Technical_Community__c') {
                        newRecord.ISOC_Sustainable_Technical_Community__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Actors__c') {
                        newRecord.ISOC_Actors__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Paper_Submission__c') {
                        newRecord.ISOC_Paper_Submission__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Reference__c') {
                        newRecord.ISOC_Reference__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Awards__c') {
                        newRecord.ISOC_Awards__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Fellow__c') {
                        newRecord.ISOC_Fellow__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Community_Centered_Connectivity__c') {
                        newRecord.ISOC_Community_Centered_Connectivity__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_IXP__c') {
                        newRecord.ISOC_IXP__c = attach.parentRecordId; 
                    } else if (parentObjectType == 'ISOC_Research__c') {
                        newRecord.ISOC_Research__c = attach.parentRecordId; 
                    } 
                    else {
                        // Optional: Handle unsupported object types by skipping them
                        System.debug('Unsupported parent object type: ' + parentObjectType);
                        continue; // This skips the record and moves to the next in the loop
                    }

                    recordsToInsert.add(newRecord);
                } else {
                    // Optional: Log that a duplicate was skipped
                    System.debug('Skipping duplicate attachment creation for Cloud Storage Item ID: ' + attach.oneDriveItemId);
                }
            }

            if (!recordsToInsert.isEmpty()) {
                insert recordsToInsert;
            }
            return true;

        } catch (Exception e) {
            System.debug('Error creating attachment records: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static FileContentResponse getPreviewUrl(String itemId) {
        System.debug('getPreviewUrl - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) {
            return createError('Item ID is required.');
        }

        try {
            // You will need to implement the callout logic in your ISOC_CloudStorageService.
            // This service method should make a POST request to the Graph API's /preview endpoint.
            // See Microsoft Graph API documentation for details.
            String embedUrl = ISOC_CloudStorageService.getEmbeddablePreviewUrl(itemId);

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
        System.debug('ISOC_CloudStorageController.unarchiveFile - START for itemId: ' + itemId);
        if (String.isBlank(itemId)) { return false; }
    
        // Security checks
        if (!hasObjectAccess(objectApiName, recordId)) { 
            System.debug('ISOC_CloudStorageController.unarchiveFile - Access Denied.');
            return false; 
        }
        ISOC_CloudStorage_Mapping__mdt mapping = getMappingForObject(objectApiName);
        if (mapping == null || !mapping.ISOC_Active__c) { 
            System.debug('ISOC_CloudStorageController.unarchiveFile - No active mapping.');
            return false; 
        }
    
        try {
            Boolean unarchiveSuccess = ISOC_CloudStorageService.unarchiveFile(itemId);
    
            
            return unarchiveSuccess;
        } catch (Exception e) {
            System.debug('ISOC_CloudStorageController.unarchiveFile error: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while unarchiving the file.');
        }
    }
}