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
public with sharing class RosterSearchBuilderSecurityTest {

    private static testMethod void testSecurity(){
        Map<String, String> otherSettings = new Map<String, String>();

        RosterSearchBuilderSecurity tempSecurity = new RosterSearchBuilderSecurity();

        otherSettings.put('selectFieldsAllowed', 'Name');
        otherSettings.put('objectToDisplay', 'Contact');
        otherSettings.put('apiName', 'AccountId');
        otherSettings.put('whereFieldsAllowed', 'Name');
        otherSettings.put('whereFilter', 'test');
        otherSettings.put('whereFilterOr', 'test');



        System.assertEquals(tempSecurity.getSelectFieldsAllowed(otherSettings), 'Name');
        System.assertEquals(tempSecurity.getRestrictSelectFieldsToAllowedList(otherSettings), true);
        System.assertEquals(tempSecurity.getObjectAPIName(otherSettings), 'Account');
        System.assertEquals(tempSecurity.getWhereFieldsAllowed(otherSettings), 'Name');
        System.assertEquals(tempSecurity.getRestrictWhereFieldsToAllowedList(otherSettings), true);
        System.assertEquals(tempSecurity.getAdditionalWhereFilters(otherSettings), 'test');
        System.assertEquals(tempSecurity.getAdditionalWhereORFilters(otherSettings), 'test');


    }


    //{apiName=FS_DanielRoster__Account__c, objectToDisplay=FS_DanielRoster__Disclosure_Line_V2__c, selectFieldsAllowed=Type, Name, whereFieldsAllowed=Name, whereFilterOr=Name = 'Other'}
}