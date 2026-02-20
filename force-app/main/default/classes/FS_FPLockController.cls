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

public without sharing class FS_FPLockController {

    private static final Integer BATCH_JOB_SIZE = 200;

    /**
     * @param period - the financial period
     *
     * @return - true if there are any transactions that should be in the period that are not currently included,
     * false if there are no transactions that need to be included in the period via the refresh button.
     */

    @TestVisible
    private static Boolean hasRemainingTransactionLinesThatShouldBeInPeriod(FS_Financial_Period__c period) {
        Date startDate = period.FS_Start_Date__c;
        Date endDate = period.FS_End_Date__c;

        List<OrderApi__Transaction_Line__c> lines
                = Database.query(FS_FinancialPeriodUtils.TRANSACTION_REFRESH_QUERY + ' LIMIT 1');

        return !lines.isEmpty();
    }

    @TestVisible
    private static Boolean hasOutOfPeriodTransactions(FS_Financial_Period__c period) {
        // Need these variables defined. They are used in the FS_FinancialPeriodUtils.BAD_TRANSACTIONS_IN_FP_QUERY string
        Date startDate = period.FS_Start_Date__c;
        Date endDate = period.FS_End_Date__c;
        Id financialPeriodId = period.Id;

        List<OrderApi__Transaction_Line__c> lines = Database.query(FS_FinancialPeriodUtils.BAD_TRANSACTIONS_IN_FP_QUERY
                + ' LIMIT 1');

        return !lines.isEmpty();
    }

    private static String validateRealtimeAndGetJobIdForBatchValidation(FS_Financial_Period__c period) {

        // this method will throw an exception if there is an issue.
        realTimeValidationsOrException(period);

        return Database.executeBatch(new FS_FPValidateAndLockBatch(period,
                FS_FPValidateAndLockBatch.BATCH_MODE.VALIDATE), BATCH_JOB_SIZE);
    }

    private static void realTimeValidationsOrException(FS_Financial_Period__c period) {
        if(!FS_FinancialPeriodUtils.validateStartAndEndDate(period)) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.INVALID_DATA_FIELD);
        }

        if(period.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_COMPLETE
                || period.FS_Status__c == FS_FinancialPeriodUtils.PERIOD_CLOSED_STATUS) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.CLOSED_PERIOD);
        }

        if(period.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_ASSIGN) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.TRANSACTION_BEING_ASSIGNED);
        }

        if(period.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_LOCK) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.LOCKED_BATCH);
        }


        if (hasRemainingTransactionLinesThatShouldBeInPeriod(period)) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.UNMATCHED_TRANSACTION_LINES_MEET_CRITERIA);
        }

        if (hasOutOfPeriodTransactions(period)) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.UNMATCHED_TRANSACTION_LINES_OUTSIDE_PERIOD);
        }

    }



    @AuraEnabled
    public static String validateTransactionLines(String financialPeriodId) {
        FS_Financial_Period__c period = FS_FinancialPeriodUtils.getFinancialPeriodFromRecordId(financialPeriodId);
        return validateRealtimeAndGetJobIdForBatchValidation(period);
    }

    @AuraEnabled
    public static String lockTransactionLines(String financialPeriodId) {
        FS_Financial_Period__c period = FS_FinancialPeriodUtils.getFinancialPeriodFromRecordId(financialPeriodId);

        return Database.executeBatch(new FS_FPValidateAndLockBatch(period,
                FS_FPValidateAndLockBatch.BATCH_MODE.LOCK), BATCH_JOB_SIZE);
    }

    @AuraEnabled
    public static String getBatchJobInfo(String jobId, String financialPeriodId) {

        return FS_FinancialPeriodUtils.getBatchJobInfo(jobId, financialPeriodId);

    }
}