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

public without sharing class FS_RefreshButtonController {

    private static final Integer BATCH_JOB_SIZE = 200;

    /**
     * @param financialPeriod the Financial period record id
     *
     * @return true in the event that there are no validation errors
     *
     * @throws - AuraHandled Exception if validations fail with more details in the error message.
     */
    @TestVisible
    private static Boolean validate(FS_Financial_Period__c financialPeriod) {

        if (!FS_FinancialPeriodUtils.validateStartAndEndDate(financialPeriod)) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.INVALID_DATA_FIELD);
        }

        if (financialPeriod.FS_Status__c == FS_FinancialPeriodUtils.PERIOD_CLOSED_STATUS ||
                financialPeriod.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_COMPLETE ) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.FINANCIAL_PERIOD_CLOSED);
        }

        if (financialPeriod.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_ASSIGN) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.TRANSACTION_LINE_PROCESSING);
        }

        if (financialPeriod.FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_LOCK) {
            FS_FinancialPeriodUtils.throwAuraHandledException(FS_FinancialPeriodUtils.TRANSACTION_LINE_LOCKED);
        }

        return true;
    }


    @AuraEnabled
    public static String linkNewTransactions(String recordId) {

        FS_Financial_Period__c period = FS_FinancialPeriodUtils.getFinancialPeriodFromRecordId(recordId);

        if (validate(period)) { // this method will throw an exception if there is an issue
            return Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), BATCH_JOB_SIZE);
        } else {
            return null;
        }
    }

    @AuraEnabled
    public static String getBatchJobInfo(String jobId, String financialPeriodId) {
        return FS_FinancialPeriodUtils.getBatchJobInfo(jobId, financialPeriodId);
    }
}