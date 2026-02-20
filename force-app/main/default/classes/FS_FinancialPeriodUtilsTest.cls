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
public with sharing class FS_FinancialPeriodUtilsTest {

    @TestVisible
    private static final Integer TEST_BATCH_JOB_SIZE = 200;

    @IsTest
    private static void validateStartAndEndDate_ValidStartAndEndDate_ExpectPass() {
        FS_Financial_Period__c validPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(-1),
                FS_End_Date__c = Date.today().addDays(1));

        System.assert(FS_FinancialPeriodUtils.validateStartAndEndDate(validPeriod), 'This date is valid');


        validPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today(),
                FS_End_Date__c = Date.today());
        System.assert(FS_FinancialPeriodUtils.validateStartAndEndDate(validPeriod), 'This date is valid');

        validPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(-10),
                FS_End_Date__c = Date.today().addDays(-5));
        System.assert(FS_FinancialPeriodUtils.validateStartAndEndDate(validPeriod), 'This date is valid');
    }

    @IsTest
    private static void validateStartAndEndDate_NullPeriod_ExpectFail() {
        FS_Financial_Period__c nullPeriod = null;

        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(nullPeriod),
                'This method should return false for null periods.');
    }

    @IsTest
    private static void validateStartAndEndDate_InvalidEndDate_ExpectFail() {
        FS_Financial_Period__c invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(-1),
                FS_End_Date__c = null);

        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The end date is null. This method should return false');


        invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today(),
                FS_End_Date__c = Date.today().addDays(-1));
        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The end date is less than the start date. This method should return false');

        invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(-1),
                FS_End_Date__c = Date.today().addDays(-10));
        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The end date is less than the start date. This method should be false');
    }

    @IsTest
    private static void validateStartAndEndDate_InvalidStartDate_ExpectFail() {
        FS_Financial_Period__c invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = null,
                FS_End_Date__c = Date.today().addDays(1));

        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The start date is null. Expect false.');


        invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(10),
                FS_End_Date__c = Date.today());
        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The Start Date is after the end date. Expect false.');

        invalidPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today().addDays(-5),
                FS_End_Date__c = Date.today().addDays(-10));
        System.assert(!FS_FinancialPeriodUtils.validateStartAndEndDate(invalidPeriod),
                'The Start Date is after the end date. Expect false.');
    }

    @IsTest
    private static void getFinancialPeriodFromRecordId_HasValidId_ReturnPeriod() {
        FS_Financial_Period__c periodToInsert = createAndInsertValidPeriod();

        FS_Financial_Period__c retrievedPeriod =
                FS_FinancialPeriodUtils.getFinancialPeriodFromRecordId(periodToInsert.Id);

        System.assert(periodToInsert.Id == retrievedPeriod.Id,
                'The retrieved period is not the same as the inserted period');
    }

    @IsTest
    private static void getFinancialPeriodFromRecordId_HasInvalidId_ReturnPeriod() {

        FS_Financial_Period__c periodToInsert = createValidPeriod();

        try {

            FS_Financial_Period__c retrievedPeriod =
                    FS_FinancialPeriodUtils.getFinancialPeriodFromRecordId(periodToInsert.Id);

            System.assert(false,
                    'You should not get here. An exceptions should have been thrown');

        } catch (AuraHandledException e) {
            System.debug(LoggingLevel.INFO, 'Passed');
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdNoErrors_ExpectNotFailedOrAborted() {
        FS_Financial_Period__c periodToInsert = createAndInsertValidPeriod();

        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert), TEST_BATCH_JOB_SIZE);

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status != FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS &&
                    status != FS_FinancialPeriodUtils.SF_BATCH_ABORTED_STATUS);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_NullJobId_ExpectFailed() {
        FS_Financial_Period__c periodToInsert = createAndInsertValidPeriod();

        String jobId = null;

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = getStatusFieldFromBatchJobInfoMap(response);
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
    private static void getBatchJobInfo_NullPeriodId_ExpectFailed() {
        FS_Financial_Period__c periodToInsert = createAndInsertValidPeriod();

        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert), TEST_BATCH_JOB_SIZE);

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, null));

            String status = getStatusFieldFromBatchJobInfoMap(response);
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
    private static void getBatchJobInfo_ValidJobIdNoErrorsWaitForComplete_ExpectComplete() {
        FS_Financial_Period__c periodToInsert = createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(periodToInsert), TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, periodToInsert.Id));

            String status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdPeriodHasAssignErrorWaitForComplete_ExpectFailed() {
        FS_Financial_Period__c period = createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            // sanity check at this point the job should have completed successfully and the method should have returned
            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, period.Id));

            String status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);
            // ----------------


            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            period.FS_Batch_Job_Error_Message__c = FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR;
            update period;


            response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, period.Id));

            status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS);

            String extendedStatus = getExtendedStatusFieldFromBatchJobInfoMap(response);
            System.assert(extendedStatus == period.FS_Batch_Job_Error_Message__c);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @IsTest
    private static void getBatchJobInfo_ValidJobIdPeriodHasLockErrorWaitForComplete_ExpectFailed() {
        FS_Financial_Period__c period = createAndInsertValidPeriod();

        Test.startTest();
        // we just need to run a batch job here. It doesnt matter which one
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), TEST_BATCH_JOB_SIZE);
        Test.stopTest();

        try {

            // sanity check at this point the job should have completed successfully and the method should have returned
            Map<String, Object> response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, period.Id));

            String status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_COMPLETED_STATUS);
            // ----------------

            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
            period.FS_Batch_Job_Error_Message__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
            update period;


            response = (Map<String, Object>)
                    JSON.deserializeUntyped(FS_FinancialPeriodUtils.getBatchJobInfo(jobId, period.Id));

            status = getStatusFieldFromBatchJobInfoMap(response);
            System.assert(status == FS_FinancialPeriodUtils.SF_BATCH_FAILED_STATUS);

            String extendedStatus = getExtendedStatusFieldFromBatchJobInfoMap(response);
            System.assert(extendedStatus == period.FS_Batch_Job_Error_Message__c);

        } catch (Exception e) {
            System.assert(false, 'Did not expect an exception here.');
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
    }

    @TestVisible
    private static String getStatusFieldFromBatchJobInfoMap(Map<String, Object> batchJobInfo) {
        return (String) batchJobInfo.get(FS_FinancialPeriodUtils.ASYNC_APEX_JOB_STATUS_FIELD);
    }

    @TestVisible
    private static String getExtendedStatusFieldFromBatchJobInfoMap(Map<String, Object> batchJobInfo) {
        return (String) batchJobInfo.get(FS_FinancialPeriodUtils.ASYNC_APEX_JOB_EXTENDED_STATUS_FIELD);
    }

    @TestVisible
    private static FS_Financial_Period__c createValidPeriod() {
        return new FS_Financial_Period__c(
                FS_Start_Date__c = Date.today(),
                FS_End_Date__c = Date.today().addDays(30),
                FS_Status__c = FS_FinancialPeriodUtils.PERIOD_OPEN_STATUS
        );
    }

    @TestVisible
    private static FS_Financial_Period__c createAndInsertValidPeriod() {
        FS_Financial_Period__c period = createValidPeriod();
        insert period;
        return period;
    }
}