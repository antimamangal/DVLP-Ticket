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

@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.AvoidGlobalModifier,PMD.EmptyStatementBlock,PMD.ApexCRUDViolation')
global with sharing class FS_PositionBatch implements Database.Batchable<SObject>, Schedulable {
    private static final String CUSTOM_METADATA_DEVELOPER_NAME = 'FS_Positions_Batch_Job';
    private static final Integer BATCH_SIZE;
    private static final Date TODAY_DATE = Date.today();

    static {
        List<FS_Constants__mdt> positionsSetting = [SELECT Id, FS_Integer_Value__c FROM FS_Constants__mdt WHERE DeveloperName = :CUSTOM_METADATA_DEVELOPER_NAME];
        Integer batchSizeFromSetting = 200;

        if (positionsSetting.size() > 0 && positionsSetting[0].FS_Integer_Value__c != null) {
            batchSizeFromSetting = Integer.valueOf(positionsSetting[0].FS_Integer_Value__c);
        }

        BATCH_SIZE = System.Test.isRunningTest() ? 200 : batchSizeFromSetting;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            'SELECT Id, FS_Position_Start_Date__c, FS_Position_End_Date__c, FS_Is_Active__c ' +
            'FROM FS_Position__c '+
            'WHERE (FS_Position_Start_Date__c <= TODAY AND FS_Position_End_Date__c >= TODAY AND FS_Is_Active__c = false) '+
            'OR ((FS_Position_Start_Date__c > TODAY OR FS_Position_End_Date__c < TODAY) AND FS_Is_Active__c = true)');
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        updateActivation(scope);
    }

    global void finish(Database.BatchableContext bc) {
        
    }

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FS_PositionBatch(), BATCH_SIZE);
    }

    public static void updateActivation(List<FS_Position__c> positions) {
        List<FS_Position__c> positionsForUpdate = new List<FS_Position__c>();
        for (FS_Position__c pos : positions) {
            if(pos.FS_Position_Start_Date__c <= TODAY_DATE && pos.FS_Position_End_Date__c >= TODAY_DATE && pos.FS_Is_Active__c != true) {
                pos.FS_Is_Active__c = true;
                positionsForUpdate.add(pos);
            } else if((pos.FS_Position_Start_Date__c > TODAY_DATE || pos.FS_Position_End_Date__c < TODAY_DATE) && pos.FS_Is_Active__c != false) {
                pos.FS_Is_Active__c = false;
                positionsForUpdate.add(pos);
            }
        }

        if (!positionsForUpdate.isEmpty()) {
            FS_DMLManager.performDML(positionsForUpdate, FS_DMLManager.DMLType.DML_UPDATE);
        }
    }
}