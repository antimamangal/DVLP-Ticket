/**
 * Response DTO for Cloud Storage folder listing operations
 * Contains list of files and pagination information
 */
public class ISOC_CECloudStorageFolderResponse {
    @AuraEnabled
    public List<ISOC_CECloudStorageFileDTO> files { get; set; }
    
    @AuraEnabled
    public Integer totalCount { get; set; }
    
    @AuraEnabled
    public String nextToken { get; set; }
    
    @AuraEnabled
    public Boolean hasMore { get; set; }
    
    @AuraEnabled
    public String folderPath { get; set; }
    
    @AuraEnabled
    public Boolean success { get; set; }
    
    @AuraEnabled
    public String errorMessage { get; set; }
    
    public ISOC_CECloudStorageFolderResponse() {
        this.files = new List<ISOC_CECloudStorageFileDTO>();
        this.totalCount = 0;
        this.hasMore = false;
        this.success = true;
    }
    
    /**
     * Create response from Cloud Storage API JSON
     */
    public static ISOC_CECloudStorageFolderResponse fromJson(Map<String, Object> jsonData, String folderPath) {
        ISOC_CECloudStorageFolderResponse response = new ISOC_CECloudStorageFolderResponse();
        response.folderPath = folderPath;
        
        try {
            // Parse files from value array
            List<Object> valueList = (List<Object>) jsonData.get('value');
            if (valueList != null) {
                for (Object item : valueList) {
                    Map<String, Object> fileData = (Map<String, Object>) item;
                    ISOC_CECloudStorageFileDTO file = ISOC_CECloudStorageFileDTO.fromJson(fileData);
                    file.parentPath = folderPath;
                    response.files.add(file);
                }
                response.totalCount = response.files.size();
            }
            
            // Handle pagination
            String nextLink = (String) jsonData.get('@odata.nextLink');
            if (String.isNotBlank(nextLink)) {
                response.nextToken = extractSkipTokenFromUrl(nextLink);
                response.hasMore = true;
            }
            
            response.success = true;
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Error parsing Cloud Storage response: ' + e.getMessage();
            System.debug('ISOC_CECloudStorageFolderResponse.fromJson error: ' + e.getMessage());
        }
        
        return response;
    }
    
    /**
     * Create error response
     */
    public static ISOC_CECloudStorageFolderResponse createError(String errorMessage, String folderPath) {
        ISOC_CECloudStorageFolderResponse response = new ISOC_CECloudStorageFolderResponse();
        response.success = false;
        response.errorMessage = errorMessage;
        response.folderPath = folderPath;
        return response;
    }
    
    /**
     * Extract skip token from Cloud Storage nextLink URL
     */
    private static String extractSkipTokenFromUrl(String nextLink) {
        if (String.isBlank(nextLink)) {
            return null;
        }
        
        try {
            // Extract $skiptoken parameter from URL
            Integer skipTokenIndex = nextLink.indexOf('$skiptoken=');
            if (skipTokenIndex != -1) {
                String tokenPart = nextLink.substring(skipTokenIndex + 11); // 11 = length of '$skiptoken='
                Integer ampIndex = tokenPart.indexOf('&');
                if (ampIndex != -1) {
                    return tokenPart.substring(0, ampIndex);
                } else {
                    return tokenPart;
                }
            }
        } catch (Exception e) {
            System.debug('Error extracting skip token: ' + e.getMessage());
        }
        
        return null;
    }
}