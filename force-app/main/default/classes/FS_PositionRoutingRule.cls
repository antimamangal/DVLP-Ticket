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
global without sharing class FS_PositionRoutingRule extends Framework.Domain {
    private static final String DEFAULT_ROLE = FS_Constants__mdt.getInstance('FS_Default_Role')?.FS_Text_Value__c;

    private static final Date TODAY_DATE = Date.today();
    private static final Map<String, Integer> HIERARCHY_MAP = getOrderedPositions();

    private static Map<String,Integer> getOrderedPositions() {
        Map<String,Integer> result = new Map<String,Integer>();
        Schema.DescribeFieldResult fieldResult = FS_Position__c.FS_Position__c.getDescribe();
		List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
		for (Integer i = 0; i < ple.size(); i++){
			result.put(ple[i].getValue(), i);
		}
        return result;
    }

    public FS_PositionRoutingRule(List<FS_Position__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_PositionRoutingRule(sObjectList);
        }
    }

    public override void beforeInsert() {
        fillPositionFields(records, true);
    }

    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        fillPositionFields(records, false);
    }

    public override void afterInsert() {
        Framework.Log.push(FS_PositionRoutingRule.class.getName(), 'afterInsert');
        updateRelatedCGMRecord(records);
        FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
        leaderUserService.updateContactPendingActions(records, false);
        Framework.Log.pop();
    }

    public override void afterUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(FS_PositionRoutingRule.class.getName(), 'afterUpdate');
        updateRelatedCGMRecord(records);
        FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
        leaderUserService.updateContactPendingActions(records, existingRecords.values());
        Framework.Log.pop();
    }

    public override void afterDelete() {
        Framework.Log.push(FS_PositionRoutingRule.class.getName(),'After delete');
        FS_LeaderUserService leaderUserService = new FS_LeaderUserService();
        leaderUserService.updateContactPendingActions(records, true);
        updateRelatedCGMRecord(records);
        Framework.Log.pop();
    }

    public static void fillPositionFields(List<FS_Position__c> positions, Boolean isInsert) {

        if (isInsert) {
            Set<Id> cGMIdsForUpdate = new Set<Id>();

            for (FS_Position__c pos : positions) {
                cGMIdsForUpdate.add(pos.FS_Community_Group_Member__c);
            }

            Map<Id, PagesApi__Community_Group_Member__c> positionsWithAllData = new Map<Id, PagesApi__Community_Group_Member__c>([
                    SELECT Id, PagesApi__Contact__c, PagesApi__Community_Group__c,
                            PagesApi__Community_Group__r.PagesApi__Type__c, PagesApi__Is_Active__c
                    FROM PagesApi__Community_Group_Member__c
                    WHERE Id IN: cGMIdsForUpdate
            ]);


            for (FS_Position__c pos : positions) {
                pos.FS_Community_Group_Type__c = positionsWithAllData.get(pos.FS_Community_Group_Member__c).PagesApi__Community_Group__r.PagesApi__Type__c;
                pos.FS_Contact__c = positionsWithAllData.get(pos.FS_Community_Group_Member__c).PagesApi__Contact__c;
                pos.FS_Community_Group__c = positionsWithAllData.get(pos.FS_Community_Group_Member__c).PagesApi__Community_Group__c;
            }
        }
        

        for (FS_Position__c pos : positions) {
            if(pos.FS_Position_Start_Date__c <= TODAY_DATE && pos.FS_Position_End_Date__c > TODAY_DATE
                    /*&& positionsWithAllData.get(pos.FS_Community_Group_Member__c).PagesApi__Is_Active__c*/) {
                pos.FS_Is_Active__c = true;
            } else {
                pos.FS_Is_Active__c = false;
            }
        }
    }

    public static void updateRelatedCGMRecord(List<FS_Position__c> positions) {
        List<Id> cGMIdsForUpdate = new List<Id>();


        for (FS_Position__c pos : positions) {
            cGMIdsForUpdate.add(pos.FS_Community_Group_Member__c);
        }

        recalculateCGMInfo(cGMIdsForUpdate);
    }

    public static void recalculateCGMInfo(List<Id> cGMIdsForUpdate) {
        List<PagesApi__Community_Group_Member__c> cgmsForUpdate = new List<PagesApi__Community_Group_Member__c>();
        List<PagesApi__Community_Group_Member__c> cgmsWithAllData = new List<PagesApi__Community_Group_Member__c>([
            SELECT Id, FS_Positions__c, (
                SELECT Id, FS_Position__c
                FROM Positions__r
                WHERE FS_Is_Active__c = TRUE
            )
            FROM PagesApi__Community_Group_Member__c 
            WHERE Id IN: cGMIdsForUpdate
        ]);
        
        for (PagesApi__Community_Group_Member__c cgm : cgmsWithAllData) {
            List<String> result = buildPosition(cgm.Positions__r);
            if (String.join(result, ', ') != cgm.FS_Positions__c) {
                cgmsForUpdate.add(
                    new PagesApi__Community_Group_Member__c(
                        Id = cgm.Id,
                        FS_Positions__c = String.join(result, ', '),
                        PagesApi__Role__c = result.size() > 0 ? result[0] : DEFAULT_ROLE
                    )
                );
            }
        }

        if (!cgmsForUpdate.isEmpty()) {
            FS_DMLManager.performDML(cgmsForUpdate, FS_DMLManager.DMLType.DML_UPDATE);
        }
    }

    public static List<String> buildPosition(List<FS_Position__c> positions) {
        Set<String> positionList = new Set<String>();

        for (FS_Position__c pos : positions) {
            positionList.add(pos.FS_Position__c);
        }

        Map<Integer, String> sortedData = new Map<Integer,String>();
        List<Integer> sortedNumbers = new List<Integer>();
        for (String str : positionList) {
            if (HIERARCHY_MAP.containsKey(str) && !sortedData.values().contains(str)) {
                sortedData.put(HIERARCHY_MAP.get(str),str);
                sortedNumbers.add(HIERARCHY_MAP.get(str));
            }
        }
        
        sortedNumbers.sort();
        List<String> result = new List<String>();
        for(Integer i = 0; i < sortedNumbers.size(); i++) {
            result.add(sortedData.get(sortedNumbers[i]));
        }
        return result;
    }
}