global class ISOC_UpdateMissionRelatedCounter implements Database.Batchable<sObject>,Schedulable {
    
    global void execute(SchedulableContext sc) {
        ISOC_UpdateMissionRelatedCounter batchJob =  new ISOC_UpdateMissionRelatedCounter();
        Database.executeBatch(batchJob, 200);
    }
    
 	global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator('SELECT Id , ISOC_Current_FY_Mission_Related_Activity__c FROM PagesApi__Community_Group__c ');
    } 
    
    global void execute(Database.BatchableContext bc, List<PagesApi__Community_Group__c> scope) {
   		List<PagesApi__Community_Group__c> communityGroupUpdate = new List<PagesApi__Community_Group__c>();   
        for (PagesApi__Community_Group__c COM: scope) {
            // Process records
            com.ISOC_Current_FY_Mission_Related_Activity__c = 0;
			communityGroupUpdate.add(com);
        }
        
        if(!communityGroupUpdate.isEmpty()){
			update communityGroupUpdate;
		}
    } 
    
    global void finish(Database.BatchableContext bc) {
        
    }
    
    
    

}