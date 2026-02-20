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
 * @description Routing rule on PagesApi__Community_Group_Member__c
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
global without sharing class FS_UpdateChatterGroupMemberRoutingRule extends Framework.Domain {
    /**
     * @description Routing rule constructor class
     * @param sObjectList List of PagesApi__Community_Group_Member__c
     */
    public FS_UpdateChatterGroupMemberRoutingRule(List<PagesApi__Community_Group_Member__c> sObjectList) {
        super(sObjectList);
    }

    /**
     * @description Routing rule required class
     */
    global class Constructor implements Framework.Domain.DomainConstructor {
        /**
         * @description Routing rule required class
         * @param sObjectList List of sObjectList
         * @return Framework.Domain
         */
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_UpdateChatterGroupMemberRoutingRule(sObjectList);
        }
    }

    /**
     * @description To do the required processing for beforeUpdate
     * @param existingRecords Old record map
     */
    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(FS_UpdateChatterGroupMemberRoutingRule.class.getName(), 'Before update');
        processCGMs((List<PagesApi__Community_Group_Member__c>) records, (Map<Id, PagesApi__Community_Group_Member__c>) existingRecords);
        Framework.Log.pop();
    }

    private void processCGMs(List<PagesApi__Community_Group_Member__c> cgms, Map<Id, PagesApi__Community_Group_Member__c> existingCGMs) {
        List<PagesApi__Community_Group_Member__c> cgmList = new List<PagesApi__Community_Group_Member__c>();
        for (PagesApi__Community_Group_Member__c cgm : cgms) {
            if (existingCGMs.get(cgm.Id).PagesApi__Status__c != cgm.PagesApi__Status__c) {
                cgmList.add(cgm);
            }
        }
        if (!cgmList.isEmpty()) {
            FS_UpdateChatterGroupMemberClass.updateChatterGroupMember(cgmList);
        }
    }
}