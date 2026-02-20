@IsTest
private with sharing class FS_FPValidateAndLockBatchTest {
    @TestSetup
    private static void setup() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Apr 2021',
            FS_Start_Date__c = Date.newInstance(2021, 2, 1), 
            FS_End_Date__c = Date.newInstance(2021, 2, 28)
        );
        insert fp_test;

        OrderApi__Transaction__c t_test = new OrderApi__Transaction__c(
            OrderApi__Date__c = Date.newInstance(2021, 2, 15)
        );
        insert t_test;

        List<OrderApi__Transaction_Line__c> transactionLineList = new List<OrderApi__Transaction_Line__c>();
        for(Integer i = 0; i < 10; i++) {
            transactionLineList.add(
                new OrderApi__Transaction_Line__c(
                    OrderApi__Transaction__c = t_test.Id,
                    FS_Financial_Period__c = fp_test.Id,
                    OrderApi__Debit__c = i+1,
                    OrderApi__Credit__c = i+1
                )
            );
        }
        
        insert transactionLineList;
    }
    @IsTest 
    private static void validateAndLockBatch_processLock_Success_BATCH_MODE_LOCK() {
        OrderApi__Transaction__c transactionBefore = [SELECT Id, FS_Lock__c FROM OrderApi__Transaction__c LIMIT 1];
        System.assertEquals(false,transactionBefore.FS_Lock__c);
        FS_Financial_Period__c period = [SELECT Id FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        Test.startTest();
        FS_FPValidateAndLockBatch lockBatch = new FS_FPValidateAndLockBatch(period,
            FS_FPValidateAndLockBatch.BATCH_MODE.LOCK); 
        
        
        Id batchId = Database.executeBatch(lockBatch, 10);
        Test.stopTest();
        // after the testing stops, assert records were updated properly
        OrderApi__Transaction__c transactionAfter = [SELECT Id, FS_Lock__c FROM OrderApi__Transaction__c WHERE Id =: transactionBefore.Id LIMIT 1];
        FS_Financial_Period__c periodAfter = [SELECT Id, FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c FROM FS_Financial_Period__c WHERE Id =: period.Id];

        System.assertEquals(true,transactionAfter.FS_Lock__c);
        System.assertEquals(FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_COMPLETE, periodAfter.FS_Batch_Job_Status__c);
        System.assertEquals(true, String.isBlank(periodAfter.FS_Batch_Job_Error_Message__c));
    }


    @IsTest 
    private static void validateAndLockBatch_processValidate_Error_BATCH_MODE_VALIDATE() {
        FS_Financial_Period__c period = [SELECT Id FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        OrderApi__Transaction__c transaction_t = [SELECT Id FROM OrderApi__Transaction__c LIMIT 1];
        insert new OrderApi__Transaction_Line__c(
            OrderApi__Transaction__c = transaction_t.Id,
            FS_Financial_Period__c = period.Id,
            OrderApi__Debit__c = 5,
            OrderApi__Credit__c = 6
        );
        Test.startTest();
        FS_FPValidateAndLockBatch validateBatch = new FS_FPValidateAndLockBatch(period,
            FS_FPValidateAndLockBatch.BATCH_MODE.VALIDATE); 
        
        
        Id batchId = Database.executeBatch(validateBatch, 11);
        Test.stopTest();
        // after the testing stops, assert records were updated properly
        FS_Financial_Period__c periodAfter = [SELECT Id, FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c FROM FS_Financial_Period__c WHERE Id =: period.Id];

        System.assertEquals(FS_FinancialPeriodUtils.BATCH_STATUS_LOCK_ERROR, periodAfter.FS_Batch_Job_Status__c);
        System.assertEquals(true, periodAfter.FS_Batch_Job_Error_Message__c.contains('does not equal'));
    }


    @IsTest 
    private static void validateAndLockBatch_processValidate_Success_BATCH_MODE_VALIDATE() {
        FS_Financial_Period__c period = [SELECT Id FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        OrderApi__Transaction__c transaction_t = [SELECT Id FROM OrderApi__Transaction__c LIMIT 1];
        
        Test.startTest();
        FS_FPValidateAndLockBatch validateBatch = new FS_FPValidateAndLockBatch(period,
            FS_FPValidateAndLockBatch.BATCH_MODE.VALIDATE); 
        
        
        Id batchId = Database.executeBatch(validateBatch, 11);
        Test.stopTest();
        // after the testing stops, assert records were updated properly
        FS_Financial_Period__c periodAfter = [SELECT Id, FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c FROM FS_Financial_Period__c WHERE Id =: period.Id];

        System.assertEquals(FS_FinancialPeriodUtils.BATCH_STATUS_PROCESSING_LOCK, periodAfter.FS_Batch_Job_Status__c);
        System.assertEquals(true,String.isBlank(periodAfter.FS_Batch_Job_Error_Message__c));
    }
}