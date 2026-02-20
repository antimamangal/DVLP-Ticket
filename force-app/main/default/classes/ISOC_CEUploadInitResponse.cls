/**
 * Response DTO for Cloud Storage upload initialization
 * Contains upload session information for chunked uploads
 */
public class ISOC_CEUploadInitResponse {
    @AuraEnabled
    public String uploadUrl { get; set; }
    
    @AuraEnabled
    public String sessionId { get; set; }
    
    @AuraEnabled
    public DateTime expirationDateTime { get; set; }
    
    @AuraEnabled
    public Long fileSize { get; set; }
    
    @AuraEnabled
    public String fileName { get; set; }
    
    @AuraEnabled
    public Integer chunkSize { get; set; }
    
    @AuraEnabled
    public Boolean useChunkedUpload { get; set; }
    
    @AuraEnabled
    public Boolean success { get; set; }
    
    @AuraEnabled
    public String errorMessage { get; set; }
    
    // Default chunk size for large file uploads (4MB)
    public static final Integer DEFAULT_CHUNK_SIZE = 320 * 1024 * 10;
    
    // Threshold for using chunked upload (4MB)
    public static final Long CHUNKED_UPLOAD_THRESHOLD = 320 * 1024 * 10;
    
    public ISOC_CEUploadInitResponse() {
        this.success = true;
        this.chunkSize = DEFAULT_CHUNK_SIZE;
    }
    
    /**
     * Create response from Cloud Storage createUploadSession API response
     */
    public static ISOC_CEUploadInitResponse fromJson(Map<String, Object> jsonData, String fileName, Long fileSize) {
        ISOC_CEUploadInitResponse response = new ISOC_CEUploadInitResponse();
        response.fileName = fileName;
        response.fileSize = fileSize;
        response.useChunkedUpload = fileSize > CHUNKED_UPLOAD_THRESHOLD;
        
        try {
            response.uploadUrl = (String) jsonData.get('uploadUrl');
            
            String expirationStr = (String) jsonData.get('expirationDateTime');
            if (String.isNotBlank(expirationStr)) {
                // Parse ISO 8601 datetime format
                response.expirationDateTime = DateTime.valueOf(
                    expirationStr.replace('T', ' ').replace('Z', '')
                );
            }
            
            // Extract session ID from upload URL if available
            if (String.isNotBlank(response.uploadUrl)) {
                response.sessionId = extractSessionIdFromUrl(response.uploadUrl);
            }
            
            response.success = true;
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Error parsing upload session response: ' + e.getMessage();
            System.debug('ISOC_CEUploadInitResponse.fromJson error: ' + e.getMessage());
        }
        
        return response;
    }
    
    /**
     * Create response for simple upload (small files)
     */
    public static ISOC_CEUploadInitResponse createSimpleUpload(String fileName, Long fileSize) {
        ISOC_CEUploadInitResponse response = new ISOC_CEUploadInitResponse();
        response.fileName = fileName;
        response.fileSize = fileSize;
        response.useChunkedUpload = false;
        response.success = true;
        return response;
    }
    
    /**
     * Create error response
     */
    public static ISOC_CEUploadInitResponse createError(String errorMessage, String fileName, Long fileSize) {
        ISOC_CEUploadInitResponse response = new ISOC_CEUploadInitResponse();
        response.success = false;
        response.errorMessage = errorMessage;
        response.fileName = fileName;
        response.fileSize = fileSize;
        return response;
    }
    
    /**
     * Calculate number of chunks needed for upload
     */
    @AuraEnabled
    public Integer getChunkCount() {
        // If the upload failed to initialize, or if file/chunk sizes are invalid, return 0.
        // This prevents NullPointerExceptions during JSON serialization of an error response.
        if (this.success == false || this.fileSize == null || this.chunkSize == null || this.chunkSize == 0) {
            return 0;
        }
        
        // Perform the calculation only when it's safe to do so.
        Decimal totalSize = this.fileSize;
        Decimal singleChunkSize = this.chunkSize;
        return (Integer) (totalSize.divide(singleChunkSize, 0, RoundingMode.CEILING));
    }
    
    /**
     * Get chunk size for specific chunk number
     */
    public Integer getChunkSizeForChunk(Integer chunkNumber) {
        if (!useChunkedUpload || chunkNumber < 0) {
            return Integer.valueOf(fileSize);
        }
        
        Long remainingBytes = fileSize - (chunkNumber * chunkSize);
        return Integer.valueOf(Math.min(remainingBytes, chunkSize));
    }
    
    /**
     * Extract session ID from Cloud Storage upload URL
     */
    private static String extractSessionIdFromUrl(String uploadUrl) {
        if (String.isBlank(uploadUrl)) {
            return null;
        }
        
        try {
            // Cloud Storage upload URLs typically contain the session ID
            // Format: https://graph.microsoft.com/v1.0/me/drive/items/{itemId}/createUploadSession
            Integer lastSlashIndex = uploadUrl.lastIndexOf('/');
            if (lastSlashIndex != -1 && lastSlashIndex < uploadUrl.length() - 1) {
                return uploadUrl.substring(lastSlashIndex + 1);
            }
        } catch (Exception e) {
            System.debug('Error extracting session ID: ' + e.getMessage());
        }
        
        return null;
    }
}