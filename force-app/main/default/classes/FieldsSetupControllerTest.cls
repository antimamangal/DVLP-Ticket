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
public with sharing class FieldsSetupControllerTest {
    private static testMethod void testFieldsSetup(){

        Roster_Setting__c rs = new Roster_Setting__c();
        rs.Object_to_Display__c = 'Contact';
        insert rs;

        FieldsSetupController.FieldSetupWrapper fieldSetupWrapper = FieldsSetupController.getFieldsJSON(rs.Id);

        System.assertEquals(fieldSetupWrapper.fieldsSetting, null);
        System.assertEquals(fieldSetupWrapper.fieldTypes.get('lastname'), 'String');

        String fieldsJSON = '{"fields":[{"header":"First Name","api":"FirstName","editable":true}]}';

        Boolean setFields = FieldsSetupController.setFieldsJSON(rs.Id, fieldsJSON);
        System.assertEquals(setFields, true);


    }
}