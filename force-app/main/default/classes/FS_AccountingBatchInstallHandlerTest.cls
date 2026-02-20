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
public without sharing class FS_AccountingBatchInstallHandlerTest {

    @IsTest
    private static void installHandler_ExpectScheduledJob() {
        FS_AccountingBatchInstallHandler installHandler = new FS_AccountingBatchInstallHandler();

        installHandler.onInstall(null);
        
        System.assert([SELECT Id FROM CronJobDetail WHERE Name = :FS_AccountingBatchInstallHandler.BATCH_JOB_NAME].size() >= 1);
    }

    @IsTest
    private static void uninstallHandler_ExpectScheduledJob() {
        FS_AccountingBatchInstallHandler installHandler = new FS_AccountingBatchInstallHandler();
        installHandler.onInstall(null);
        Integer installSize = [SELECT Id FROM CronJobDetail WHERE Name = :FS_AccountingBatchInstallHandler.BATCH_JOB_NAME].size();

        System.assert(installSize >= 1);

        installHandler.onUninstall(null);

        System.assert([SELECT Id FROM CronJobDetail WHERE Name = :FS_AccountingBatchInstallHandler.BATCH_JOB_NAME].size()
                == installSize - 1);
    }
}