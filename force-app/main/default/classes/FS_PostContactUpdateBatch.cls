/**
 * Created by bdogan on 5/22/25.
 */

public with sharing class FS_PostContactUpdateBatch implements Database.Batchable<SObject>, System.Schedulable {

    private List<Id> contactIdsToProcess = new List<Id>();

    public FS_PostContactUpdateBatch(List<Id> contactIds) {
        this.contactIdsToProcess = contactIds;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (contactIdsToProcess.isEmpty()) {
            return null;
        }

        return Database.getQueryLocator([
                SELECT Id,
                        Email,
                        FS_Suppress_Background_Comms__c
                FROM Contact
                WHERE Id IN :contactIdsToProcess
                AND FS_Suppress_Background_Comms__c = TRUE
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Contact> scope) {
        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact contact : scope) {
            if (contact.FS_Suppress_Background_Comms__c == true) {
                contact.FS_Suppress_Background_Comms__c = false;
                contactsToUpdate.add(contact);
            }
        }

        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Optional: Add any post-processing logic here
    }

    public void execute(SchedulableContext context) {
        Database.executeBatch(new FS_PostContactUpdateBatch(this.contactIdsToProcess), 100);
    }
}