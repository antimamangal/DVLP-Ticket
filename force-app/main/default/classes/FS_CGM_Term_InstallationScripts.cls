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
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global class FS_CGM_Term_InstallationScripts implements InstallHandler,UninstallHandler {
    private static Boolean routingRulesEnabled = true;

    public static void disableRoutingRules() {
        routingRulesEnabled = false;
    }

    public static void enableRoutingRules() {
        routingRulesEnabled = false;
    }

    public static Boolean areRoutingRulesEnabled() {
        return routingRulesEnabled;
    }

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
        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);

        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.clear(regObjs);

        //abort scheduled jobs
        abortScheduledBatchJobs();

    }
    private static Framework.RegisteredObject[] getRegObj() {

        // Registering Objects
        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_Community_Group_Member_Terms.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(FS_Community_Group_Member_Term__c.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);

        return regObjs;
    }

    private static Framework.RoutingRule[] getRules() {
        //Routing rules
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule cgmt = new Framework.RoutingRule();
        cgmt.apexClass = FS_TermRoutingRule.class.getName();
        cgmt.namespace = '';
        cgmt.isEnabled = true;
        cgmt.sObjectName = 'OrderApi__Renewal__c';
        cgmt.executionOrder = 20;

        Framework.RoutingRule cgmtRoutingRule = new Framework.RoutingRule();
        cgmtRoutingRule.apexClass = FS_CommunityMemberTermRoutingRule.class.getName();
        cgmtRoutingRule.namespace = '';
        cgmtRoutingRule.isEnabled = true;
        cgmtRoutingRule.sObjectName = 'FS_Community_Group_Member_Term__c';
        cgmtRoutingRule.executionOrder = 50;

        Framework.RoutingRule cgmRoutingRule = new Framework.RoutingRule();
        cgmRoutingRule.apexClass = FS_CommunityGroupMemberRRule.class.getName();
        cgmRoutingRule.namespace = '';
        cgmRoutingRule.isEnabled = true;
        cgmRoutingRule.sObjectName = 'PagesApi__Community_Group_Member__c';
        cgmRoutingRule.executionOrder = 50;

        Framework.RoutingRule salesOrderRoutingRule = new Framework.RoutingRule();
        salesOrderRoutingRule.apexClass = FS_SalesOrderRoutingRule.class.getName();
        salesOrderRoutingRule.namespace = '';
        salesOrderRoutingRule.isEnabled = true;
        salesOrderRoutingRule.sObjectName = 'OrderApi__Sales_Order__c';
        salesOrderRoutingRule.executionOrder = 35;


        rules.add(cgmt);
        rules.add(cgmtRoutingRule);
        rules.add(cgmRoutingRule);
        rules.add(salesOrderRoutingRule);
        return rules;

    }
    private static void scheduleBatchJobs() {
        String cronExp = '0 0 0 * * ?';
        try {
            System.schedule('FS_CommunityGroupMembersBatch', cronExp, new FS_CommunityGroupMembersBatch());
        } catch (AsyncException asyncException) {
            System.debug(LoggingLevel.WARN, asyncException.getStackTraceString());
            System.debug(LoggingLevel.WARN, asyncException.getLineNumber());
            System.debug(LoggingLevel.WARN, asyncException.getMessage());
            System.debug(LoggingLevel.WARN, asyncException.getCause());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
        }
    }
    private static void abortScheduledBatchJobs() {
        try {
            CronJobDetail cronJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_CommunityGroupMembersBatch' LIMIT 1];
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