/**
* @File Name : ISOC_CEDynamicDataTableHandler.cls
* @Description :
* @Author :
* @Last Modified By : Tolu McCary
* @Last Modified On : Sept 30, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | February 5, 2025 |   | Initial Version
**/

public class ISOC_CEDynamicDataTableHandler {
    
    @AuraEnabled(cacheable=true)
  public static List<Contact> getOpps( String searchKey, String sortBy,  String sortDirection) {
      
       String query = 'SELECT Id, Name,Email,CreatedDate FROM Contact';
       system.debug('query---'+query);
       if ( searchKey != null && searchKey != '' ) {
           String key = '%' + searchKey + '%';
           query += ' WHERE Name LIKE :key';
       }
       if ( sortBy != null && sortDirection != null ) {
           query += ' ORDER BY ' + sortBy + ' ' + sortDirection;
       }
       query = query + ' LIMIT 2000';
       return Database.query( query );
   }


   @AuraEnabled(cacheable=true)
    public static PaginatedResult getContacts(
        String objectApiName, 
        String searchTerm, 
        Integer pageSize, 
        Integer pageNumber
    ) {
        Integer offset = (pageNumber - 1) * pageSize;
        
        String query = 'SELECT Id, Name, Email, Phone FROM ' + objectApiName;
        String countQuery = 'SELECT COUNT() FROM ' + objectApiName;
        
        if (String.isNotBlank(searchTerm)) {
            String searchClause = '%' + searchTerm + '%';
            query += ' WHERE Name LIKE :searchClause';
            countQuery += ' WHERE Name LIKE :searchClause';
        }
        
        query += ' ORDER BY Name LIMIT :pageSize OFFSET :offset';
        
        return new PaginatedResult(
            Database.query(query),
            Database.countQuery(countQuery)
        );
    }

    public class PaginatedResult {
        @AuraEnabled public List<SObject> records;
        @AuraEnabled public Integer totalRecords;
        
        public PaginatedResult(List<SObject> records, Integer totalRecords) {
            this.records = records;
            this.totalRecords = totalRecords;
        }
    }
}