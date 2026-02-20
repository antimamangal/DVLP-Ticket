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

public with sharing class FS_ObjectSchemaUtils {
    private static final Map<String, Map<String, SObjectField>> SCHEMA_FIELD_MAP = new Map<String, Map<String, SObjectField>>();

    public static Map<String, SObjectField> getFieldsForObject(String objectApiName) {
        if (SCHEMA_FIELD_MAP.containsKey(objectApiName)) {
            return SCHEMA_FIELD_MAP.get(objectApiName);
        } else {
            Schema.SObjectType sObjectType = ((SObject) (Type.forName('Schema.' + objectApiName).newInstance())).getSObjectType();
            Schema.DescribeSObjectResult describeSObjectResult = sObjectType.getDescribe();
            Map<String, SObjectField> schemaMap = describeSObjectResult.fields.getMap();
            SCHEMA_FIELD_MAP.put(objectApiName, schemaMap);
            return schemaMap;
        }
    }
}