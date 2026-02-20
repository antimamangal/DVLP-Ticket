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
global without sharing class FS_PositionForCGRoutingRule extends Framework.Domain {

    public FS_PositionForCGRoutingRule(List<FS_Position__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_PositionForCGRoutingRule(sObjectList);
        }
    }


    private static List<FS_Community_Group_Position_Mapping__mdt> testSettings;

    @TestVisible
    private static void setTestSettings(List<FS_Community_Group_Position_Mapping__mdt> testSettingsIn) {
        testSettings = testSettingsIn;
    }

     public static Map<String,String> getCustomMetaDataSettings() {
        List<FS_Community_Group_Position_Mapping__mdt> matchingSettings = null;

        if (Test.isRunningTest() && testSettings != null) {
            matchingSettings = testSettings;
        } else {
            matchingSettings = [
                SELECT Id, MasterLabel, FS_Community_Group_Field__c
                FROM FS_Community_Group_Position_Mapping__mdt
            ];
        }

        Map<String, String> result = new Map<String, String>();
        if (!matchingSettings.isEmpty()) {
            for (FS_Community_Group_Position_Mapping__mdt cgpm : matchingSettings) {
                result.put(cgpm.MasterLabel, cgpm.FS_Community_Group_Field__c);
            }
        }

        return result;
    }

    public override void afterInsert() {
        Framework.Log.push(FS_PositionForCGRoutingRule.class.getName(), 'afterInsert');
        updateCGRecords(records);
        Framework.Log.pop();
    }

    public override void afterUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(FS_PositionForCGRoutingRule.class.getName(), 'afterUpdate');
        updateCGRecords(records);
        Framework.Log.pop();
    }

    public override void afterDelete() {
        Framework.Log.push(FS_PositionForCGRoutingRule.class.getName(),'After delete');
        updateCGRecords(records);
        Framework.Log.pop();
    }

    public static void updateCGRecords(List<FS_Position__c> positions) {
        List<PagesApi__Community_Group__c> cgForUpdate = new List<PagesApi__Community_Group__c>();
        Set<Id> cgIds = new Set<Id>();

        for (FS_Position__c pos : positions) {
            cgIds.add(pos.FS_Community_Group__c);
        }

        List<PagesApi__Community_Group__c> cgWithPositions  = [
            SELECT Id, Name,
            (
                SELECT Id, FS_Is_Active__c, FS_Position__c, FS_Contact__c,
                        FS_Community_Group_Member__c,
                        FS_Community_Group_Member__r.PagesApi__Is_Active__c
                FROM Positions__r WHERE FS_Community_Group_Member__r.PagesApi__Is_Active__c = TRUE
                ORDER BY FS_Position_End_Date__c ASC
            )
            FROM PagesApi__Community_Group__c
            WHERE Id IN: cgIds
        ];

        Map<String,String> fieldsMap = getCustomMetaDataSettings();
        if(!fieldsMap.isEmpty()) {
            for (PagesApi__Community_Group__c cg : cgWithPositions) {
                PagesApi__Community_Group__c cgItemForUpdate = new PagesApi__Community_Group__c(
                    Id = cg.Id
                );

                for (String key : fieldsMap.keySet()) {
                    cgItemForUpdate.put(fieldsMap.get(key),null);
                }

                // if there are 2 positions with the same role being activated, the one furthest in the future will
                // be picked since we are sorting in ascending date order.
                for (FS_Position__c pos : cg.Positions__r) {
                    if (fieldsMap.containsKey(pos.FS_Position__c)) {
                        if (pos.FS_Is_Active__c) {
                            cgItemForUpdate.put(fieldsMap.get(pos.FS_Position__c), pos.FS_Community_Group_Member__c);
                        } else {
                            cgItemForUpdate.put(fieldsMap.get(pos.FS_Position__c), null);
                        }
                    }
                }
                cgForUpdate.add(cgItemForUpdate);
            }
        }
        if (!cgForUpdate.isEmpty()) {
            FS_DMLManager.performDML(cgForUpdate, FS_DMLManager.DMLType.DML_UPDATE);
        }
    }
}