/**
 * Response DTO for Cloud Storage file metadata and download operations
 * Contains file information and download URLs
 */
public class FileMetaResponse {
    @AuraEnabled
    public CloudStorageFileDTO file { get; set; }
    
    @AuraEnabled
    public String downloadUrl { get; set; }
    
    @AuraEnabled
    public String previewUrl { get; set; }
    
    @AuraEnabled
    public String thumbnailUrl { get; set; }
    
    @AuraEnabled
    public DateTime urlExpirationDate { get; set; }
    
    @AuraEnabled
    public Boolean canPreview { get; set; }
    
    @AuraEnabled
    public Boolean canDownload { get; set; }
    
    @AuraEnabled
    public Boolean success { get; set; }
    
    @AuraEnabled
    public String errorMessage { get; set; }
    
    // Supported file types for preview
    private static final Set<String> PREVIEWABLE_TYPES = new Set<String>{
        'pdf', 'png', 'jpg', 'jpeg', 'gif', 'bmp', 'svg',
        'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'
    };
    
    public FileMetaResponse() {
        this.success = true;
        this.canPreview = false;
        this.canDownload = true;
    }
    
    /**
     * Create response from Cloud Storage file metadata
     */
    public static FileMetaResponse fromFileDTO(CloudStorageFileDTO file) {
        FileMetaResponse response = new FileMetaResponse();
        response.file = file;
        response.downloadUrl = file.downloadUrl;
        
        // Determine if file can be previewed
        if (file.fileExtension != null) {
            response.canPreview = PREVIEWABLE_TYPES.contains(file.fileExtension.toLowerCase());
        }
        
        response.success = true;
        return response;
    }
    
    /**
     * Create response with download URL from Cloud Storage API
     */
    public static FileMetaResponse fromJson(Map<String, Object> jsonData) {
        FileMetaResponse response = new FileMetaResponse();
        
        try {
            response.file = CloudStorageFileDTO.fromJson(jsonData);
            response.downloadUrl = (String) jsonData.get('@microsoft.graph.downloadUrl');
            
            // Check for preview URL (if available)
            response.previewUrl = (String) jsonData.get('@microsoft.graph.previewUrl');
            
            // Determine preview capability
            if (response.file.fileExtension != null) {
                response.canPreview = PREVIEWABLE_TYPES.contains(response.file.fileExtension.toLowerCase());
            }
            
            response.success = true;
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'Error parsing file metadata: ' + e.getMessage();
            System.debug('FileMetaResponse.fromJson error: ' + e.getMessage());
        }
        
        return response;
    }
    
    /**
     * Create response with thumbnail information
     */
    public static FileMetaResponse withThumbnail(CloudStorageFileDTO file, String thumbnailUrl) {
        FileMetaResponse response = fromFileDTO(file);
        response.thumbnailUrl = thumbnailUrl;
        return response;
    }
    
    /**
     * Create error response
     */
    public static FileMetaResponse createError(String errorMessage) {
        FileMetaResponse response = new FileMetaResponse();
        response.success = false;
        response.errorMessage = errorMessage;
        response.canDownload = false;
        return response;
    }
    
    /**
     * Check if file type supports inline preview
     */
    @AuraEnabled
    public Boolean getSupportsInlinePreview() {
        if (file == null || String.isBlank(file.fileExtension)) {
            return false;
        }
        
        String ext = file.fileExtension.toLowerCase();
        return new Set<String>{'pdf', 'png', 'jpg', 'jpeg', 'gif', 'bmp', 'svg'}.contains(ext);
    }
    
    /**
     * Check if file is an image
     */
    @AuraEnabled
    public Boolean getIsImage() {
        if (file == null || String.isBlank(file.fileExtension)) {
            return false;
        }
        
        String ext = file.fileExtension.toLowerCase();
        return new Set<String>{'png', 'jpg', 'jpeg', 'gif', 'bmp', 'svg'}.contains(ext);
    }
    
    /**
     * Check if file is a PDF
     */
    @AuraEnabled
    public Boolean getIsPdf() {
        if (file == null || String.isBlank(file.fileExtension)) {
            return false;
        }
        
        return 'pdf'.equals(file.fileExtension.toLowerCase());
    }
    
    /**
     * Get appropriate icon name for SLDS
     */
    @AuraEnabled
    public String getIconName() {
        if (file == null || String.isBlank(file.fileExtension)) {
            return 'doctype:unknown';
        }
        
        String ext = file.fileExtension.toLowerCase();
        
        // Map file extensions to SLDS doctype icons
        Map<String, String> iconMap = new Map<String, String>{
            'pdf' => 'doctype:pdf',
            'doc' => 'doctype:word',
            'docx' => 'doctype:word',
            'xls' => 'doctype:excel',
            'xlsx' => 'doctype:excel',
            'ppt' => 'doctype:ppt',
            'pptx' => 'doctype:ppt',
            'txt' => 'doctype:txt',
            'zip' => 'doctype:zip',
            'png' => 'doctype:image',
            'jpg' => 'doctype:image',
            'jpeg' => 'doctype:image',
            'gif' => 'doctype:image',
            'bmp' => 'doctype:image',
            'svg' => 'doctype:image'
        };
        
        return iconMap.containsKey(ext) ? iconMap.get(ext) : 'doctype:unknown';
    }
}