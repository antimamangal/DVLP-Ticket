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

public without sharing class FS_LinkToFinancialPeriodBatch implements Database.Batchable<SObject>, Database.Stateful {
    private final FS_Financial_Period__c period;
    @TestVisible
    private Boolean errorOccurred = false;
    private String firstErrorMessage;

    /**
     * @param period - Needs to have start date and end date defined.
     */
    public FS_LinkToFinancialPeriodBatch(FS_Financial_Period__c period) {

        // lock for processing. Status will only be changed if an error has occurred or
        // if the Assign is successful.
        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_ASSIGN;
        period.FS_Batch_Job_Error_Message__c = null;
        update period;

        this.period = period;
    }

    public Database.QueryLocator start(Database.BatchableContext param1) {
        // we need these 2 dates for the query string in TRANSACTION_REFRESH_QUERY
        Date startDate = period.FS_Start_Date__c;
        Date endDate = period.FS_End_Date__c;

        return Database.getQueryLocator(FS_FinancialPeriodUtils.TRANSACTION_REFRESH_QUERY);
    }

    public void execute(Database.BatchableContext bc, List<SObject> records) {

        // check if an error as occurred previously in an earlier execution context and stop processing
        if (errorOccurred) {
            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            update period;

            System.abortJob(bc.getJobId());
        }

        try {
            for (OrderApi__Transaction_Line__c currTransactionLine : ((List<OrderApi__Transaction_Line__c>) records)) {
                currTransactionLine.FS_Financial_Period__c = period.Id;
            }

            update records;

        } catch (Exception e) {
            errorOccurred = true;
            firstErrorMessage = e.getMessage();
            throw e;
        }
    }

    public void finish(Database.BatchableContext param1) {

        if (errorOccurred) {
            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            period.FS_Batch_Job_Error_Message__c = firstErrorMessage;
        } else {
            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_COMPLETE;
            period.FS_Batch_Job_Error_Message__c = null;
        }

        update period;
    }


}