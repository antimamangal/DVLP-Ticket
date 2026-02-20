/**
 * @description Handler class for the EventTrigger. Contains logic to create Event Report
 * and Event Attendees Report records based on new Events.
 */
 public with sharing class ISOC_EventHandler {
    /**
     * @description Handles the after-insert logic for Events.
     * @param newEvents The list of Events from Trigger.new.
     */
    public static void handleAfterInsert(List<Event> newEvents) {
        
        List<Event> eventsToProcess = new List<Event>();
        for (Event evt : newEvents) {
            if (evt.ISOC_Work_Engagement__c != null) {
                eventsToProcess.add(evt);
            }
        }
        if (eventsToProcess.isEmpty()) {
            return;
        }
        
        List<ISOC_Event_Report__c> reportsToInsert = new List<ISOC_Event_Report__c>();
        for (Event evt : eventsToProcess) {
            ISOC_Event_Report__c report = new ISOC_Event_Report__c(
                Name = (evt.Subject != null && evt.Subject.length() > 80) ? evt.Subject.substring(0, 80) : evt.Subject,
                ISOC_Work_Engagement__c = evt.ISOC_Work_Engagement__c,
                ISOC_Location_Address__c = evt.Location,
                ISOC_Source__c = 'Salesforce Event',
                ISOC_Source_Record_Id__c = evt.Id
            );
            reportsToInsert.add(report);
        }
        
        Database.SaveResult[] reportInsertResults = Database.insert(reportsToInsert, false);
        
        Map<Id, Id> eventIdToReportIdMap = new Map<Id, Id>();
        for (Integer i = 0; i < reportInsertResults.size(); i++) {
            if (reportInsertResults[i].isSuccess()) {
                Id sourceEventId = (Id)reportsToInsert[i].ISOC_Source_Record_Id__c;
                Id newReportId = reportInsertResults[i].getId();
                eventIdToReportIdMap.put(sourceEventId, newReportId);
            }
        }
        if (eventIdToReportIdMap.isEmpty()) {
            return;
        }
        
        List<EventRelation> contactRelations = [
            SELECT EventId, RelationId 
            FROM EventRelation 
            WHERE EventId IN :eventIdToReportIdMap.keySet() 
              AND Relation.Type = 'Contact'
        ];
        
        List<ISOC_Event_Attendees_Report__c> attendeesToInsert = new List<ISOC_Event_Attendees_Report__c>();
        for (EventRelation er : contactRelations) {
            attendeesToInsert.add(new ISOC_Event_Attendees_Report__c(
                ISOC_Event_Report__c = eventIdToReportIdMap.get(er.EventId),
                ISOC_Contact__c = er.RelationId,
                ISOC_Attendance_Status__c = 'Registered'
            ));
        }
        if (!attendeesToInsert.isEmpty()) {
            insert attendeesToInsert;
        }
    }
}