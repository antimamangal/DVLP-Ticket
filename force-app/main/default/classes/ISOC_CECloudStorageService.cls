/**
 * Service class for Cloud Storage API integration
 * Handles all Cloud Storage REST API calls using Named Credentials
 */
public with sharing class ISOC_CECloudStorageService {

    private static final String NAMED_CREDENTIAL = 'callout:ISOC_CECloudStorage_NC';
    private static final String GRAPH_API_BASE = '/v1.0';

    private static final String DRIVE_ROOT_TEMPLATE = '/users/{0}/drive/root:';
    private static final String DRIVE_ITEMS_TEMPLATE = '/users/{0}/drive/items';
    private static final Integer TIMEOUT_MS = 120000;  // 2 minutes

    /**
     * List files in a Cloud Storage folder
     */
    public static ISOC_CECloudStorageFolderResponse listFiles(String folderPath, Integer pageSize, String nextToken) {
        try {
            String endpoint = buildListFilesEndpoint(folderPath, pageSize, nextToken);
            System.debug(' request endpoint -> ' + endpoint);
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return ISOC_CECloudStorageFolderResponse.fromJson(responseData, folderPath);
            } else if (response.getStatusCode() == 404) {
                ISOC_CECloudStorageFolderResponse emptyResponse = new ISOC_CECloudStorageFolderResponse();
                emptyResponse.folderPath = folderPath;
                emptyResponse.success = true;
                return emptyResponse;
            } else {
                return ISOC_CECloudStorageFolderResponse.createError(
                    'Failed to list files: ' + response.getStatus() + ' - ' + response.getBody(),
                    folderPath
                );
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.listFiles error: ' + e.getMessage());
            return ISOC_CECloudStorageFolderResponse.createError(
                'Error listing files: ' + e.getMessage(),
                folderPath
            );
        }
    }

    /**
     * Get metadata for a specific file
     */
    public static ISOC_CECloudStorageFileDTO getFile(String itemId) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;
            HttpResponse response = makeHttpRequest('GET', endpoint, null);

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return ISOC_CECloudStorageFileDTO.fromJson(responseData);
            } else {
                System.debug('Failed to get file: ' + response.getStatus() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.getFile error: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Create upload session for large files
     */
    public static ISOC_CEUploadInitResponse createUploadSession(String folderPath, String fileName, Long fileSize) {
        try {
            if (!ensureFolderExists(folderPath)) {
                return ISOC_CEUploadInitResponse.createError(
                    'Failed to create or access folder: ' + folderPath,
                    fileName,
                    fileSize
                );
            }

            // Removed manual duplicate check logic to use server-side renaming
            String encodedFileName = EncodingUtil.urlEncode(fileName, 'UTF-8');
            String filePath = folderPath.endsWith('/') ? folderPath + encodedFileName : folderPath + '/' + encodedFileName;
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + filePath + ':/createUploadSession';


            Map<String, Object> requestBody = new Map<String, Object>{
                'item' => new Map<String, Object>{
                    '@microsoft.graph.conflictBehavior' => 'rename'
                }
            };

            HttpResponse response = makeHttpRequest('POST', endpoint, JSON.serialize(requestBody));

            if (response.getStatusCode() == 200) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                System.debug('resopnse'+responseData);
                 // Using fileName as the expected name, though server might rename on commit
                return ISOC_CEUploadInitResponse.fromJson(responseData, fileName, fileSize);
            } else {
                System.debug('Failed to create upload session: ' + response.getStatus() + ' - ' + response.getBody());
                return ISOC_CEUploadInitResponse.createError(
                    'Failed to create upload session: ' + response.getStatus() + ' - ' + response.getBody(),
                    fileName,
                    fileSize
                );
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.createUploadSession error: ' + e.getMessage());
            return ISOC_CEUploadInitResponse.createError(
                'Error creating upload session: ' + e.getMessage(),
                fileName,
                fileSize
            );
        }
    }

    /**
     * Upload a chunk of data to Cloud Storage
     */
    public static ISOC_CEUploadChunkResponse uploadChunk(String uploadUrl, Blob chunk, Integer startByte, Integer endByte, Long totalSize) {
        try {
            HttpRequest request = new HttpRequest();
            request.setEndpoint(uploadUrl);
            request.setMethod('PUT');
            request.setBodyAsBlob(chunk);
            request.setTimeout(TIMEOUT_MS);

            String contentRange = 'bytes ' + startByte + '-' + endByte + '/' + totalSize;
            request.setHeader('Content-Range', contentRange);
            request.setHeader('Content-Length', String.valueOf(chunk.size()));

            Http http = new Http();
            HttpResponse response = http.send(request);

            Integer chunkNumber = (startByte / (endByte - startByte + 1)) + 1;
            Long bytesUploaded = endByte + 1;

            if (response.getStatusCode() == 202) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return ISOC_CEUploadChunkResponse.fromJson(responseData, chunkNumber, bytesUploaded, totalSize);
            } else if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
                Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
                return ISOC_CEUploadChunkResponse.fromJson(responseData, chunkNumber, bytesUploaded, totalSize);
            } else {
                return ISOC_CEUploadChunkResponse.createError(
                    'Chunk upload failed: ' + response.getStatus() + ' - ' + response.getBody(),
                    chunkNumber,
                    bytesUploaded,
                    totalSize
                );
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.uploadChunk error: ' + e.getMessage());
            return ISOC_CEUploadChunkResponse.createError(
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
    public static ISOC_CECloudStorageFileDTO simpleUpload(String folderPath, String fileName, Blob fileBody) {
        try {
            if (!ensureFolderExists(folderPath)) {
                System.debug('Failed to create or access folder: ' + folderPath);
                return null;
            }

            // Removed manual duplicate check logic
            String encodedFileName = EncodingUtil.urlEncode(fileName, 'UTF-8');
            String filePath = folderPath.endsWith('/') ? folderPath + encodedFileName : folderPath + '/' + encodedFileName;
            // Added conflict behavior to URL
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + filePath + ':/content?@microsoft.graph.conflictBehavior=rename';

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
                return ISOC_CECloudStorageFileDTO.fromJson(responseData);
            } else {
                System.debug('Simple upload failed: ' + response.getStatus() + ' - ' + response.getBody());
                return null;
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.simpleUpload error: ' + e.getMessage());
            return null;
        }
    }

    /**
    * Create a folder in Cloud Storage.
    * This version corrects the endpoint for creating folders in the root.
    */
    public static Boolean createFolder(String folderPath) {
        try {
            String checkEndpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath;
            HttpResponse checkResponse = makeHttpRequest('GET', checkEndpoint, null);

            if (checkResponse.getStatusCode() == 200) {
                return true;
            }

            List<String> pathParts = folderPath.split('/');
            String currentPath = '';

            for (String part : pathParts) {
                if (String.isBlank(part)) continue;

                String parentPath = currentPath;
                currentPath = currentPath + '/' + part;

                String levelCheckEndpoint = GRAPH_API_BASE + getDriveRootEndpoint() + currentPath;
                HttpResponse levelResponse = makeHttpRequest('GET', levelCheckEndpoint, null);

                if (levelResponse.getStatusCode() != 200) {

                    String createEndpoint;
                    if (String.isBlank(parentPath)) {
                        createEndpoint = GRAPH_API_BASE + String.format(DRIVE_ROOT_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID }).replace(':', '') + '/children';
                    } else {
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
            System.debug('ISOC_CECloudStorageService.createFolder error: ' + e.getMessage());
            return false;
        }
    }

    public static Boolean copyFile(String itemId, String destinationFolderId, String newName) {
        try {
            if (!ensureFolderExistsById(destinationFolderId)) {
                System.debug('Destination folder with ID ' + destinationFolderId + ' not found.');
                return false;
            }

            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId + '/copy';

            Map<String, Object> requestBody = new Map<String, Object>{
                'parentReference' => new Map<String, Object>{
                    'id' => destinationFolderId
                }
            };
            if (String.isNotBlank(newName)) {
                requestBody.put('name', newName);
            }

            HttpResponse response = makeHttpRequest('POST', endpoint, JSON.serialize(requestBody));

            if (response.getStatusCode() == 202) {
                // 202 Accepted indicates the copy operation has started
                System.debug('File copy initiated successfully to folder: ' + destinationFolderId);
                return true;
            } else {
                System.debug('Failed to copy file: ' + response.getStatus() + ' - ' + response.getBody());
                return false;
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.copyFile error: ' + e.getMessage());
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
            System.debug('ISOC_CECloudStorageService.deleteFile error: ' + e.getMessage());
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
            System.debug('ISOC_CECloudStorageService.getDownloadUrl error: ' + e.getMessage());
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

    private static String getDriveItemsEndpoint() {
        return String.format(DRIVE_ITEMS_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID });
    }
    
    private static String getDriveRootEndpoint() {
        return String.format(DRIVE_ROOT_TEMPLATE, new List<String>{ Label.ISOC_CECloud_Storage_User_ID });
    }
    
    /**
     * Make HTTP request to Cloud Storage API
     */
    private static HttpResponse makeHttpRequest(String method, String endpoint, String body) {
        HttpRequest request = new HttpRequest();
        System.debug('in makeHttpRequest');
        System.debug('endpoint -> ' + endpoint);
        System.debug('body -> ' + body);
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
                return true;  
            } else if (response.getStatusCode() == 404) {
                return createFolder(folderPath);
            }

            return false;
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.ensureFolderExists error: ' + e.getMessage());
            return false;
        }
    }

    /**
    * Get the ID of a folder from its path
    */
    public static String getFolderIdByPath(String folderPath) {
        try {
            String endpoint = GRAPH_API_BASE + getDriveRootEndpoint() + folderPath;

            HttpResponse response = makeHttpRequest('GET', endpoint, null);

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
            String currentFolderPath = getItemPath(itemId);
            if (String.isBlank(currentFolderPath)) {
                System.debug('Could not determine the current path for item: ' + itemId);
                return false;
            }

            if (!currentFolderPath.toLowerCase().startsWith('/salesforce')) {
                System.debug('Item is not in a /salesforce directory. Archiving logic skipped. Path: ' + currentFolderPath);
                return false;
            }
            
            String targetFolderPath = '/Archive' + currentFolderPath.substring('/salesforce'.length());

            if (!ensureFolderExists(targetFolderPath)) {
                System.debug('Failed to create or access the archive folder path: ' + targetFolderPath);
                return false;
            }

            String destinationFolderId = getFolderIdByPath(targetFolderPath);
            if (String.isBlank(destinationFolderId)) {
                System.debug('Could not retrieve the ID for the destination folder: ' + targetFolderPath);
                return false;
            }

            String desiredName = getItemName(itemId);
            if (String.isBlank(desiredName)) {
                System.debug('Could not resolve item name for item: ' + itemId);
                return false;
            }
            Set<String> existingNamesLower = getChildNamesLowerByFolderId(destinationFolderId);
            String availableName = getAvailableFileName(desiredName, existingNamesLower);

            return moveFile(itemId, destinationFolderId, availableName);

        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.moveFileToArchivedFolder error: ' + e.getMessage());
            return false;
        }
    }


    public static Boolean moveFile(String itemId, String destinationFolderId) {
        return moveFile(itemId, destinationFolderId, null);
    }

    public static Boolean moveFile(String itemId, String destinationFolderId, String newName) {
        try {
            if (!ensureFolderExistsById(destinationFolderId)) {
                System.debug('Destination folder with ID ' + destinationFolderId + ' not found.');
                return false;
            }

            String endpoint = GRAPH_API_BASE + getDriveItemsEndpoint() + '/' + itemId;

            Map<String, Object> requestBody = new Map<String, Object>{
                'parentReference' => new Map<String, Object>{
                    'id' => destinationFolderId
                }
            };
            if (String.isNotBlank(newName)) {
                requestBody.put('name', newName);
            }

            HttpResponse response = makeHttpRequest('PATCH', endpoint, JSON.serialize(requestBody));

            if (response.getStatusCode() == 200) {
                System.debug('File moved successfully to folder: ' + destinationFolderId + (String.isNotBlank(newName) ? ' with name: ' + newName : ''));
                return true;
            } else {
                System.debug('Failed to move file: ' + response.getStatus() + ' - ' + response.getBody());
                return false;
            }
        } catch (Exception e) {
            System.debug('ISOC_CECloudStorageService.moveFile(newName) error: ' + e.getMessage());
            return false;
        }
    }

    /**
    * Helper method to ensure a folder exists by its ID.
    */
    @TestVisible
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
        return base + ' ' + String.valueOf(Datetime.now().getTime()) + ext;
    }
    
}