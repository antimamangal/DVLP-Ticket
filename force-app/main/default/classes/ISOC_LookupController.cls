// ISOC_LookupController.cls
public with sharing class ISOC_LookupController {

    @AuraEnabled(cacheable=true)
public static List<sObject> searchRecords(String objectApiName, String searchTerm, String filterClause) {
    if (String.isBlank(objectApiName)) {
        return new List<sObject>();
    }

    String searchKeyword = '%' + searchTerm + '%';

    String baseQuery;
    if (objectApiName == 'Task' || objectApiName == 'Event') {
        // Task and Event don't have Name field, use Subject for lookup and search
        baseQuery = 'SELECT Id, Subject FROM ' + String.escapeSingleQuotes(objectApiName) +
                    ' WHERE Subject LIKE :searchKeyword';

        if (String.isNotBlank(filterClause)) {
            baseQuery += ' AND (' + filterClause + ')';
        }

        baseQuery += ' ORDER BY Subject ASC LIMIT 10';
    } else {
        // For other objects, search by Name field
        baseQuery = 'SELECT Id, Name FROM ' + String.escapeSingleQuotes(objectApiName) +
                    ' WHERE Name LIKE :searchKeyword';

        if (String.isNotBlank(filterClause)) {
            baseQuery += ' AND (' + filterClause + ')';
        }
        
        baseQuery += ' ORDER BY Name ASC LIMIT 10';
    }

    try {
        return Database.query(baseQuery);
    } catch (Exception e) {
        throw new AuraHandledException(e.getMessage());
    }
}


    @AuraEnabled(cacheable=true)
    public static String getRecordName(Id recordId) {
        if (recordId == null) {
            return '';
        }
        String sObjName = recordId.getSObjectType().getDescribe().getName();
        String fieldName = (sObjName == 'Task' || sObjName == 'Event') ? 'Subject' : 'Name';
        String query = 'SELECT ' + fieldName + ' FROM ' + String.escapeSingleQuotes(sObjName) + ' WHERE Id = :recordId LIMIT 1';
        
        // Use with sharing to enforce user permissions
        sObject result = Database.query(query);
        return (String)result.get(fieldName);
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> searchTaskEvents(String searchTerm) {
        String likeClause = '%' + searchTerm + '%';
        List<Map<String, String>> results = new List<Map<String, String>>();

        // Task Query — only show Tasks not yet linked to any record
        for(Task t : [SELECT Id, Subject FROM Task WHERE Subject LIKE :likeClause AND TaskSubtype = 'Call' AND WhatId = NULL ORDER BY Subject LIMIT 10]) {
            results.add(new Map<String, String>{
                'Id' => t.Id,
                'Name' => t.Subject,
                'Type' => 'Task'
            });
        }
        // Event Query — only show Events not yet linked to any record
        for(Event e : [SELECT Id, Subject FROM Event WHERE Subject LIKE :likeClause AND WhatId = NULL ORDER BY Subject LIMIT 10]) {
            results.add(new Map<String, String>{
                'Id' => e.Id,
                'Name' => e.Subject,
                'Type' => 'Event'
            });
        }
        return results;
    }
}