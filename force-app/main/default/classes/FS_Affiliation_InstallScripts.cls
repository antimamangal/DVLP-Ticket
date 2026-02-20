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
 * @description This class is used to register/deregister the objects with Fonteva and configure/remove the routingrules in spark admin
 * and schedule/abort the batch jobs
 */
global class FS_Affiliation_InstallScripts implements InstallHandler,UninstallHandler{
    private static final String AFF_JOB_NAME;

    static {
        String jobName = 'FS_Affiliation_Nightly01';

        if(System.Test.isRunningTest()) {
            jobName = jobName + 'T'; // to prevent job is already scheduled conflict
        }

        AFF_JOB_NAME = jobName;
    }

    /**
     * @description This method is used to register the objects with Fonteva and configure the routingrules in spark admin
     * and schedule the batch jobs
     * @param context is InstallContext of variable
     */
    global void onInstall(InstallContext context) {


        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.push(regObjs);

        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);

        //Nightly Jobs
        scheduleNightlyJobs();
        
    }
    /**
     * @description This method is used to deregister the objects with Fonteva and remove the routingrules in spark admin
     * and abort the batch jobs
     * @param ctx is UnInstallContext Type of variable
     */
    global void onUninstall(UninstallContext ctx) {
        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);
        
         
        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.clear(regObjs);

        // Nightly Jobs
        descheduleNightlyJobs();
        
    }
    /**
     * @description This method is used to cnfigure the routing rules in spark admin
     * @return Configured Routing rules
     */
    private static Framework.RoutingRule[] getRules(){
        
        // Routing Rules
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        
        Framework.RoutingRule affiliationsAccountRoutingRule= new Framework.RoutingRule();
        affiliationsAccountRoutingRule.apexClass = FS_AffiliationsAccountRoutingRule.class.getName();
        affiliationsAccountRoutingRule.namespace = ' ';
        affiliationsAccountRoutingRule.isEnabled = true;
        affiliationsAccountRoutingRule.sObjectName = 'Account';
        affiliationsAccountRoutingRule.executionOrder = 45;
        rules.add(affiliationsAccountRoutingRule);
        
        Framework.RoutingRule affiliationsContactRoutingRule= new Framework.RoutingRule();
        affiliationsContactRoutingRule.apexClass = FS_AffiliationsContactRoutingRule.class.getName();
        affiliationsContactRoutingRule.namespace = ' ';
        affiliationsContactRoutingRule.isEnabled = true;
        affiliationsContactRoutingRule.sObjectName = 'Contact';
        affiliationsContactRoutingRule.executionOrder = 25;
        rules.add(affiliationsContactRoutingRule);
        
        Framework.RoutingRule affiliationsRoutingRule= new Framework.RoutingRule();
        affiliationsRoutingRule.apexClass = FS_AffiliationsRoutingRule.class.getName();
        affiliationsRoutingRule.namespace = ' ';
        affiliationsRoutingRule.isEnabled = true;
        affiliationsRoutingRule.sObjectName = 'FS_Affiliation__c';
        affiliationsRoutingRule.executionOrder = 25;
        rules.add(affiliationsRoutingRule);
        return rules;
        
    }
    /**
     * @description This method is used to register the objects with fonteva
     * @return Registered Objects with Fonteva
     */
    private static Framework.RegisteredObject[] getRegObj(){
        
        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_Affiliations.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(FS_Affiliation__c.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);
        return regObjs;
    }

    /**
     * @description Schedules the job to run at 1AM every night
     */
    private static void scheduleNightlyJobs() {
        String runNightlyAt1AMExp = '0 0 1 * * ? *';
        System.schedule(AFF_JOB_NAME, runNightlyAt1AMExp, new FS_AffiliationsBatch());
    }

    /**
     * @description Deschedules the job to every night
     */
    private static void descheduleNightlyJobs() {
        List<CronTrigger> matchingJobs = [SELECT Id,CronJobDetail.Name FROM CronTrigger
                            WHERE CronJobDetail.Name = :AFF_JOB_NAME];

        if(matchingJobs.size() > 0) {
            System.abortJob(matchingJobs[0].Id);
        }
    }
}