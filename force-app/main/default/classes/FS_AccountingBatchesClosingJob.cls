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

global without sharing class FS_AccountingBatchesClosingJob  implements Database.Batchable<SObject>, Schedulable {

    @TestVisible
    private static List<FS_Accounting_Batch_Settings__mdt> accBatchSettings;

    @TestVisible
    private static Datetime batchesToCloseGMT;

    //This empty constructor is needed for salesforce to schedule and run batch jobs from the UI
    @SuppressWarnings('PMD.EmptyStatementBlock')
    global FS_AccountingBatchesClosingJob() {
    }

    global FS_AccountingBatchesClosingJob(List<FS_Accounting_Batch_Settings__mdt> accBatchSettingsIn) {
        accBatchSettings = accBatchSettingsIn;
    }
    static{
        if(accBatchSettings == null){
            accBatchSettings = [SELECT Id, MasterLabel, FS_Batch_Name_Format__c,FS_Timezone__c,FS_Cutoff_Time__c,FS_Business_Group_Id__c,
                    FS_Payment_Gateway_Record_Id__c, FS_User_Profile_Id__c FROM FS_Accounting_Batch_Settings__mdt];
        }

        if (batchesToCloseGMT == null) {
            batchesToCloseGMT =  Datetime.now().addHours(-24);
        }
    }

    global Database.QueryLocator start(Database.BatchableContext bC) {

        Set<String> batchNamesSet = new Set<String>();
        Map<Id, String> batchNamesMap = new Map<Id, String>();

        // we are moving the batch job back 1 day because:
        // 1. Our job might start the day after the batch was supposed to be closed, so we subtract 24 hours.
        FS_AccountingBatchRoutingRule.getBatchNamesMap(accBatchSettings, batchNamesMap, batchesToCloseGMT);

        if(batchNamesMap != null){
            for(String batchName : batchNamesMap.values()){
                batchNamesSet.add(batchName);
            }
        }
        String query = 'SELECT Id, OrderApi__Opened_Date__c, OrderApi__Actual_Count__c, OrderApi__Actual_Amount__c ' +
                ' FROM OrderApi__Batch__c WHERE OrderApi__Is_Closed__c = FALSE AND Name IN :batchNamesSet';
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bC, List<SObject> scope) {
        for(OrderApi__Batch__c batch : (List<OrderApi__Batch__c>)scope){
            batch.OrderApi__Expected_Count__c = batch.OrderApi__Actual_Count__c;
            batch.OrderApi__Expected_Amount__c = batch.OrderApi__Actual_Amount__c;
            batch.OrderApi__Is_Closed__c = true;
            batch.OrderApi__Closed_Date__c = System.today();
        }
        update scope;
    }
    @SuppressWarnings('PMD.EmptyStatementBlock')
    global void finish(Database.BatchableContext bC) {

    }

    public void execute(SchedulableContext sC) {
        Database.executeBatch(new FS_AccountingBatchesClosingJob(accBatchSettings));
    }
}