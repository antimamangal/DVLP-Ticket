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

@IsTest
@SuppressWarnings('PMD.ApexDoc')
public class FS_OpportunitiesTest {
    @TestSetup
    private static void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();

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
        Framework.Config.push(regObj);

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule opportunityRule = new Framework.RoutingRule();
        opportunityRule.apexClass = FS_Opportunities.class.getName();
        opportunityRule.namespace = '';
        opportunityRule.isEnabled = true;
        opportunityRule.sObjectName = 'Opportunity';
        opportunityRule.executionOrder = 10;
        rules.add(opportunityRule);
        Framework.Config.push(rules);
    }

    @istest
    static void opportunitiesTestInsert() {
        Schema.DescribeFieldResult fieldDescription = Opportunity.StageName.getDescribe();
        List<Schema.PicklistEntry> entries = fieldDescription.getPicklistValues();
        String firstStageName = entries.get(0).getValue();

        Opportunity opportunity = new Opportunity();
        opportunity.Name = 'RR TestClass Opp';
        opportunity.StageName = firstStageName;
        opportunity.CloseDate = Date.today().addDays(30);
        insert opportunity;

        List<Opportunity> opportunityList = [SELECT Id FROM Opportunity WHERE Id=:opportunity.Id];
        FS_Opportunities.Constructor cons = new FS_Opportunities.Constructor();
        cons.construct(opportunityList);
        Framework.Dispatcher.dispatchTrigger();
        System.assert(opportunityList.size() == 1);
    }

}