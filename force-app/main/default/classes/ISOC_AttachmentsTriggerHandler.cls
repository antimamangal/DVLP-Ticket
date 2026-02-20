public with sharing class ISOC_AttachmentsTriggerHandler {
    public static void handleAfterUpdate(List<ISOC_Attachments__c> newAttachments, Map<Id, ISOC_Attachments__c> oldMap){
        Set<Id> Ids = new Set<Id>();
        for(ISOC_Attachments__c att:newAttachments){
            if(att.ISOC_Status__c== 'Archived' && (oldMap.get(att.id).ISOC_Status__c == 'Unarchived' || oldMap.get(att.id).ISOC_Status__c == null)){
                Ids.add(att.Id);
            }
        }
        
        if(!Ids.isEmpty()){
            ISOC_AttachmentsTriggerHandler.Futurecaolloutm(Ids);
        }
    }
    
    Public static void handleUnArchieve(List<ISOC_Attachments__c> newAttachments, Map<Id, ISOC_Attachments__c> oldMap){
        Set<Id> Ids = new Set<Id>();
        for(ISOC_Attachments__c att:newAttachments){
            if(att.ISOC_Status__c== 'Archived' && oldMap.get(att.id).ISOC_Status__c == 'Unarchived'){
                Ids.add(att.Id);
            }
        }
        
        if(!Ids.isEmpty()){
            ISOC_AttachmentsTriggerHandler.FuturecaolloutUnarchieve(Ids);
        }
    }
    
    @future(callout=true)
    public static void Futurecaolloutm(set<Id> attIds){
        List<ISOC_Attachments__c> isocAtt = [select id, ISOC_Status__c, ISOC_OneDrive_Item_ID__c from ISOC_Attachments__c where Id IN: attIds];
        for(ISOC_Attachments__c att:isocAtt){
            ISOC_CloudStorageService.moveFileToArchivedFolder(att.ISOC_OneDrive_Item_ID__c);
        }
    }
    
    @future(callout=true)
    public static void FuturecaolloutUnarchieve(set<Id> attIds){
        List<ISOC_Attachments__c> isocAtt = [select id, ISOC_Status__c, ISOC_OneDrive_Item_ID__c from ISOC_Attachments__c where Id IN: attIds];
        for(ISOC_Attachments__c att:isocAtt){
            System.debug('calling unarchieve for'+att.ISOC_OneDrive_Item_ID__c);
            ISOC_CloudStorageService.unarchiveFile(att.ISOC_OneDrive_Item_ID__c);
        }
    }
}