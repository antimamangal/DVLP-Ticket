/**
 * Service class for Cloud Storage API integration
 * Handles all Cloud Storage REST API calls using Named Credentials
 */
public with sharing class CloudStorageService {

    // Named Credential for Cloud Storage API calls
    private static final String NAMED_CREDENTIAL = 'callout:CloudStorage_NC';

    // Cloud Storage API endpoints
    private static final String GRAPH_API_BASE = '/v1.0';

    // Templates for the endpoints, using {0} as a placeholder for the User ID from a Custom Label.
    private static final String DRIVE_ROOT_TEMPLATE = '/users/{0}/drive/root:';
    private static final String DRIVE_ITEMS_TEMPLATE = '/users/{0}/drive/items';

    // HTTP timeout in milliseconds
    private static final Integer TIMEOUT_MS = 120000;  // 2 minutes

    /**
     * List files in a Cloud Storage folder
     */
    public static CloudStorageFolderResponse listFiles(String folderPath, Integer pageSize, String nextToken) {
        try {
            String endpoint = buildListFilesEndpoint(folderPath, pageSize, nextToken);
            HttpResponse response = makeHttpRequest('GET', endpoint, null);
            System.debug('response.getStatusCode() -> ' + response.getStatusCode());
            System.debug('response.getBody() -> '  + response.getBody());

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return CloudStorageFolderResponse.fromJson(responseData, folderPath);
            } else if (response.getStatusCode() == 404) {
                // Folder not found - return empty response
                CloudStorageFolderResponse emptyResponse = new CloudStorageFolderResponse();
                emptyResponse.folderPath = folderPath;
                emptyResponse.success = true;
                return emptyResponse;
            } else {
                return CloudStorageFolderResponse.createError(
                    'Failed to list files: ' + response.getStatus() + ' - ' + response.getBody(),
                    folderPath
                );
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.listFiles error: ' + e.getMessage());
            return CloudStorageFolderResponse.createError(
                'Error listing files: ' + e.getMessage(),
                folderPath
            );
        }
    }

    /**
     * Get metadata for a specific file
     */
    public static CloudStorageFileDTO getFile(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return CloudStorageFileDTO.fromJson(responseData);
            } else {
                System.debug('Failed to get file: ' + response.getStatus() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.getFile error: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Create upload session for large files
     */
    public static UploadInitResponse createUploadSession(String folderPath, String fileName, Long fileSize) {
        try {
            // Ensure folder exists first
            if (!ensureFolderExists(folderPath)) {
                return UploadInitResponse.createError(
                    'Failed to create or access folder: ' + folderPath,
                    fileName,
                    fileSize
                );
            }

            // Resolve conflict-safe name in the destination folder before creating session
            String destinationFolderId = getFolderIdByPath(folderPath);
            if (String.isBlank(destinationFolderId)) {
                return UploadInitResponse.createError(
                    'Failed to resolve destination folder ID for: ' + folderPath,
                    fileName,
                    fileSize
                );
            }
            Set<String> existingNamesLower = getChildNamesLowerByFolderId(destinationFolderId);
            String finalFileName = getAvailableFileName(fileName, existingNamesLower);

            String encodedFileName = EncodingUtil.urlEncode(finalFileName, 'UTF-8');
            String filePath = folderPath.endsWith('/') ? folderPath + encodedFileName : folderPath + '/' + encodedFileName;
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + filePath + ':/createUploadSession';

            Map<String, Object> requestBody = new Map<String, Object>{
                'item' => new Map<String, Object>{
                    '@microsoft.graph.conflictBehavior' => 'rename',
                    'name' => finalFileName
                }
            };

            HttpResponse response = makeHttpRequest('POST', endpoint, JSON.serialize(requestBody));

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                System.debug('resopnse'+responseData);
                // Return UploadInitResponse with the possibly adjusted file name
                return UploadInitResponse.fromJson(responseData, finalFileName, fileSize);
            } else {
                System.debug('Failed to create upload session: ' + response.getStatus() + ' - ' + response.getBody());
                return UploadInitResponse.createError(
                    'Failed to create upload session: ' + response.getStatus() + ' - ' + response.getBody(),
                    finalFileName,
                    fileSize
                );
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.createUploadSession error: ' + e.getMessage());
            return UploadInitResponse.createError(
                'Error creating upload session: ' + e.getMessage(),
                fileName,
                fileSize
            );
        }
    }

    /**
     * Upload a chunk of data to Cloud Storage
     */
    public static UploadChunkResponse uploadChunk(String uploadUrl, Blob chunk, Integer startByte, Integer endByte, Long totalSize) {
        try {
            HttpRequest request = new HttpRequest();
            request.setEndpoint(uploadUrl);
            request.setMethod('PUT');
            request.setBodyAsBlob(chunk);
            request.setTimeout(TIMEOUT_MS);

            // Set Content-Range header
            String contentRange = 'bytes ' + startByte + '-' + endByte + '/' + totalSize;
            request.setHeader('Content-Range', contentRange);
            request.setHeader('Content-Length', String.valueOf(chunk.size()));

            Http http = new Http();
            HttpResponse response = http.send(request);

            Integer chunkNumber = (startByte / (endByte - startByte + 1)) + 1;
            Long bytesUploaded = endByte + 1;

            if (response.getStatusCode() == 202) {
                // Chunk uploaded successfully, more chunks expected
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return UploadChunkResponse.fromJson(responseData, chunkNumber, bytesUploaded, totalSize);
            } else if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                // Upload complete
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return UploadChunkResponse.fromJson(responseData, chunkNumber, bytesUploaded, totalSize);
            } else {
                return UploadChunkResponse.createError(
                    'Chunk upload failed: ' + response.getStatus() + ' - ' + response.getBody(),
                    chunkNumber,
                    bytesUploaded,
                    totalSize
                );
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.uploadChunk error: ' + e.getMessage());
            return UploadChunkResponse.createError(
                'Error uploading chunk: ' + e.getMessage(),
                0,
                (Long)startByte,
                totalSize
            );
        }
    }

    /**
     * Simple upload for small files (< 4MB)
     */
    public static CloudStorageFileDTO simpleUpload(String folderPath, String fileName, Blob fileBody) {
        try {
            // Ensure folder exists first
            if (!ensureFolderExists(folderPath)) {
                System.debug('Failed to create or access folder: ' + folderPath);
                return null;
            }

            // Resolve conflict-safe name in the destination folder
            String destinationFolderId = getFolderIdByPath(folderPath);
            if (String.isBlank(destinationFolderId)) {
                System.debug('Failed to resolve destination folder ID for: ' + folderPath);
                return null;
            }
            Set<String> existingNamesLower = getChildNamesLowerByFolderId(destinationFolderId);
            String finalFileName = getAvailableFileName(fileName, existingNamesLower);

            String encodedFileName = EncodingUtil.urlEncode(finalFileName, 'UTF-8');
            String filePath = folderPath.endsWith('/') ? folderPath + finalFileName : folderPath + '/' + encodedFileName;
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + filePath + ':/content';

            HttpRequest request = new HttpRequest();
            request.setEndpoint(NAMED_CREDENTIAL + endpoint);
            request.setMethod('PUT');
            request.setBodyAsBlob(fileBody);
            request.setTimeout(TIMEOUT_MS);
            request.setHeader('Content-Type', 'application/octet-stream');

            Http http = new Http();
            HttpResponse response = http.send(request);

            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return CloudStorageFileDTO.fromJson(responseData);
            } else {
                System.debug('Simple upload failed: ' + response.getStatus() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.simpleUpload error: ' + e.getMessage());
            return null;
        }
    }

    /**
    * Create a folder in Cloud Storage.
    * This version corrects the endpoint for creating folders in the root.
    */
    public static Boolean createFolder(String folderPath) {
        try {
            // Check if the folder already exists
            String checkEndpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath;
            HttpResponse checkResponse = makeHttpRequest('GET', checkEndpoint, null);

            if (checkResponse.getStatusCode() == 200) {
                return true;
            }

            // Create folder structure recursively
            List<String> pathParts = folderPath.split('/');
            String currentPath = '';

            for (String part : pathParts) {
                if (String.isBlank(part)) continue;

                String parentPath = currentPath;
                currentPath = currentPath + '/' + part;

                // Check if this subfolder exists
                String levelCheckEndpoint = GRAPH_API_BASE + getDriveRootEndpoint() + currentPath;
                HttpResponse levelResponse = makeHttpRequest('GET', levelCheckEndpoint, null);

                if (levelResponse.getStatusCode() != 200) {
                    // Folder level does not exist, so create it.

                    // -- THIS IS THE FINAL CORRECTED LOGIC --
                    String createEndpoint;
                    if (String.isBlank(parentPath)) {
                        // For creating a folder in the root, the endpoint is .../root/children
                        createEndpoint = GRAPH_API_BASE + String.format(DRIVE_ROOT_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID }).replace(':', '') + '/children';
                    } else {
                        // For subfolders, the endpoint is .../root:/<path>:/children
                        createEndpoint = GRAPH_API_BASE + getDriveRootEndpoint() + parentPath + ':/children';
                    }

                    Map<String, Object> folderData = new Map<String, Object>{
                        'name' => part,
                        'folder' => new Map<String, Object>(),
                        '@microsoft.graph.conflictBehavior' => 'fail'
                    };

                    HttpResponse createResponse = makeHttpRequest('POST', createEndpoint, JSON.serialize(folderData));

                    if (createResponse.getStatusCode() != 201 && createResponse.getStatusCode() != 200) {
                        System.debug('Failed to create folder level: ' + part + ' - ' + createResponse.getBody());
                        return false;
                    }
                }
            }
            return true;
        } catch (Exception e) {
            System.debug('CloudStorageService.createFolder error: ' + e.getMessage());
            return false;
        }
    }


    /**
     * Delete a file from Cloud Storage
     */
    public static Boolean deleteFile(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('DELETE', endpoint, null);

            return response.getStatusCode() == 204;
        } catch (Exception e) {
            System.debug('CloudStorageService.deleteFile error: ' + e.getMessage());
            return false;
        }
    }

    /**
     * Get download URL for a file
     */
    public static String getDownloadUrl(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return (String) responseData.get('@microsoft.graph.downloadUrl');
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.getDownloadUrl error: ' + e.getMessage());
        }
        return null;
    }
    
    /**
     * Get Embeddable Preview URL for a file
     */
    private class PreviewResponse {
        public String getUrl;
    }

    public static String getEmbeddablePreviewUrl(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId + '/preview';
            String requestBody = '{}';
            HttpResponse res = makeHttpRequest('POST', endpoint, requestBody);

            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                PreviewResponse preview = (PreviewResponse) JSON.deserialize(res.getBody(), PreviewResponse.class);
                System.debug('Successfully retrieved embeddable URL.');
                return preview.getUrl;
            } else {
                System.debug('Error getting preview URL. Status: ' + res.getStatusCode() + ' Body: ' + res.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('Exception in getEmbeddablePreviewUrl: ' + e.getMessage());
            return null;
        }
    }

    // ============== HELPER METHODS ============== //

    // Helper method to get the user-specific items endpoint from a Custom Label
    private static String getDriveItemsEndpoint() {
        return String.format(DRIVE_ITEMS_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID });
    }
    
    // Helper method to get the user-specific root endpoint from a Custom Label
    private static String getDriveRootEndpoint() {
        return String.format(DRIVE_ROOT_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID });
    }
    
    /**
     * Make HTTP request to Cloud Storage API
     */
    private static HttpResponse makeHttpRequest(String method, String endpoint, String body) {
        System.debug('endpoint ' + endpoint);
        System.debug('body ' + body);
        System.debug('method ' + method);

        HttpRequest request = new HttpRequest();
        request.setEndpoint(NAMED_CREDENTIAL + endpoint);
        request.setMethod(method);
        request.setTimeout(TIMEOUT_MS);

        if (String.isNotBlank(body)) {
            request.setBody(body);
            request.setHeader('Content-Type', 'application/json');
        }

        Http http = new Http();
        return http.send(request);
    }

    /**
     * Build endpoint URL for listing files
     */
    private static String buildListFilesEndpoint(String folderPath, Integer pageSize, String nextToken) {
        System.debug('folderpath ' + folderPath);
        String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath + ':/children';

        List<String> params = new List<String>();
        // Params for pagination and optimization can be added here if needed
        // e.g., params.add('$top=' + pageSize);
        
        // if (!params.isEmpty()) {
        //     endpoint += '?' + String.join(params, '&');
        // }

        return endpoint;
    }

    /**
     * Ensure folder exists, create if necessary
     */
    private static Boolean ensureFolderExists(String folderPath) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                return true;  // Folder exists
            } else if (response.getStatusCode() == 404) {
                // Folder doesn't exist, try to create it
                return createFolder(folderPath);
            }

            return false;
        } catch (Exception e) {
            System.debug('CloudStorageService.ensureFolderExists error: ' + e.getMessage());
            return false;
        }
    }

    /**
    * Get the ID of a folder from its path
    */
    public static String getFolderIdByPath(String folderPath) {
        try {
            // Construct the endpoint to get item metadata by path
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath;

            // Make the GET request
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            // If the folder is found, parse the response to get its ID
            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return (String) responseData.get('id');
            } else {
                System.debug('Failed to get folder by path: ' + response.getStatus() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('Error in getFolderIdByPath: ' + e.getMessage());
            return null;
        }
    }

    /**
    * Moves a file from its current path under '/salesforce' to a parallel path under '/achieved'.
    * The destination path is derived dynamically from the file's current location.
    */
    public static Boolean moveFileToArchivedFolder(String itemId) {
        try {
            // 1. Get the current folder path of the file.
            String currentFolderPath = getItemPath(itemId);
            if (String.isBlank(currentFolderPath)) {
                System.debug('Could not determine the current path for item: ' + itemId);
                return false;
            }

            // 2. Validate the path and construct the target archive path.
            if (!currentFolderPath.toLowerCase().startsWith('/salesforce')) {
                System.debug('Item is not in a /salesforce directory. Archiving logic skipped. Path: ' + currentFolderPath);
                return false;
            }
            
            // Construct the archive path (handles any capitalization of /salesforce).
            String targetFolderPath = '/Archive' + currentFolderPath.substring('/salesforce'.length());

            // 3. Ensure the target folder structure exists, creating it if necessary.
            if (!ensureFolderExists(targetFolderPath)) {
                System.debug('Failed to create or access the archive folder path: ' + targetFolderPath);
                return false;
            }

            // 4. Get the ID of the final destination folder.
            String destinationFolderId = getFolderIdByPath(targetFolderPath);
            if (String.isBlank(destinationFolderId)) {
                System.debug('Could not retrieve the ID for the destination folder: ' + targetFolderPath);
                return false;
            }

            // 5. Resolve a conflict-safe name by checking destination children.
            String desiredName = getItemName(itemId);
            if (String.isBlank(desiredName)) {
                System.debug('Could not resolve item name for item: ' + itemId);
                return false;
            }
            Set<String> existingNamesLower = getChildNamesLowerByFolderId(destinationFolderId);
            String availableName = getAvailableFileName(desiredName, existingNamesLower);

            // 6. Move the file to the destination folder with a unique name.
            return moveFile(itemId, destinationFolderId, availableName);

        } catch (Exception e) {
            System.debug('CloudStorageService.moveFileToArchivedFolder error: ' + e.getMessage());
            return false;
        }
    }


    // Backward-compatible move (kept for other callers); preserves original name and may fail on conflict.
    public static Boolean moveFile(String itemId, String destinationFolderId) {
        return moveFile(itemId, destinationFolderId, null);
    }

    // Move and explicitly set a (possibly adjusted) name to avoid conflicts.
    public static Boolean moveFile(String itemId, String destinationFolderId, String newName) {
        try {
            // Ensure the destination folder exists
            if (!ensureFolderExistsById(destinationFolderId)) {
                System.debug('Destination folder with ID ' + destinationFolderId + ' not found.');
                return false;
            }

            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;

            // The body of the request needs to specify the new parent folder and optionally new name
            Map<String, Object> requestBody = new Map<String, Object>{
                'parentReference' => new Map<String, Object>{
                    'id' => destinationFolderId
                }
            };
            if (String.isNotBlank(newName)) {
                requestBody.put('name', newName);
            }

            // Make the PATCH request to move the item
            HttpResponse response = makeHttpRequest('PATCH', endpoint, JSON.serialize(requestBody));

            // A 200 OK response indicates the move was successful
            if (response.getStatusCode() == 200) {
                System.debug('File moved successfully to folder: ' + destinationFolderId + (String.isNotBlank(newName) ? ' with name: ' + newName : ''));
                return true;
            } else {
                System.debug('Failed to move file: ' + response.getStatus() + ' - ' + response.getBody());
                return false;
            }
        } catch (Exception e) {
            System.debug('CloudStorageService.moveFile(newName) error: ' + e.getMessage());
            return false;
        }
    }

    /**
    * Helper method to ensure a folder exists by its ID.
    */
    private static Boolean ensureFolderExistsById(String folderId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + folderId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);
            return response.getStatusCode() == 200;
        } catch (Exception e) {
            System.debug('Error checking folder existence by ID: ' + e.getMessage());
            return false;
        }
    }

    /**
    * Gets the relative path of an item's parent folder (e.g., /salesforce/Account/xyz).
    */
    private static String getItemPath(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                if (responseData.containsKey('parentReference')) {
                    Map<String, Object> parentRef = (Map<String, Object>) responseData.get('parentReference');
                    String fullPath = (String) parentRef.get('path'); // e.g., /drive/root:/salesforce/Account/xyz

                    // Remove the /drive/root: prefix to get the relative path
                    if (String.isNotBlank(fullPath) && fullPath.contains(':')) {
                        return fullPath.substring(fullPath.indexOf(':') + 1);
                    }
                }
            }
            System.debug('Failed to get path for item: ' + itemId + ' Status: ' + response.getStatusCode() + ' Body: ' + response.getBody());
            return null;
        } catch (Exception e) {
            System.debug('Error in getItemPath: ' + e.getMessage());
            return null;
        }
    }

    /**
    * Gets the item's current name by itemId.
    */
    @TestVisible
    private static String getItemName(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);
            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return (String) responseData.get('name');
            }
            System.debug('Failed to get name for item: ' + itemId + ' Status: ' + response.getStatusCode() + ' Body: ' + response.getBody());
            return null;
        } catch (Exception e) {
            System.debug('Error in getItemName: ' + e.getMessage());
            return null;
        }
    }

    /**
    * Lists child item names (lowercased) for a folder by its ID.
    */
    private static Set<String> getChildNamesLowerByFolderId(String folderId) {
        Set<String> names = new Set<String>();
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + folderId + '/children';
            HttpResponse response = makeHttpRequest('GET', endpoint, null);
            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                if (responseData != null && responseData.containsKey('value')) {
                    List<Object> items = (List<Object>) responseData.get('value');
                    for (Object o : items) {
                        Map<String, Object> itm = (Map<String, Object>) o;
                        String nm = (String) itm.get('name');
                        if (!String.isBlank(nm)) {
                            names.add(nm.toLowerCase());
                        }
                    }
                }
            } else {
                System.debug('Failed to list children for folderId: ' + folderId + ' Status: ' + response.getStatusCode() + ' Body: ' + response.getBody());
            }
        } catch (Exception e) {
            System.debug('Error in getChildNamesLowerByFolderId: ' + e.getMessage());
        }
        return names;
    }

    /**
    * Computes a unique available file name by appending " (n)" before the extension when needed.
    */
    private static String getAvailableFileName(String desiredName, Set<String> existingLower) {
        if (String.isBlank(desiredName)) return desiredName;
        if (existingLower == null) existingLower = new Set<String>();

        String lower = desiredName.toLowerCase();
        if (!existingLower.contains(lower)) return desiredName;

        Integer dotIdx = desiredName.lastIndexOf('.');
        String base = dotIdx > 0 ? desiredName.substring(0, dotIdx) : desiredName;
        String ext = dotIdx > 0 ? desiredName.substring(dotIdx) : '';

        for (Integer i = 1; i <= 1000; i++) {
            String candidate = base + ' (' + i + ')' + ext;
            if (!existingLower.contains(candidate.toLowerCase())) {
                return candidate;
            }
        }
        // Fallback if many conflicts
        return base + ' ' + String.valueOf(Datetime.now().getTime()) + ext;
    }

    public static Boolean unarchiveFile(String itemId) {
        try {
            // 1. Get the current path of the file (e.g., /Archive/Work_Engagement/...)
            String currentFolderPath = getItemPath(itemId);
            if (String.isBlank(currentFolderPath)) {
                System.debug('Could not determine the current path for item to unarchive: ' + itemId);
                return null;
            }

            // 2. Validate that the file is actually in the Archive folder.
            if (!currentFolderPath.toLowerCase().startsWith('/archive')) {
                System.debug('Item is not in an /Archive directory. Unarchiving logic skipped. Path: ' + currentFolderPath);
                return null;
            }
            
            // 3. Construct the target path using lowercase 'salesforce'.
            String targetFolderPath = '/salesforce' + currentFolderPath.substring('/archive'.length());

            // 4. Ensure the target folder exists.
            if (!ensureFolderExists(targetFolderPath)) {
                System.debug('Failed to create or access the unarchive destination path: ' + targetFolderPath);
                return null;
            }

            // 5. Get the ID of the target folder.
            String destinationFolderId = getFolderIdByPath(targetFolderPath);
            if (String.isBlank(destinationFolderId)) {
                System.debug('Could not get ID for the destination folder: ' + targetFolderPath);
                return null;
            }

            // 6. Move the file and return its new metadata.
            return moveFile(itemId, destinationFolderId);

        } catch (Exception e) {
            System.debug('CloudStorageService.unarchiveFile error: ' + e.getMessage());
            return null;
        }
    }
    
}