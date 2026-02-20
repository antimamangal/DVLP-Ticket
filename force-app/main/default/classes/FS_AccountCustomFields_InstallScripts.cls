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
global class FS_AccountCustomFields_InstallScripts implements InstallHandler,UninstallHandler {
    global void onInstall(InstallContext context) {
        
        //Routing rules
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.push(rules);
    }
    global void onUninstall(UninstallContext ctx) {
        
        Framework.RoutingRule[] rules = getRules();
        Framework.Config.clear(rules);
        
        
    }
    private static Framework.RoutingRule[] getRules(){
        
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule accountCustomFieldsRoutingRule = new Framework.RoutingRule();
        accountCustomFieldsRoutingRule.apexClass = FS_AccountCustomFieldsRoutingRule.class.getName();
        accountCustomFieldsRoutingRule.namespace = '';
        accountCustomFieldsRoutingRule.isEnabled = true;
        accountCustomFieldsRoutingRule.sObjectName = 'OrderApi__Subscription__c';
        accountCustomFieldsRoutingRule.executionOrder = 30;
        rules.add(accountCustomFieldsRoutingRule);
        return rules;
    }
    
}