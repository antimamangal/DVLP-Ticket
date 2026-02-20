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

public without sharing class FS_FinancialPeriodUtils {
    public static final String BATCH_STATUS_PROCESSING_ASSIGN = 'Processing Assign';
    public static final String BATCH_STATUS_PROCESSING_LOCK = 'Processing Lock';
    public static final String BATCH_STATUS_ASSIGN_COMPLETE = 'Completed Assign';
    public static final String BATCH_STATUS_LOCK_COMPLETE = 'Completed Lock';
    public static final String BATCH_STATUS_ASSIGN_ERROR = 'Assign Error';
    public static final String BATCH_STATUS_LOCK_ERROR = 'Lock Error';
    public static final String PERIOD_CLOSED_STATUS = 'Closed';
    public static final String PERIOD_OPEN_STATUS = 'Open';
    public static final String PERIOD_UNUSED_STATUS = 'Unused';

    // Salesforce Batch Job Statuses
    public static final String SF_BATCH_COMPLETED_STATUS = 'Completed';
    public static final String SF_BATCH_FAILED_STATUS = 'Failed';
    public static final String SF_BATCH_HOLDING_STATUS = 'Holding';
    public static final String SF_BATCH_QUEUED_STATUS = 'Queued';
    public static final String SF_BATCH_PREPARING_STATUS = 'Preparing';
    public static final String SF_BATCH_PROCESSING_STATUS = 'Processing';
    public static final String SF_BATCH_ABORTED_STATUS = 'Aborted';


    public static final String ASYNC_APEX_JOB_STATUS_FIELD = 'Status';
    public static final String ASYNC_APEX_JOB_EXTENDED_STATUS_FIELD = 'ExtendedStatus';

    public static final String TRANSACTION_REFRESH_QUERY = 'SELECT Id FROM OrderApi__Transaction_Line__c ' +
            'WHERE OrderApi__Date__c >= :startDate ' +
            'AND OrderApi__Date__c <= :endDate ' +
            'AND FS_Financial_Period__c = NULL';

    // these are transactions whose start and end date are outside of the period. It is the opposite of the refresh query above
    public static final String BAD_TRANSACTIONS_IN_FP_QUERY = 'SELECT Id FROM OrderApi__Transaction_Line__c ' +
            'WHERE (OrderApi__Date__c < :startDate ' +
            'OR OrderApi__Date__c > :endDate) ' +
            'AND FS_Financial_Period__c = :financialPeriodId';

    public static final String INVALID_DATA_FIELD = 'Invalid date field. Start Date and End Date must not be empty. ' +
        'Also Start Date must be before or equal to End Date.';
    public static final String FINANCIAL_PERIOD_CLOSED = 'The financial period is already closed';
    public static final String TRANSACTION_LINE_PROCESSING = 'Currently assigning transaction lines to this object. ' +
        'Please wait until it is completed';
    public static final String TRANSACTION_LINE_LOCKED = 'Currently attempting to lock this record. ' +
        'Please wait until it is complete before attempting to assign more transaction lines.';
    public static final String CLOSED_PERIOD = 'This period is already closed.';
    public static final String TRANSACTION_BEING_ASSIGNED = 'Transactions are currently being assigned to this period. Please wait until it completes before attempting to lock.';
    public static final String LOCKED_BATCH = 'Currently locking this batch. Please wait.';
    public static final String UNMATCHED_TRANSACTION_LINES_MEET_CRITERIA = 'There are some unmatched transactions lines that meet the criteria of this ' +
        'Financial Period. Please click Assign to assign the transactions to this ' +
        'Financial Period before clicking Lock.';
    public static final String UNMATCHED_TRANSACTION_LINES_OUTSIDE_PERIOD = 'There are some transactions lines tied to this financial period whose dates' +
        ' are outside of this period\'s start date and end date.' +
        ' Please review the dates on the transaction lines and remove.';
    /**
     * Finds the Financial period based on the id passed in.
     * Assumes that this method is called from a lightning controller.
     *
     * @param recordId - the Financial Period record id.
     *
     * @return - A Financial Period object with the following fields: Id, FS_Start_Date__c, FS_End_Date__c, FS_Status__c, FS_Batch_Job_Status__c
     * @throws - AuraHandledException - if no Financial record is found.
     */
    public static FS_Financial_Period__c getFinancialPeriodFromRecordId (Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Invalid record Id');
        }

        List<FS_Financial_Period__c> financialPeriods
                = [SELECT Id, FS_Start_Date__c, FS_End_Date__c, FS_Status__c,
                    FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c
                        FROM FS_Financial_Period__c WHERE Id = :recordId LIMIT 1];

        if(financialPeriods.isEmpty()) {
            throw new AuraHandledException('No matching Financial Period record found');
        }

        return financialPeriods.get(0);
    }

    public static String getBatchJobInfo(String jobId, String financialPeriodId) {

        if(jobId == null) {
            throw new AuraHandledException('Invalid job id');
        }

        // Get the ID of the AsyncApexJob representing this batch job
        // from Database.BatchableContext.
        // Query the AsyncApexJob object to retrieve the current job's information.
        List<AsyncApexJob> runningJob = [
                SELECT Id, Status, NumberOfErrors,
                        TotalJobItems, ExtendedStatus
                FROM AsyncApexJob
                WHERE Id = :jobId
                LIMIT 1
        ];

        if (runningJob.isEmpty()) {
            throw new AuraHandledException('Invalid job id');
        }

        FS_Financial_Period__c period = getFinancialPeriodFromRecordId(financialPeriodId);
        AsyncApexJob job = runningJob.get(0);

        if(job.Status == SF_BATCH_COMPLETED_STATUS) {
            // this can occur if there is an error on the finish method
            if(period.FS_Batch_Job_Status__c == BATCH_STATUS_ASSIGN_ERROR
                    || period.FS_Batch_Job_Status__c == BATCH_STATUS_LOCK_ERROR) {

                Map<String, Object> jobMap = (Map<String,Object>) JSON.deserializeUntyped(JSON.serialize(job));
                jobMap.put(ASYNC_APEX_JOB_STATUS_FIELD, SF_BATCH_FAILED_STATUS);
                jobMap.put(ASYNC_APEX_JOB_EXTENDED_STATUS_FIELD, period.FS_Batch_Job_Error_Message__c);

                return JSON.serialize(jobMap);
            }
        }

        return JSON.serialize(job);
    }

    public static void throwAuraHandledException(String message) {
        if (!Test.isRunningTest()) {
            throw new AuraHandledException(message);
        } else {
            AuraHandledException e = new AuraHandledException(message);
            e.setMessage(message);
            throw e;
        }
    }

    public static Boolean validateStartAndEndDate(FS_Financial_Period__c period) {
        return period?.FS_Start_Date__c != null && period?.FS_End_Date__c != null
                && period?.FS_Start_Date__c <= period?.FS_End_Date__c;
    }

}