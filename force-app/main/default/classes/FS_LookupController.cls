/**
     * /*************************************************************************
     *
     * fusionSpan CONFIDENTIAL
     * __________________
     *
     *  All Rights Reserved.
     *
     * NOTICE:  All information contained herein is, and remains
     * the property of fusionSpan LLC,
     * The intellectual and technical concepts contained
     * herein are proprietary to fusionSpan
     * and may be covered by U.S. and Foreign Patents,
     * patents in process, and are protected by trade secret or copyright law.
     * Dissemination of this information or reproduction of this material
     * is strictly forbidden unless prior written permission is obtained
     * from fusionSpan.
     */

public with sharing class FS_LookupController {
    @AuraEnabled
    public static List<SObject> getResults(String sObjectName, String searchString) {
        String likeString = '\'%' + String.escapeSingleQuotes(searchString) + '%\'';
        String excludeString = '';

        //exclude account names that include 'household'
        if (sObjectName == 'Account') {
            excludeString += ' AND (NOT Name LIKE \'%household%\')';
        }

        //add to exclude string to exclude person accounts
        /*
        If (sObjectName == 'Account') {
            excludeString += ' and (is_person_account__c = false)';
        }
        */

        String searchQuery = 'SELECT Name FROM ' + String.escapeSingleQuotes(sObjectName) + ' WHERE Name LIKE ' + likeString + excludeString;
        List<SObject> results = Database.query(searchQuery); //NOPMD
        return results;
    }

    @AuraEnabled
    public static SObject getRecordFromId(String sObjectName, String recordId) {
        String searchQuery = 'SELECT Name From ' + String.escapeSingleQuotes(sObjectName) + ' WHERE Id=\'' + String.escapeSingleQuotes(recordId) + '\'';
        List<SObject> result = Database.query(searchQuery); //NOPMD
        return result[0];
    }
}