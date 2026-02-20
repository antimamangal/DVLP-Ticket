/**
 * Created by karan on 5/25/18.
 */
//TODO implement the InstallHandler interface. See https://developer.salesforce.com/docs/atlas.en-us.packagingGuide.meta/packagingGuide/apex_post_install_script_create.htm
/**
 * @description Setup up the necessary routing rules for this accelerator
 */
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global without sharing class FS_MPPInstallScripts implements InstallHandler {
    global void onInstall(InstallContext context) {
        if (context == null || (!context.isUpgrade() && !context.isPush())) {
            registerAppAndCreateRoutingRules();
        }
    }

    public void registerAppAndCreateRoutingRules() {
        Framework.RegisteredApp[] regApps = new List<Framework.RegisteredApp>();
        Framework.RegisteredApp app = new Framework.RegisteredApp();
        app.namespace = 'FSP_MPP'; // NOTE: This namespace is required even for non managed apps
        //app.Apex_Class__c = Installer.class.getName();
        app.name = 'Membership Power Pack';
        app.homepage = 'http://www.fusionspan.com';
        app.isEnabled = true;
        app.isManaged = true;
        app.isPaid = false;
        app.owner = 'fusionSpan';
        app.shortDescription = 'Membership Power Pack';
        app.developerEmail = 'sfapps@fusionspan.com';
        app.iconImageUrl = '';
        app.bannerImageUrl = '';
        String appDescription = 'Membership Power Pack by fusionSpan';

        app.description = appDescription;

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();

        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_MPPSalesOrderRoutingRule.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = SObjectType.OrderApi__Sales_Order__c.getName();
        routingRule.executionOrder = 50;
        rules.add(routingRule);

        Framework.RoutingRule routingRule2 = new Framework.RoutingRule();
        routingRule2.apexClass = FS_MPPSalesOrderLineRoutingRule.class.getName();
        routingRule2.namespace = '';
        routingRule2.isEnabled = true;
        routingRule2.sObjectName = SObjectType.OrderApi__Sales_Order_Line__c.getName();
        routingRule2.executionOrder = 50;
        rules.add(routingRule2);

        app.routingRules = rules;
        regApps.add(app);
        Framework.Config.push(regApps);
        Framework.Config.push(rules);
    }
}