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

global without sharing class FS_AccountingBatchInstallHandler implements InstallHandler,UninstallHandler {
    @TestVisible
    private static final String BATCH_JOB_NAME = 'FS_AccountingBatchesClosingJob';

    global void onInstall(InstallContext context) {

        //Routing rules
        Framework.RoutingRule[] rules = getRoutingRules();
        Framework.Config.push(rules);

        //Schedule batch jobs
        scheduleBatchJobs();

    }
    global void onUninstall(UninstallContext ctx) {
        //Routing rules
        Framework.RoutingRule[] rules = getRoutingRules();
        Framework.Config.clear(rules);

        //abort scheduled jobs
        abortScheduledBatchJobs();

    }

    private static Framework.RoutingRule[] getRoutingRules() {
        //Routing rules
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule receiptRoutingRule = new Framework.RoutingRule();
        receiptRoutingRule.apexClass = FS_AccountingBatchRoutingRule.class.getName();
        receiptRoutingRule.namespace = '';
        receiptRoutingRule.isEnabled = true;
        receiptRoutingRule.sObjectName = 'OrderApi__Receipt__c';
        receiptRoutingRule.executionOrder = 55;

        rules.add(receiptRoutingRule);
        return rules;

    }

    private static void scheduleBatchJobs() {
        String cronExp = '0 0 3 * * ?';
        try {
            System.schedule(BATCH_JOB_NAME, cronExp, new FS_AccountingBatchesClosingJob(null));
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }

    private static void abortScheduledBatchJobs() {
        try {
            CronJobDetail cronJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = :BATCH_JOB_NAME LIMIT 1];
            CronTrigger cronTriggerRecord = [SELECT Id FROM CronTrigger WHERE CronJobDetailId = :cronJobDetail.Id LIMIT 1];
            System.abortJob(cronTriggerRecord.Id);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }
}