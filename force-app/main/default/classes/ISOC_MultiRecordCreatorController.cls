/**
* @File Name : ISOC_MultiRecordCreatorController.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : October 14, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | October 14, 2025 |   | Initial Version
**/

public with sharing class ISOC_MultiRecordCreatorController {

   

    @AuraEnabled
    public static Id createAdvocacyAction(ISOC_Advocacy_Action__c action) {
        if (action == null) {
            throw new AuraHandledException('Advocacy Action data is missing.');
        }

        try {
            insert action;
            return action.Id;
        } catch (DmlException e) {
            throw new AuraHandledException('Error during record creation: ' + e.getMessage());
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Id createTask(Task t) {
      
        
        try {
            insert t;
            return t.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating task: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static void updateActivityWhatId(Id activityId, Id whatId, String activityType) {
        try {
            if (activityType == 'Task') {
                Task t = new Task(Id = activityId, WhatId = whatId);
                update t;
            } else if (activityType == 'Event') {
                Event e = new Event(Id = activityId, WhatId = whatId);
                update e;
            }
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    @AuraEnabled
public static String createEvent(Event e, List<String> contactIds) {
    try {
        if (contactIds != null && !contactIds.isEmpty()) {
            e.WhoId = contactIds[0];
        }
        
        insert e;
        System.debug(contactIds);
        if (contactIds != null && contactIds.size() > 1) {
            List<EventRelation> relations = new List<EventRelation>();
            
            for (Integer i = 1; i < contactIds.size(); i++) {
                EventRelation er = new EventRelation();
                er.EventId = e.Id;
                er.RelationId = contactIds[i];
                er.IsParent = true; 
                er.IsInvitee = false;
                relations.add(er);
                System.debug('er'+er);
            }
            
            if (!relations.isEmpty()) {
                System.debug('relations'+relations);
                insert relations;
            }
        }
        
        return e.Id;
    } catch (Exception ex) {
        throw new AuraHandledException(ex.getMessage());
    }
}
}