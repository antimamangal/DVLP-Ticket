@IsTest
private with sharing class FS_LinkToFinancialPeriodBatchTest {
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
                    OrderApi__Debit__c = i+1,
                    OrderApi__Credit__c = i+1
                )
            );
        }
        
        insert transactionLineList;
    }

    @IsTest
    private static void linkToFinancialPeriodBatch_Success() {
        FS_Financial_Period__c period = [SELECT Id, FS_Start_Date__c, FS_End_Date__c FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        System.assertEquals(0, [SELECT Id FROM OrderApi__Transaction_Line__c WHERE FS_Financial_Period__c =: period.Id].size());
        Test.startTest();
        String jobId = Database.executeBatch(new FS_LinkToFinancialPeriodBatch(period), 10);
        Test.stopTest();
        FS_Financial_Period__c periodAfterUpdate = [SELECT Id, FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        System.assertEquals(10, [SELECT Id FROM OrderApi__Transaction_Line__c WHERE FS_Financial_Period__c =: period.Id].size());
        System.assertEquals(FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_COMPLETE, periodAfterUpdate.FS_Batch_Job_Status__c);
        System.assertEquals(true, String.isBlank(periodAfterUpdate.FS_Batch_Job_Error_Message__c));
    }

    @IsTest
    private static void linkToFinancialPeriodBatch_Error() {
        FS_Financial_Period__c period = [SELECT Id, FS_Start_Date__c, FS_End_Date__c FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        System.assertEquals(0, [SELECT Id FROM OrderApi__Transaction_Line__c WHERE FS_Financial_Period__c =: period.Id].size());
        Test.startTest();
        FS_LinkToFinancialPeriodBatch batchJob = new FS_LinkToFinancialPeriodBatch(period);
        batchJob.errorOccurred = true;
        String jobId = Database.executeBatch(batchJob, 10);
        Test.stopTest();
        FS_Financial_Period__c periodAfterUpdate = [SELECT Id, FS_Batch_Job_Status__c, FS_Batch_Job_Error_Message__c FROM FS_Financial_Period__c WHERE Name = 'Apr 2021'];
        System.assertEquals(FS_FinancialPeriodUtils.BATCH_STATUS_ASSIGN_ERROR, periodAfterUpdate.FS_Batch_Job_Status__c);
        System.assertEquals(true, String.isBlank(periodAfterUpdate.FS_Batch_Job_Error_Message__c));
    }
}