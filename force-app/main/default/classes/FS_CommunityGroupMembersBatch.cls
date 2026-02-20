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
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global without sharing class FS_CommunityGroupMembersBatch implements Database.Batchable<SObject>, Schedulable {
    private Boolean firstRun = true;
    private static final String ACTIVE_STATUS = 'Active';
    private static final Integer BATCH_SIZE = 50;

    private static final String TO_BE_DEACTIVATED_CGMT_QUERY = 'SELECT Id,FS_CGM_Term_Grace_Period_End_Date__c,FS_Is_Active__c FROM FS_Community_Group_Member_Term__c ' +
            '                                       WHERE FS_CGM_Term_Grace_Period_End_Date__c < TODAY  AND FS_Is_Active__c = TRUE';

    private static final String TO_BE_ACTIVATED_CGMT_QUERY = 'SELECT Id, FS_Community_Group_Member__c, FS_CGM_Term_Start_Date__c, FS_CGM_Term_End_Date__c, ' +
            ' FS_CGM_Term_Grace_Period_End_Date__c FROM FS_Community_Group_Member_Term__c WHERE FS_CGM_Term_Start_Date__c <= TODAY ' +
            ' AND FS_CGM_Term_Grace_Period_End_Date__c > TODAY AND FS_Is_Active__c = FALSE';


    global FS_CommunityGroupMembersBatch() {
        this(true);
    }

    global FS_CommunityGroupMembersBatch(Boolean firstRun) {
        if (firstRun == null) {
            firstRun = true;
        }

        this.firstRun = firstRun;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = firstRun ? TO_BE_DEACTIVATED_CGMT_QUERY : TO_BE_ACTIVATED_CGMT_QUERY;

        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        if (firstRun) {
            this.deactivateCGMT(scope);
        } else {
            this.activateCGMTAndUpdateCGM(scope);
        }
    }

    global void finish(Database.BatchableContext bc) {
        if (firstRun) {
            Database.executeBatch(new FS_CommunityGroupMembersBatch(false), BATCH_SIZE);
        }

    }
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FS_CommunityGroupMembersBatch(true), BATCH_SIZE);
    }
// Deactivate the community Group member Term record
    private void deactivateCGMT(List<FS_Community_Group_Member_Term__c> scope) {
        for (FS_Community_Group_Member_Term__c currTerm : scope) {
            currTerm.FS_Is_Active__c = false;
        }
        update scope;
    }
//updating Active community Group member record with Active Community group member Term record.
    private void activateCGMTAndUpdateCGM(List<FS_Community_Group_Member_Term__c> scope) {
        Map<Id, PagesApi__Community_Group_Member__c> toBeUpdatedCGMMap = new Map<Id, PagesApi__Community_Group_Member__c>();
        for (FS_Community_Group_Member_Term__c currTerm : scope) {
            currTerm.FS_Is_Active__c = true;
            PagesApi__Community_Group_Member__c cgm = new PagesApi__Community_Group_Member__c(Id = currTerm.FS_Community_Group_Member__c);
            cgm.FS_Start_Date__c = currTerm.FS_CGM_Term_Start_Date__c;
            cgm.FS_End_Date__c = currTerm.FS_CGM_Term_End_Date__c;
            cgm.FS_Grace_Period_End_Date__c = currTerm.FS_CGM_Term_Grace_Period_End_Date__c;
            cgm.PagesApi__Status__c = ACTIVE_STATUS;
            toBeUpdatedCGMMap.put(currTerm.FS_Community_Group_Member__c, cgm);
        }
        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);
        update scope;
        update toBeUpdatedCGMMap.values();
    }
}