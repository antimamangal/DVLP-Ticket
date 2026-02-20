@IsTest
private without sharing class FS_FPLockControllerTest {
    @TestSetup
    private static void makeData(){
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

        OrderApi__Transaction_Line__c tl_test = new OrderApi__Transaction_Line__c(
            OrderApi__Transaction__c = t_test.Id
        );
        insert tl_test;
    }

    @IsTest
    private static void hasRemainingTransactionLinesThatShouldBeInPeriod_ExistingRecord() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            FS_Start_Date__c = Date.newInstance(2021, 2, 1), 
            FS_End_Date__c = Date.newInstance(2021, 2, 28)
        );
        Boolean isRecordExist = FS_FPLockController.hasRemainingTransactionLinesThatShouldBeInPeriod(fp_test);
        System.assertEquals(true, isRecordExist);
    }

    @IsTest
    private static void hasRemainingTransactionLinesThatShouldBeInPeriod_NoExistingRecord() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            FS_Start_Date__c = Date.newInstance(2021, 2, 16), 
            FS_End_Date__c = Date.newInstance(2021, 2, 25)
        );
        Boolean isRecordExist = FS_FPLockController.hasRemainingTransactionLinesThatShouldBeInPeriod(fp_test);
        System.assertEquals(false, isRecordExist);
    }


    @IsTest
    private static void hasOutOfPeriodTransactions_NoTransactionsTiedToPeriod_ExpectFalse() {
        FS_Financial_Period__c financialPeriod = new FS_Financial_Period__c(
            FS_Start_Date__c = Date.newInstance(2021, 2, 16), 
            FS_End_Date__c = Date.newInstance(2021, 2, 25)
        );
        insert financialPeriod;

        Boolean isRecordExist = FS_FPLockController.hasOutOfPeriodTransactions(financialPeriod);
        System.assertEquals(false, isRecordExist);
    }

    @IsTest
    private static void hasOutOfPeriodTransactions_ValidAndInvalidTransTiedToPeriod_ExpectTrue() {

        FS_Financial_Period__c financialPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.newInstance(2021, 2, 1),
                FS_End_Date__c = Date.newInstance(2021, 2, 28)
        );
        insert financialPeriod;


        List<OrderApi__Transaction__c> parentTransactions = new List<OrderApi__Transaction__c> {
                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2021, 2, 1)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2020, 2, 10)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2020, 2, 18)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2021, 2, 22)
                )
        };

        insert parentTransactions;

        List<OrderApi__Transaction_Line__c> transactionLines = new List<OrderApi__Transaction_Line__c>();

        for (Integer parentIndex = 0; parentIndex < parentTransactions.size(); parentIndex++) {
            // generate a different number of transactions for each parent transaction
            for (Integer i = 0; i < 4 * parentIndex; i++) {

                transactionLines.add(new OrderApi__Transaction_Line__c(
                        OrderApi__Transaction__c = parentTransactions[parentIndex].Id,
                        OrderApi__Debit__c = Math.mod(i, 2) * i,
                        OrderApi__Credit__c = Math.mod(i + 1, 2) * i,
                        FS_Financial_Period__c = financialPeriod.Id
                ));
            }
        }

        insert transactionLines;

        Boolean isRecordExist = FS_FPLockController.hasOutOfPeriodTransactions(financialPeriod);
        System.assert(isRecordExist == true, 'There should be an out of date period here.');
    }


    @IsTest
    private static void hasOutOfPeriodTransactions_OutOfPeriodTransTiedToPeriod_ExpectTrue() {
        FS_Financial_Period__c financialPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.newInstance(2021, 2, 1),
                FS_End_Date__c = Date.newInstance(2021, 2, 25)
        );

        insert financialPeriod;

        OrderApi__Transaction__c parentTransaction = new OrderApi__Transaction__c(
                OrderApi__Date__c = Date.newInstance(2021, 1, 31)
        );
        insert parentTransaction;

        List<OrderApi__Transaction_Line__c> linesToInsert = new List<OrderApi__Transaction_Line__c>();

        for (Integer i = 0; i < 4; i++ ) {
            linesToInsert.add(new OrderApi__Transaction_Line__c(
                    OrderApi__Transaction__c = parentTransaction.Id,
                    OrderApi__Debit__c = Math.mod(i, 2) * i ,
                    OrderApi__Credit__c =Math.mod(i + 1, 2) * i,
                    FS_Financial_Period__c = financialPeriod.Id));
        }

        insert linesToInsert;

        Boolean isRecordExist = FS_FPLockController.hasOutOfPeriodTransactions(financialPeriod);
        System.assert(isRecordExist == true, 'There should be an out of date period here.');
    }

    @IsTest
    private static void hasOutOfPeriodTransactions_ValidTransactionsTied_ExpectFalse() {
        FS_Financial_Period__c financialPeriod = new FS_Financial_Period__c(
                FS_Start_Date__c = Date.newInstance(2022, 2, 2),
                FS_End_Date__c = Date.newInstance(2022, 2, 25)
        );

        insert financialPeriod;

        List<OrderApi__Transaction__c> parentTransaction = new List<OrderApi__Transaction__c> {
                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2021, 2, 2)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2020, 2, 10)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2020, 2, 18)
                ),

                new OrderApi__Transaction__c(
                        OrderApi__Date__c = Date.newInstance(2020, 2, 25)
                )
        };

        insert parentTransaction;

        List<OrderApi__Transaction_Line__c> transactionLines = new List<OrderApi__Transaction_Line__c>();

        for (Integer parentIndex = 0; parentIndex < parentTransaction.size(); parentIndex++) {
            // generate a different number of transactions for each parent transaction
            for (Integer i = 0; i < 4 * parentIndex; i++) {

                transactionLines.add(new OrderApi__Transaction_Line__c(
                        OrderApi__Transaction__c = parentTransaction[parentIndex].Id,
                        OrderApi__Debit__c = Math.mod(i, 2) * i,
                        OrderApi__Credit__c = Math.mod(i + 1, 2) * i,
                        FS_Financial_Period__c = financialPeriod.Id
                ));
            }
        }

        insert transactionLines;


        Boolean isRecordExist = FS_FPLockController.hasOutOfPeriodTransactions(financialPeriod);

        System.assertEquals(false, isRecordExist);
    }


    @IsTest
    private static void validateTransactionLines_realTimeValidationsOrException_False() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            FS_Start_Date__c = Date.newInstance(2021, 2, 16)
        );
        insert fp_test;
        String errorMessage = '';
        try {
            FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
    
        System.assertEquals(FS_FinancialPeriodUtils.INVALID_DATA_FIELD, errorMessage);
    }


    @IsTest
    private static void validateTransactionLines_ClosedStatusError() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Feb 2022',
            FS_Start_Date__c = Date.newInstance(2022, 2, 1), 
            FS_End_Date__c = Date.newInstance(2022, 2, 28),
            FS_Status__c = 'Closed'
        );
        insert fp_test;
        String errorMessage = '';
        try {
            FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        System.assertEquals(FS_FinancialPeriodUtils.CLOSED_PERIOD, errorMessage);
    }

    @IsTest
    private static void validateTransactionLines_ProcessingAssignStatusError() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Feb 2022',
            FS_Start_Date__c = Date.newInstance(2022, 2, 1), 
            FS_End_Date__c = Date.newInstance(2022, 2, 28),
            FS_Batch_Job_Status__c = 'Processing Assign'
        );
        insert fp_test;
        String errorMessage = '';
        try {
            FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        System.assertEquals(FS_FinancialPeriodUtils.TRANSACTION_BEING_ASSIGNED, errorMessage);
    }

    @IsTest
    private static void validateTransactionLines_ProcessingLockStatusError() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Feb 2022',
            FS_Start_Date__c = Date.newInstance(2022, 2, 1), 
            FS_End_Date__c = Date.newInstance(2022, 2, 28),
            FS_Batch_Job_Status__c = 'Processing Lock'
        );
        insert fp_test;
        String errorMessage = '';
        try {
            FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        System.assertEquals(FS_FinancialPeriodUtils.LOCKED_BATCH, errorMessage);
    }


    @IsTest
    private static void validateTransactionLines_hasRemainingTransactionLinesThatShouldBeInPeriod_validationError() {
        FS_Financial_Period__c fp_test = [SELECT Id FROM FS_Financial_Period__c WHERE Name = 'Apr 2021' LIMIT 1];
        String errorMessage = '';
        try {
            FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        System.assertEquals(FS_FinancialPeriodUtils.UNMATCHED_TRANSACTION_LINES_MEET_CRITERIA, errorMessage);
    }

    @IsTest
    private static void validateTransactionLines_Success() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Feb 2022',
            FS_Start_Date__c = Date.newInstance(2022, 2, 1), 
            FS_End_Date__c = Date.newInstance(2022, 2, 28)
        );
        insert fp_test;
        String errorMessage = '';
        String jobId = '';
        try {
            jobId = FS_FPLockController.validateTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        System.assertEquals(true, String.isBlank(errorMessage));
        System.assertEquals(false, String.isBlank(jobId));
    }

    @IsTest
    private static void lockTransactionLines_Success() {
        FS_Financial_Period__c fp_test = new FS_Financial_Period__c(
            Name = 'Feb 2022',
            FS_Start_Date__c = Date.newInstance(2022, 2, 1), 
            FS_End_Date__c = Date.newInstance(2022, 2, 28)
        );
        insert fp_test;
        String errorMessage = '';
        String jobId = '';
        Test.startTest();
        try {
            jobId = FS_FPLockController.lockTransactionLines(fp_test.Id);
        } catch (Exception e) {
            errorMessage = e.getMessage();
        }
        String jobResult = FS_FPLockController.getBatchJobInfo(jobId, fp_test.Id);
        Test.stopTest();
        Map<String,Object> resultMap = (Map<String,Object>)JSON.deserializeUntyped(jobResult);
        System.assertEquals(true, String.isBlank(errorMessage));
        System.assertEquals(false, String.isBlank(jobId));
        System.assertEquals('Queued', resultMap.get('Status'));
        System.assertEquals(0, resultMap.get('NumberOfErrors'));
    }
    
    
}