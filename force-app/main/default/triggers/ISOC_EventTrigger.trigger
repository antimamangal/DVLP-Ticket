trigger ISOC_EventTrigger on Event (after insert) { 
    if (Trigger.isAfter && Trigger.isInsert) { 
        ISOC_EventHandler.handleAfterInsert(Trigger.new); 
    } 
}