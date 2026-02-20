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

public without sharing class FS_FPValidateAndLockBatch implements Database.Batchable<SObject>, Database.Stateful {

    private final FS_Financial_Period__c period;

    private Decimal totalDebits;
    private Decimal totalCredits;
    private Boolean errorOccurred = false;

    private String firstErrorMessage;

    private static final String INVALID_MODE_ERROR_MESSAGE = 'Invalid mode selected';

    public enum BATCH_MODE {
        VALIDATE,
        LOCK
    }

    BATCH_MODE mode;

    public FS_FPValidateAndLockBatch(FS_Financial_Period__c financialPeriod, BATCH_MODE mode) {
        this.period = financialPeriod;
        this.mode = mode;

        totalDebits = 0;
        totalCredits = 0;

        // lock for processing. Status will only be changed if an error has occurred or
        // if the lock is successful. Status does not change if validation is successful
        // the assumption is the lock will run immediately after.
        period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_LOCK;
        period.FS_Batch_Job_Error_Message__c = null;
        update period;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {

        Id financialPeriodId = period.Id;

        String query = 'SELECT ' +
                'Id, ' +
                'OrderApi__Transaction__c, ' +
                'OrderApi__Debit__c, ' +
                'OrderApi__Credit__c, ' +
                'OrderApi__Date__c ' +
                'FROM OrderApi__Transaction_Line__c ' +
                'WHERE FS_Financial_Period__c = :financialPeriodId';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {

        // check if an error as occurred previously in an earlier execution context and stop processing
        if (errorOccurred) {
            period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
            update period;

            System.abortJob(bc.getJobId());
        }


        if (mode == BATCH_MODE.VALIDATE) {
            processValidate((List<OrderApi__Transaction_Line__c>) scope);
        } else if (mode == BATCH_MODE.LOCK) {
            processLock((List<OrderApi__Transaction_Line__c>) scope);
        } else {

            if(!errorOccurred) {
                firstErrorMessage = INVALID_MODE_ERROR_MESSAGE;
            }

            errorOccurred = true;
            throw new FS_FPValidateAndLockBatchException(INVALID_MODE_ERROR_MESSAGE);
        }
    }

    public void finish(Database.BatchableContext param1) {
        if (mode == BATCH_MODE.VALIDATE) {
            if (!isValid()) {
                period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
                period.FS_Batch_Job_Error_Message__c = 'The sum the of debits: ' + totalDebits + ', does not equal' +
                        ' the sum of the credits: ' + totalCredits;
                update period;
            }
        } else if (mode == BATCH_MODE.LOCK) {
            if(errorOccurred) {
                period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR;
                period.FS_Batch_Job_Error_Message__c = firstErrorMessage;
            } else {
                period.FS_Batch_Job_Status__c = FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_COMPLETE;
                period.FS_Status__c = FS_FinancialPeriodUtils.PERIOD_CLOSED_STATUS;
                period.FS_Batch_Job_Error_Message__c = null;
            }
            update period;
        } else {
            throw new FS_FPValidateAndLockBatchException(INVALID_MODE_ERROR_MESSAGE);
        }
    }

    private Boolean isValid() {
        return (totalDebits == totalCredits) && !errorOccurred;
    }

    private void processValidate(List<OrderApi__Transaction_Line__c> scope) {
        for (OrderApi__Transaction_Line__c currLine : scope) {
            totalDebits += currLine.OrderApi__Debit__c == null ? 0 : currLine.OrderApi__Debit__c;
            totalCredits += currLine.OrderApi__Credit__c == null ? 0 : currLine.OrderApi__Credit__c;
        }
    }

    private void processLock(List<OrderApi__Transaction_Line__c> scope) {

        try {

            Set<Id> transactionsIdsToLock = new Set<Id>();


            for (OrderApi__Transaction_Line__c currLine : scope) {
                transactionsIdsToLock.add(currLine.OrderApi__Transaction__c);
            }

            // to prevent issues with transactions lines that were in a different batch.
            Map<Id, OrderApi__Transaction__c> transactionMap = new Map<Id, OrderApi__Transaction__c>(
            [SELECT Id
                FROM OrderApi__Transaction__c
                WHERE Id IN :transactionsIdsToLock AND FS_Lock__c = FALSE]
            );

            List<OrderApi__Transaction__c> transactionsToLock = new List<OrderApi__Transaction__c>();

            for (Id currTransactionId : new List<Id>(transactionMap.keySet())) {
                transactionsToLock.add(new OrderApi__Transaction__c(Id = currTransactionId, FS_Lock__c = true));
            }

            update transactionsToLock;

        } catch (Exception e) {
            errorOccurred = true;
            firstErrorMessage = e.getMessage();
            throw e;
        }
    }

    public class FS_FPValidateAndLockBatchException extends Exception {
    }
}