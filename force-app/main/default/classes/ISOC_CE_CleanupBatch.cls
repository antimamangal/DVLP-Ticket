public class ISOC_CE_CleanupBatch implements Database.Batchable<SObject>, Database.Stateful {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, ISOC_Status__c
            FROM ISOC_Chapter_Email__c
            WHERE ISOC_Status__c = 'New' OR ISOC_Status__c = null            
        ]);
    }

    public void execute(Database.BatchableContext bc, List<ISOC_Chapter_Email__c> scope) {
        try {
               delete scope;
        } catch (DmlException e) {
            System.debug('Error deleting ISOC_Chapter_Email__c records: ' + e.getMessage());
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('ISOC_CE_CleanupBatch completed: Deleted records with status New or empty.');
    }
}