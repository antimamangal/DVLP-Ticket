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
@SuppressWarnings('PMD.AvoidGlobalModifier')
global class FS_Contact_User_Sync_InstallScripts implements InstallHandler,UninstallHandler {
    global void onInstall(InstallContext context) {
        
        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);

        //Schedule batch jobs
        scheduleBatchJobs();
        
    }
    global void onUninstall(UninstallContext ctx) {

        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);

        //abort scheduled jobs
        abortScheduledBatchJobs();
        
    }
    
    private static Framework.RoutingRule[] getRules(){
        
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        
        Framework.RoutingRule contactUserSync = new Framework.RoutingRule();
        contactUserSync.apexClass = FS_ContactsRule.class.getName();
        contactUserSync.namespace = '';
        contactUserSync.isEnabled = true;
        contactUserSync.sObjectName = 'Contact';
        contactUserSync.executionOrder = 25;
        rules.add(contactUserSync);
        return rules;

    }
    private static void scheduleBatchJobs() {
        String chronExp = '0 0 * * * ?';
        try {
            System.schedule('FS_ContactToUserPeriodicSync', chronExp, new FS_ContactToUserPeriodicSync());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }
    private static void abortScheduledBatchJobs() {
        try {
            CronJobDetail cronJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_ContactToUserPeriodicSync' LIMIT 1];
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