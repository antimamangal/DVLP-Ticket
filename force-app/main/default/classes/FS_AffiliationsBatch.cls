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
/**
 * @description When the Primary contact affiliation record is expired, This will update the Status field on Affiliation
 * object is to Past
 * When the Primary Account Affiliation record is expired, This will update the Status field on Affiliation
 * object is to Past
 * When the Affiliation record’s Status is Future and start date is now today’s date then This will update the
 * Status field on the object is to Active
 */
global without sharing class FS_AffiliationsBatch  implements Database.Batchable<SObject>, Schedulable {
    private Boolean firstRun = true;
    private String recordTypeId = FS_AffiliationsHelper.ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
    private static final String TO_BE_DEACTIVATED_AFFILIATIONS_QUERY = 'SELECT Id, RecordTypeId, FS_Child_Contact__c, FS_Is_Default__c, ' +
            'FS_End_Date__c, FS_Is_Primary_Account__c, FS_Is_Primary_Contact__c, FS_Parent_Account__c, FS_Parent_Contact__c, FS_Relationship__c, ' +
            'FS_Start_Date__c, FS_Status__c FROM FS_Affiliation__c WHERE FS_Status__c = \'Active\' AND FS_End_Date__c < TODAY ' +
            'AND FS_Parent_Account__c != NULL AND FS_Child_Contact__c != NULL AND RecordTypeId = :recordTypeId AND FS_Is_Default__c = FALSE';

    private static final String TO_BE_ACTIVATED_AFFILIATIONS_QUERY = 'SELECT Id, RecordTypeId, FS_Child_Contact__c, FS_Is_Default__c, ' +
            'FS_End_Date__c, FS_Is_Primary_Account__c, FS_Is_Primary_Contact__c, FS_Parent_Account__c, FS_Parent_Contact__c, FS_Relationship__c, ' +
            'FS_Start_Date__c, FS_Status__c FROM FS_Affiliation__c WHERE FS_Status__c = \'Future\' AND FS_Start_Date__c <= TODAY ' +
            'AND FS_Parent_Account__c != NULL AND FS_Child_Contact__c != NULL AND RecordTypeId = :recordTypeId';


    /**
     * @description This constructor is needed in order to schedule from the UI
     *
     */
    global FS_AffiliationsBatch() {
        this(true);
    }

    /**
     * @description This constructor is used to assign the firstRun variable if the value is either specified or not specified
     * @param firstRun is boolean variable
     */
    global FS_AffiliationsBatch(Boolean firstRun) {
        if(firstRun == null) {
            firstRun = true;
        }
        this.firstRun = firstRun;
    }
    /**
     * @description This start method is used get the records which are going to be Deactivated or Activated
     * @param bc is Database.BatchableContext Type of variable
     * @return affiliation records which are going to be Deactivated or Activated
     */
    global Database.QueryLocator start(Database.BatchableContext bc){
        String query = firstRun ? TO_BE_DEACTIVATED_AFFILIATIONS_QUERY : TO_BE_ACTIVATED_AFFILIATIONS_QUERY;
        return Database.getQueryLocator(query);
    }
    /**
     * @description This method is used to process the Affiliation records either to be Deactivated or Activated
     * @param bc is Database.BatchableContext Type of variable
     * @param scope is List of Affiliation records which are going to Activated/Deactivated
     */
    global void execute(Database.BatchableContext bc, List<SObject> scope){
        if(this.firstRun){
            this.deactivateAffiliations(scope);
        }else {
            this.activateAffiliations(scope);
        }
    }
    /**
     * @description This method is used to activate the affiliation records
     * @param scope is List of Affiliation records which are going to Activated
     */
    private void activateAffiliations(List<FS_Affiliation__c> scope) {
        List<FS_Affiliation__c> affiliationsToBeProcessed = new List<FS_Affiliation__c>();
        for(FS_Affiliation__c affiliation : (List<FS_Affiliation__c>) scope){
            affiliation.FS_Status__c = 'Active';
            if(affiliation.FS_Is_Primary_Contact__c || affiliation.FS_Is_Primary_Account__c){
                affiliationsToBeProcessed.add(affiliation);
            }
        }
        update scope;
        if(!affiliationsToBeProcessed.isEmpty()){
            FS_AffiliationsHelper.isInsertAffFirstTime = true;
            FS_AffiliationsHelper.updateContactAccountWhenAffiliationInserted(affiliationsToBeProcessed);
        }
    }
    /**
     * @description This method is used to Deactivate the Affiliation records
     * @param scope is List of Affiliation records which are going to Deactivated
     */
    private void deactivateAffiliations(List<FS_Affiliation__c> scope) {
        FS_AffiliationsHelper.isUpdateAffFirstTime = true;
        List<FS_Affiliation__c> affiliationsToBeProcessed = new List<FS_Affiliation__c>();
        for(FS_Affiliation__c affiliation : (List<FS_Affiliation__c>) scope){
            affiliation.FS_Status__c = 'Past';
            if(affiliation.FS_Is_Primary_Contact__c || affiliation.FS_Is_Primary_Account__c){
                affiliationsToBeProcessed.add(affiliation);
            }
        }
        FS_AffiliationsHelper.updateContactOrAccountWhenAffiliationUpdated(affiliationsToBeProcessed, null);
        update scope;
    }

    /**
     * @description This method is needed in order to schedule from the UI
     * @param bc is Database.BatchableContext Type of variable
     */
    global void finish(Database.BatchableContext bc){
        if(firstRun) {
            Database.executeBatch(new FS_AffiliationsBatch(false), FS_AffiliationsHelper.BATCH_JOB_SIZE);
        }
    }
    /**
    * @description This method is to execute the batch job with particular batch size
    * @param sc is SchedulableContext type of variable
    */
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FS_AffiliationsBatch(true), FS_AffiliationsHelper.BATCH_JOB_SIZE);
    }
}