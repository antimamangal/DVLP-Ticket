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
@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.AvoidGlobalModifier')
global class FS_Position_CGM_InstallationScripts implements InstallHandler,UninstallHandler {

    global void onInstall(InstallContext context) {

        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.push(regObjs);


        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);

        //Schedule batch jobs
        scheduleBatchJobs();

    }
    global void onUninstall(UninstallContext ctx) {
        //abort scheduled jobs
        abortScheduledBatchJobs();

        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);

        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.clear(regObjs);
    }
    private static Framework.RegisteredObject[] getRegObj() {

        // Registering Objects
        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_Position.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(FS_Position__c.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);

        return regObjs;
    }

    private static Framework.RoutingRule[] getRules() {
        //Routing rules
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule positionRoutingRule = new Framework.RoutingRule();
        positionRoutingRule.apexClass = FS_PositionRoutingRule.class.getName();
        positionRoutingRule.namespace = '';
        positionRoutingRule.isEnabled = true;
        positionRoutingRule.sObjectName = 'FS_Position__c';
        positionRoutingRule.executionOrder = 30;

        Framework.RoutingRule positionCGMRoutingRule = new Framework.RoutingRule();
        positionCGMRoutingRule.apexClass = FS_PositionForCGRoutingRule.class.getName();
        positionCGMRoutingRule.namespace = '';
        positionCGMRoutingRule.isEnabled = true;
        positionCGMRoutingRule.sObjectName = 'FS_Position__c';
        positionCGMRoutingRule.executionOrder = 40;


        Framework.RoutingRule cgmRoutingRule = new Framework.RoutingRule();
        cgmRoutingRule.apexClass = FS_PositionCGMStatusRR.class.getName();
        cgmRoutingRule.namespace = '';
        cgmRoutingRule.isEnabled = true;
        cgmRoutingRule.sObjectName = 'PagesApi__Community_Group_Member__c';
        cgmRoutingRule.executionOrder = 70;


        rules.add(positionRoutingRule);
        rules.add(positionCGMRoutingRule);
        rules.add(cgmRoutingRule);

        return rules;

    }
    private static void scheduleBatchJobs() {
        String cronExp = '0 0 5 * * ?';
        try {
            System.schedule('FS_PositionBatch', cronExp, new FS_PositionBatch());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }
    private static void abortScheduledBatchJobs() {
        try {
            CronJobDetail cronJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_PositionBatch' LIMIT 1];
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