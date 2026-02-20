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
 * @description APEX Plugin class to support add custom attributes to connected app.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.ExcessiveParameterList')
global without sharing class FS_SSOApexPlugin extends Auth.ConnectedAppPlugin {
    @TestVisible private Map<String, String> valueToLabelMapping = new Map<String, String>();
    global override Map<String, String> customAttributes(Id userId, Id connectedAppId, Map<String, String> formulaDefinedAttributes, Auth.InvocationContext context) {
        try {
            String connectedAppName = !Test.isRunningTest() ? [SELECT Id, Name FROM ConnectedApplication WHERE Id = :connectedAppId]?.Name : '';
            for (FS_SSO_Custom_Attributes_Mapping__mdt tempMapping : [
                    SELECT Id, FS_Custom_Attribute_Label__c, FS_Custom_Attribute_Value__c
                    FROM FS_SSO_Custom_Attributes_Mapping__mdt
                    WHERE FS_Connected_App_Name__c = :connectedAppName
                    WITH SECURITY_ENFORCED
            ]) {
                valueToLabelMapping.put(tempMapping.FS_Custom_Attribute_Value__c, tempMapping.FS_Custom_Attribute_Label__c);
            }
            addMappings(userId, valueToLabelMapping, formulaDefinedAttributes);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        }
        return formulaDefinedAttributes;
    }

    private static void addMappings(Id userId, Map<String, String> valueToLabelMapping, Map<String, String> formulaDefinedAttributes) {
        if (!valueToLabelMapping.isEmpty()) {
            String query = 'SELECT Id, ';
            query += String.join(new List<String>(valueToLabelMapping.keySet()), ', ');
            query += ' FROM User WHERE Id = :userId';
            User u = Database.query(String.escapeSingleQuotes(query));
            for (String tempValue : valueToLabelMapping.keySet()) {
                formulaDefinedAttributes.put(valueToLabelMapping.get(tempValue), String.valueOf(getValue(u, tempValue)));
            }
        }
    }

    private static Object getValue(SObject record, String path) {
        try {
            SObject temp = record;
            String[] parts = path.split('\\.');
            while (parts.size() > 1) {
                temp = temp.getSObject(parts.remove(0));
            }
            return temp.get(parts[0]);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            return null;
        }
    }
}