/**
 * Data Transfer Object for Cloud Storage file information
 * Used to transfer file data between Apex and LWC components
 */
public class ISOC_CECloudStorageFileDTO {
    @AuraEnabled
    public String id { get; set; }
    
    @AuraEnabled
    public String name { get; set; }
    
    @AuraEnabled
    public String webUrl { get; set; }
    
    @AuraEnabled
    public String downloadUrl { get; set; }
    
    @AuraEnabled
    public String thumbnailUrl { get; set; }
    
    @AuraEnabled
    public Long size { get; set; }
    
    @AuraEnabled
    public String sizeDisplay { get; set; }
    
    @AuraEnabled
    public String mimeType { get; set; }
    
    @AuraEnabled
    public String fileExtension { get; set; }
    
    @AuraEnabled
    public DateTime modifiedDate { get; set; }
    
    @AuraEnabled
    public String modifiedBy { get; set; }
    
    @AuraEnabled
    public DateTime createdDate { get; set; }
    
    @AuraEnabled
    public String createdBy { get; set; }
    
    @AuraEnabled
    public Boolean isFolder { get; set; }
    
    @AuraEnabled
    public String parentPath { get; set; }
    
    public ISOC_CECloudStorageFileDTO() {
        this.isFolder = false;
    }
    
    /**
     * Create DTO from Cloud Storage API JSON response
     */
    public static ISOC_CECloudStorageFileDTO fromJson(Map<String, Object> jsonData) {
        ISOC_CECloudStorageFileDTO file = new ISOC_CECloudStorageFileDTO();
        
        file.id = (String) jsonData.get('id');
        file.name = (String) jsonData.get('name');
        file.webUrl = (String) jsonData.get('webUrl');
        
        // Handle size
        Object sizeObj = jsonData.get('size');
        if (sizeObj != null) {
            if (sizeObj instanceof Integer) {
                file.size = (Long)((Integer)sizeObj);
            } else if (sizeObj instanceof Long) {
                file.size = (Long)sizeObj;
            } else {
                file.size = Long.valueOf(String.valueOf(sizeObj));
            }
            file.sizeDisplay = formatFileSize(file.size);
        }
        
        // Handle file system info
        Map<String, Object> fileSystemInfo = (Map<String, Object>) jsonData.get('fileSystemInfo');
        if (fileSystemInfo != null) {
            String modifiedDateTime = (String) fileSystemInfo.get('lastModifiedDateTime');
            if (modifiedDateTime != null) {
                file.modifiedDate = DateTime.valueOf(modifiedDateTime.replace('T', ' ').replace('Z', ''));
            }
            
            String createdDateTime = (String) fileSystemInfo.get('createdDateTime');
            if (createdDateTime != null) {
                file.createdDate = DateTime.valueOf(createdDateTime.replace('T', ' ').replace('Z', ''));
            }
        }
        
        // Handle last modified by
        Map<String, Object> lastModifiedBy = (Map<String, Object>) jsonData.get('lastModifiedBy');
        if (lastModifiedBy != null) {
            Map<String, Object> user = (Map<String, Object>) lastModifiedBy.get('user');
            if (user != null) {
                file.modifiedBy = (String) user.get('displayName');
            }
        }
        
        // Handle created by
        Map<String, Object> createdBy = (Map<String, Object>) jsonData.get('createdBy');
        if (createdBy != null) {
            Map<String, Object> user = (Map<String, Object>) createdBy.get('user');
            if (user != null) {
                file.createdBy = (String) user.get('displayName');
            }
        }
        
        // Check if it's a folder
        file.isFolder = jsonData.containsKey('folder');
        
        // Handle file-specific properties
        if (!file.isFolder) {
            Map<String, Object> fileObj = (Map<String, Object>) jsonData.get('file');
            if (fileObj != null) {
                file.mimeType = (String) fileObj.get('mimeType');
            }
            
            // Extract file extension from name
            if (file.name != null && file.name.contains('.')) {
                file.fileExtension = file.name.substring(file.name.lastIndexOf('.') + 1).toLowerCase();
            }
        }
        
        // Handle download URL
        file.downloadUrl = (String) jsonData.get('@microsoft.graph.downloadUrl');
        
        return file;
    }
    
    /**
     * Format file size for display
     */
    public static String formatFileSize(Long bytes) {
        if (bytes == null || bytes == 0) {
            return '0 B';
        }
        
        String[] units = new String[]{'B', 'KB', 'MB', 'GB', 'TB'};
        Integer unitIndex = 0;
        Double size = Double.valueOf(bytes);
        
        while (size >= 1024 && unitIndex < units.size() - 1) {
            size /= 1024;
            unitIndex++;
        }
        
        return String.format('{0} {1}', new Object[]{
            size < 10 ? String.valueOf(Math.round(size * 10) / 10.0) : String.valueOf(Math.round(size)),
            units[unitIndex]
        });
    }
}