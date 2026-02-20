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

/**
 * @description Install Script for Accelerator
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
global class FS_FontevaCGToChatterSync_InstallScripts implements InstallHandler, UninstallHandler {
    /**
     * @description Method for installation
     * @param context InstallContext interface
     */
    global void onInstall(InstallContext context) {
        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);
        //ScheduleBatchJobs
        scheduleBatchJobs();
    }

    /**
     * @description Method for uninstallation
     * @param ctx UninstallContext interface
     */
    global void onUninstall(UninstallContext ctx) {
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);
        //abortExistingScheduledJobs
        abortScheduledBatchJobs();
    }

    private static Framework.RoutingRule[] getRules() {
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule cgToChatterSync = new Framework.RoutingRule();
        cgToChatterSync.apexClass = FS_UpdateChatterGroupMemberRoutingRule.class.getName();
        cgToChatterSync.namespace = '';
        cgToChatterSync.isEnabled = true;
        cgToChatterSync.sObjectName = 'PagesApi__Community_Group_Member__c';
        cgToChatterSync.executionOrder = 55;
        rules.add(cgToChatterSync);
        return rules;
    }

    private static void scheduleBatchJobs() {
        String cronExp = '0 0 * * * ?';
        try {
            System.schedule('FS Chatter Group Member Sync', cronExp, new FS_UpdateChatterGroupMemberBatchClass());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }

    private static void abortScheduledBatchJobs() {
        try {
            CronTrigger cronTriggerRecord = [SELECT Id FROM CronTrigger WHERE (CronJobDetailId = : [SELECT Id FROM CronJobDetail WHERE Name = 'FS Chatter Group Member Sync' LIMIT 1]) LIMIT 1];
            System.abortJob(cronTriggerRecord.Id);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }
}