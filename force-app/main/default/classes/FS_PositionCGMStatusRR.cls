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

@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.AvoidGlobalModifier, PMD.ApexCRUDViolation')
global without sharing class FS_PositionCGMStatusRR extends Framework.Domain {

    global FS_PositionCGMStatusRR(List<PagesApi__Community_Group_Member__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_PositionCGMStatusRR(sObjectList);
        }
    }

    public override void afterUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(FS_PositionForCGRoutingRule.class.getName(), 'afterUpdate');
        updatePositionsStatusIfNeeded(records, (Map<Id, PagesApi__Community_Group_Member__c>) existingRecords);
        Framework.Log.pop();
    }

    private void updatePositionsStatusIfNeeded(List<PagesApi__Community_Group_Member__c> newRecords,
            Map<Id, PagesApi__Community_Group_Member__c> oldMap) {
        Set<Id> cgmsToProcess = new Set<Id>();
        for (PagesApi__Community_Group_Member__c currMember : newRecords) {
            if (currMember.PagesApi__Is_Active__c != oldMap.get(currMember.Id).PagesApi__Is_Active__c) {
                cgmsToProcess.add(currMember.Id);
            }
        }

        if (!cgmsToProcess.isEmpty()) {
            // basically fire the routing rule for processing Positions since this will cause the is active flag
            // to be calculated
            update [SELECT Id FROM FS_Position__c WHERE FS_Community_Group_Member__c IN :cgmsToProcess];
        }
    }
}