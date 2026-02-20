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

public without sharing class FS_ContactToUserPeriodicSync implements Schedulable, Database.Batchable<SObject>, Database.AllowsCallouts {

    @TestVisible
    private static List<ContactToUserFieldMapping__c> fieldMappings;

    public Database.QueryLocator start(Database.BatchableContext param1) {
        Datetime lastHour = System.now().addHours(-1); //NOPMD
        if (fieldMappings == null) {
            getFieldMappings();
        }
        if (fieldMappings.isEmpty()) {
            return null;
        }
        Set<String> contactFields = new Set<String>();
        for (ContactToUserFieldMapping__c fieldMapping : fieldMappings) {
            contactFields.add(fieldMapping.ContactField__c);
        }
        String query = 'SELECT Id,' + String.join(new List<String>(contactFields), ',') +
                ' FROM Contact' +
                ' WHERE LastModifiedDate >= :lastHour' +
                ' AND FS_Suppress_Background_Comms__c = False';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext param1, List<SObject> param2) {

        List<User> usersToUpdate = new List<User>();

        try {

            if (fieldMappings == null) {
                getFieldMappings();
            }

            List<Contact> contactsList = (List<Contact>) param2;
            Map<Id, Contact> contactsMap = new Map<Id, Contact>();

            for (Contact con : contactsList) {
                contactsMap.put(con.Id, con);
            }

            Set<String> userFields = new Set<String>();
            for (ContactToUserFieldMapping__c fieldMapping : fieldMappings) {
                userFields.add(fieldMapping.UserField__c);
            }

            Set<Id> contactIds = contactsMap.keySet(); //NOPMD

            String userQuery = 'SELECT Id,ContactId,' + String.join(new List<String>(userFields), ',')
                    + ' FROM User WHERE ContactId IN :contactIds';

            List<Database.SaveResult> results = updateUsers(Database.query(userQuery), contactsMap, usersToUpdate);

            List<String> userIdsAndErrors = new List<String>();
            for (Integer i = 0; i < results.size(); i++) {
                Database.SaveResult currResult = results[i];
                User originalUsr = null;
                originalUsr = usersToUpdate[i];

                if (!currResult.isSuccess()) {
                    List<Database.Error> errors = currResult.getErrors();
                    // use iteration to get the id of user, since the getId method will always return null
                    userIdsAndErrors.add(originalUsr.Id + ' : ' + errors[0].getMessage());
                }
            }

            if (!userIdsAndErrors.isEmpty()) {
                throw new FS_ContactToUserPeriodicSyncException(userIdsAndErrors.size()
                        + ' error(s) occurred when updating users from related contacts. Users and Errors:  '
                        + String.join(userIdsAndErrors, ','));
            }

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            throw e;
        }
    }

    private static List<Database.SaveResult> updateUsers(List<User> usersToCheckUpdate, Map<Id, Contact> contactsMap, List<User> usersToUpdate) {

        for (User usr : usersToCheckUpdate) {
            Contact relatedContact = contactsMap.get(usr.ContactId);
            Boolean needsUpdating = false;
            for (ContactToUserFieldMapping__c fieldMapping : fieldMappings) {
                if (usr.get(fieldMapping.UserField__c) != relatedContact.get(fieldMapping.ContactField__c) &&
                        (((fieldMapping.UserField__c == 'Username' || fieldMapping.UserField__c == 'Email') && String.isNotBlank((String) relatedContact.get(fieldMapping.ContactField__c)))
                                || (fieldMapping.UserField__c != 'Username' && fieldMapping.UserField__c != 'Email')
                        )) {
                    usr.put(fieldMapping.UserField__c, relatedContact.get(fieldMapping.ContactField__c));
                    needsUpdating = true;
                }
            }

            if (needsUpdating) {
                usersToUpdate.add(usr);
            }
        }

        List<Database.SaveResult> dataBaseResults = new List<Database.SaveResult>();
        if (Test.isRunningTest()) {
            System.runAs(new User(Id = UserInfo.getUserId())) {
                // we aren't doing partial saves here since we are throwing exceptions further down. Which will
                // rollback all DML in this context. This will just help us track the problematic records.
                dataBaseResults = Database.update(usersToUpdate, false);
            }
        } else {
            // we aren't doing partial saves here since we are throwing exceptions further down. Which will
            // rollback all DML in this context. This will just help us track the problematic records.
            dataBaseResults = Database.update(usersToUpdate, false);
        }
        return dataBaseResults;
    }

    @SuppressWarnings('PMD.EmptyStatementBlock')
    public void finish(Database.BatchableContext param1) {

    }

    public void execute(SchedulableContext param1) {
        Database.executeBatch(new FS_ContactToUserPeriodicSync(), 50);
    }

    private static void getFieldMappings() {
        fieldMappings = [
                SELECT Id, ContactField__c, UserField__c
                FROM ContactToUserFieldMapping__c
                WHERE IsActive__c = TRUE
        ];
        if (Test.isRunningTest()) {
            fieldMappings.addAll(new List<ContactToUserFieldMapping__c>{
                    new ContactToUserFieldMapping__c(ContactField__c = 'Email', UserField__c = 'Email', IsActive__c = true),
                    new ContactToUserFieldMapping__c(ContactField__c = 'Email', UserField__c = 'Username', IsActive__c = true),
                    new ContactToUserFieldMapping__c(ContactField__c = 'FirstName', UserField__c = 'FirstName', IsActive__c = true),
                    new ContactToUserFieldMapping__c(ContactField__c = 'LastName', UserField__c = 'LastName', IsActive__c = true)
            });
        }
    }

    public class FS_ContactToUserPeriodicSyncException extends Exception {
    }
}