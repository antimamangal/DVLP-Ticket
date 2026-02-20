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
@SuppressWarnings('PMD.ApexDoc')
global class FS_OppInstallScripts implements InstallHandler,UninstallHandler {

    global void onInstall(InstallContext context) {

        // Registering Objects
        Framework.RegisteredObject[] regObjs = getRegObj();
        Framework.Config.push(regObjs);


        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);

    }
    global void onUninstall(UninstallContext ctx) {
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
        regObj.apexClass = FS_Opportunities.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = Framework.SchemaService.getDescribe(Opportunity.SObjectType).getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);

        return regObjs;
    }

    private static Framework.RoutingRule[] getRules() {
        //Routing rules
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule oppRoutingRule = new Framework.RoutingRule();
        oppRoutingRule.apexClass = FS_CreateSOForOpportunityRoutingRule.class.getName();
        oppRoutingRule.namespace = '';
        oppRoutingRule.isEnabled = true;
        oppRoutingRule.sObjectName = 'Opportunity';
        oppRoutingRule.executionOrder = 20;
        rules.add(oppRoutingRule);

        Framework.RoutingRule itemRoutingRule = new Framework.RoutingRule();
        itemRoutingRule.apexClass = FS_InsertLinkedProductOnItemRRule.class.getName();
        itemRoutingRule.namespace = '';
        itemRoutingRule.isEnabled = true;
        itemRoutingRule.sObjectName = 'OrderApi__Item__c';
        itemRoutingRule.executionOrder = 50;
        rules.add(itemRoutingRule);

        return rules;

    }
}