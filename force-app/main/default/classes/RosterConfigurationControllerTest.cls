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
@IsTest
public with sharing class RosterConfigurationControllerTest {

    private static testMethod void testConfiguration() {

        Roster_Setting__c rs = new Roster_Setting__c();
        rs.Object_to_Display__c = 'Contact';
        rs.Roster_Configuration_Settings__c = 'test';
        insert rs;

        String result = RosterConfigurationComponentController.getConfigurationSettings(rs.Id);
        System.assertEquals(result, 'test');

        Boolean resultBoolean = RosterConfigurationComponentController.saveConfigurationSettings(rs.Id, 'testing');
        System.assertEquals(resultBoolean, true);

    }
}