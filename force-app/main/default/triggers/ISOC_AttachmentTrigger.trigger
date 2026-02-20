trigger ISOC_AttachmentTrigger on ISOC_Attachments__c (after update) {
    if (Trigger.isAfter && Trigger.isUpdate) {
        ISOC_AttachmentsTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
        ISOC_AttachmentsTriggerHandler.handleUnArchieve(Trigger.new, Trigger.oldMap);
    }
}