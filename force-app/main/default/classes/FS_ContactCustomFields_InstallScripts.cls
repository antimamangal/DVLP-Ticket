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
global class FS_ContactCustomFields_InstallScripts implements InstallHandler,UninstallHandler {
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
        
        Framework.RoutingRule accountJoinDateUpdate = new Framework.RoutingRule();
        accountJoinDateUpdate.apexClass = FS_ContactCustomFieldsRoutingRule.class.getName();
        accountJoinDateUpdate.namespace = '';
        accountJoinDateUpdate.isEnabled = true;
        accountJoinDateUpdate.sObjectName = 'OrderApi__Subscription__c';
        accountJoinDateUpdate.executionOrder = 45;
        rules.add(accountJoinDateUpdate);
        return rules;
    }
}