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
 * @description Batch class to update PagesApi__Chatter_Group_Member_Id__c on PagesApi__Community_Group_Member__c
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
global without sharing class FS_UpdateChatterGroupMemberBatchClass implements Database.Batchable<sObject>, Schedulable {
    /**
     * @description To collect the CGM records to pass to the interface method execute
     * @param bc Database.BatchableContext
     * @return Database.QueryLocator
     */
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
                SELECT Id, PagesApi__Contact__c, PagesApi__Chatter_Group_Member_Id__c,
                        PagesApi__Community_Group__c, PagesApi__Status__c,PagesApi__Community_Group__r.PagesApi__Chatter_Group_Id__c
                FROM PagesApi__Community_Group_Member__c
                WHERE (PagesApi__Status__c = 'Active' AND PagesApi__Chatter_Group_Member_Id__c = NULL) OR
                (PagesApi__Status__c = 'Deactivated' AND PagesApi__Chatter_Group_Member_Id__c != NULL)
        ]);
    }

    /**
     * @description To do the required processing for each chunk of data
     * @param bc Database.BatchableContext
     * @param recordsToProcess List of CGM records
     */
    global void execute(Database.BatchableContext bc, List<PagesApi__Community_Group_Member__c> recordsToProcess) {
        List<PagesApi__Community_Group_Member__c> groupMembersToUpdate = FS_UpdateChatterGroupMemberClass.updateChatterGroupMember(recordsToProcess);
        if (!groupMembersToUpdate.isEmpty()) {
            update groupMembersToUpdate;
        }
    }

    /**
     * @description To send confirmation emails or execute post-processing operations
     * @param bc Database.BatchableContext
     */
    @SuppressWarnings('PMD.EmptyStatementBlock')
    global void finish(Database.BatchableContext bc) {
    }

    /**
     * @description To do the required processing for schedule job
     * @param sc SchedulableContext
     */
    global void execute(SchedulableContext sc) {
        FS_UpdateChatterGroupMemberBatchClass cgmClass = new FS_UpdateChatterGroupMemberBatchClass();
        Database.executeBatch(cgmClass);
    }
}