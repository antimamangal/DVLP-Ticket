/**
 * Response DTO for Cloud Storage chunked upload operations
 * Contains upload progress and completion information
 */
public class ISOC_CEUploadChunkResponse {
    @AuraEnabled
    public Boolean success { get; set; }
    
    @AuraEnabled
    public String errorMessage { get; set; }
    
    @AuraEnabled
    public Integer chunkNumber { get; set; }
    
    @AuraEnabled
    public Long bytesUploaded { get; set; }
    
    @AuraEnabled
    public Long totalBytes { get; set; }
    
    @AuraEnabled
    public Decimal progressPercentage { get; set; }
    
    @AuraEnabled
    public Boolean isComplete { get; set; }
    
    @AuraEnabled
    public ISOC_CECloudStorageFileDTO completedFile { get; set; }
    
    @AuraEnabled
    public String nextExpectedRanges { get; set; }
    
    @AuraEnabled
    public DateTime expirationDateTime { get; set; }
    
    public ISOC_CEUploadChunkResponse() {
        this.success = true;
        this.isComplete = false;
        this.progressPercentage = 0;
    }
    
    /**
     * Create response from Cloud Storage chunk upload API response
     */
    public static ISOC_CEUploadChunkResponse fromJson(Map<String, Object> jsonData, Integer chunkNumber, Long bytesUploaded, Long totalBytes) {
        ISOC_CEUploadChunkResponse response = new ISOC_CEUploadChunkResponse();
        response.chunkNumber = chunkNumber;
        response.bytesUploaded = bytesUploaded;
        response.totalBytes = totalBytes;
        
        try {
            // Calculate progress percentage
            if (totalBytes != null && totalBytes > 0) {
                response.progressPercentage = (Decimal.valueOf(bytesUploaded) / Decimal.valueOf(totalBytes)) * 100;
                response.progressPercentage = response.progressPercentage.setScale(1);
            }
            
            // Check if upload is complete (Cloud Storage returns the file object when complete)
            if (jsonData.containsKey('id')) {
                // Upload is complete - we have the file object
                response.isComplete = true;
                response.completedFile = ISOC_CECloudStorageFileDTO.fromJson(jsonData);
                response.progressPercentage = 100;
            } else {
                // Upload is still in progress
                response.isComplete = false;
                
                // Parse next expected ranges
                List<Object> nextExpectedRangesList = (List<Object>) jsonData.get('nextExpectedRanges');
                if (nextExpectedRangesList != null && !nextExpectedRangesList.isEmpty()) {
                    response.nextExpectedRanges = String.valueOf(nextExpectedRangesList[0]);
                }
                
                // Parse expiration date
                String expirationStr = (String) jsonData.get('expirationDateTime');
                if (String.isNotBlank(expirationStr)) {
                    response.expirationDateTime = DateTime.valueOf(
                        expirationStr.replace('T', ' ').replace('Z', '')
                    );
                }
            }
            
            response.success = true;
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Error parsing chunk upload response: ' + e.getMessage();
            System.debug('ISOC_CEUploadChunkResponse.fromJson error: ' + e.getMessage());
        }
        
        return response;
    }
    
    /**
     * Create response for simple upload completion
     */
    public static ISOC_CEUploadChunkResponse createSimpleUploadComplete(ISOC_CECloudStorageFileDTO file, Long fileSize) {
        ISOC_CEUploadChunkResponse response = new ISOC_CEUploadChunkResponse();
        response.success = true;
        response.isComplete = true;
        response.completedFile = file;
        response.chunkNumber = 1;
        response.bytesUploaded = fileSize;
        response.totalBytes = fileSize;
        response.progressPercentage = 100;
        System.debug('ISOC_CEUploadChunkResponse createSimpleUploadComplete: '+response);
        System.debug('ISOC_CEUploadChunkResponse createSimpleUploadComplete.completedFile: '+response.completedFile);
        return response;
    }
    
    /**
     * Create error response
     */
    public static ISOC_CEUploadChunkResponse createError(String errorMessage, Integer chunkNumber, Long bytesUploaded, Long totalBytes) {
        ISOC_CEUploadChunkResponse response = new ISOC_CEUploadChunkResponse();
        response.success = false;
        response.errorMessage = errorMessage;
        response.chunkNumber = chunkNumber;
        response.bytesUploaded = bytesUploaded;
        response.totalBytes = totalBytes;
        
        if (totalBytes != null && totalBytes > 0 && bytesUploaded != null) {
            response.progressPercentage = (Decimal.valueOf(bytesUploaded) / Decimal.valueOf(totalBytes)) * 100;
            response.progressPercentage = response.progressPercentage.setScale(1);
        }
        
        return response;
    }
    
    /**
     * Create progress response for chunk upload
     */
    public static ISOC_CEUploadChunkResponse createProgress(Integer chunkNumber, Long bytesUploaded, Long totalBytes, String nextExpectedRanges) {
        ISOC_CEUploadChunkResponse response = new ISOC_CEUploadChunkResponse();
        response.success = true;
        response.isComplete = false;
        response.chunkNumber = chunkNumber;
        response.bytesUploaded = bytesUploaded;
        response.totalBytes = totalBytes;
        response.nextExpectedRanges = nextExpectedRanges;
        
        if (totalBytes != null && totalBytes > 0) {
            response.progressPercentage = (Decimal.valueOf(bytesUploaded) / Decimal.valueOf(totalBytes)) * 100;
            response.progressPercentage = response.progressPercentage.setScale(1);
        }
        
        return response;
    }
}