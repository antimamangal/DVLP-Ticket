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

@IsTest
public without sharing class FS_RefreshButtonControllerTest {

    @IsTest
    private static void validate_InvalidEndDate_ExpectException() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();
        period.FS_End_Date__c = Date.today().addDays(-100);

        try {

            FS_RefreshButtonController.validate(period);
            System.assert(false, 'End date should not be before start date. This validation should fail');

        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void validate_ValidFinancialPeriod_ExpectPass() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();
        System.assert(FS_RefreshButtonController.validate(period), 'This is a valid period');
    }

    @IsTest
    private static void validate_PeriodClosed_ExpectException() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        // Make this period invalid for refresh
        period.FS_Status__c = FS_FinancialPeriodUtils.PERIOD_CLOSED_STATUS;
        insert period;

        try {

            FS_RefreshButtonController.validate(period);

            System.assert(false, 'Closed Periods are invalid for refresh');
        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void validate_AlreadyProcessingAssign_ExpectException() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        // Make this period invalid for refresh
        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_ASSIGN;
        insert period;
        try {
            FS_RefreshButtonController.validate(period);
            System.assert(false,
                    'Currently Assigning Transactions to this record. Should fail');
        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void validate_AlreadyProcessingLock_ExpectException() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        // Make this period invalid for refresh
        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_LOCK;
        insert period;
        try {

            FS_RefreshButtonController.validate(period);

            System.assert(false,
                    'Currently Locking this record. Should fail');
        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void validate_BatchStatusLocked_ExpectException() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        // Make this period invalid for refresh
        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_COMPLETE;
        insert period;

        try {

            FS_RefreshButtonController.validate(period);
            System.assert(false,
                    'Record already locked. Should fail');

        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void validate_BatchStatusAssignError_ExpectPass() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
        insert period;

        FS_RefreshButtonController.validate(period);
        System.assert(FS_RefreshButtonController.validate(period),
                'Batch Status Errors should not prevent validation.');
    }

    @IsTest
    private static void validate_BatchStatusLockError_ExpectPass() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createValidPeriod();

        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
        insert period;

        FS_RefreshButtonController.validate(period);
        System.assert(FS_RefreshButtonController.validate(period),
                'Batch Status Errors should not prevent validation.');
    }


    @IsTest
    private static void linkNewTransactions_ValidPeriodId_ExpectBatchJobIdAndStatusAssignProcessing() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        String jobId = FS_RefreshButtonController.linkNewTransactions(period.Id);

        System.assert([SELECT Id FROM AsyncApexJob WHERE Id = :jobId].size() == 1,
                'There should be a batch job scheduled');
        System.assert([SELECT Id,
                FS_Batch_Job_Status__c
        FROM FS_Financial_Period__c
        WHERE Id = :period.Id][0].FS_Batch_Job_Status__c == FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_ASSIGN,
                'This record should be marked as processing assign');
    }

    @IsTest
    private static void linkNewTransactions_NullPeriodId_ExpectException() {

        try {
            FS_RefreshButtonController.linkNewTransactions(null);
            System.assert(false, 'Expecting exception to be thrown. Validate should fail.');
        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }

    @IsTest
    private static void linkNewTransactions_EmptyStringPeriodId_ExpectException() {

        try {
            FS_RefreshButtonController.linkNewTransactions('');
            System.assert(false, 'Expecting exception to be thrown. Validate should fail.');
        } catch (Exception e) {
            System.debug(LoggingLevel.INFO, 'Pass');
        }
    }


    @IsTest
    private static void getBatchJobInfo_ValidJobIdNoErrors_ExpectNotFailedOrAborted() {
        FS_Financial_Period__c periodToInsert = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert),
                FS_FinancialPeriodUtilsTest.TEST_BATCH_JOB_SIZE);

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status != FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS &&
                    status != FS_FinancialPeriodUtils.SF_BATCH_ABORTED_STATUS);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdNoErrorsWaitForComplete_ExpectComplete() {
        FS_Financial_Period__c periodToInsert = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert),
                FS_FinancialPeriodUtilsTest.TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_NullPeriodId_ExpectFailed() {
        FS_Financial_Period__c periodToInsert = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert),
                FS_FinancialPeriodUtilsTest.TEST_BATCH_JOB_SIZE);

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, null));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS,
                    'This method should have returned failed here.');
            System.assert(false, 'This method should have thrown an exception on a null period id value.');

        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Passed');
        } catch (Exception y) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, y.getMessage());
            System.debug(LoggingLevel.ERROR, y.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_NullJobId_ExpectFailed() {
        FS_Financial_Period__c periodToInsert = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        String jobId = null;

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS,
                    'This method should have returned failed here.');
            System.assert(false, 'This method should have thrown an exception on a null batch id value.');

        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Passed');
        } catch (Exception y) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, y.getMessage());
            System.debug(LoggingLevel.ERROR, y.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdPeriodHasAssignErrorWaitForComplete_ExpectFailed() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), FS_FinancialPeriodUtilsTest.TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            // sanity check at this point the job should have completed successfully and the method should have returned
            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, period.Id));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);
            // ----------------


            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            period.FS_Batch_Job_Error_Message__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            update period;


            response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, period.Id));

            status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS);

            String extendedStatus = FS_FinancialPeriodUtilsTest.getExtendedStatusFieldFromBatchJobInfoMap(response);
            System.assert(extendedStatus == period.FS_Batch_Job_Error_Message__c);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdPeriodHasLockErrorWaitForComplete_ExpectFailed() {
        FS_Financial_Period__c period = FS_FinancialPeriodUtilsTest.createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), FS_FinancialPeriodUtilsTest.TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            // sanity check at this point the job should have completed successfully and the method should have returned
            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, period.Id));

            String status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);
            // ----------------

            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
            period.FS_Batch_Job_Error_Message__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
            update period;


            response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_RefreshButtonController.getBatchJobInfo(jobId, period.Id));

            status = FS_FinancialPeriodUtilsTest.getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS);

            String extendedStatus = FS_FinancialPeriodUtilsTest.getExtendedStatusFieldFromBatchJobInfoMap(response);
            System.assert(extendedStatus == period.FS_Batch_Job_Error_Message__c);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

}