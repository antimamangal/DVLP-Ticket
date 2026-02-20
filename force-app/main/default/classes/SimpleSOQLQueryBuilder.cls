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
 * @description Provided to support some SOQL search operations on Roster.
 * Class builds the query to render records the portal user searches for in lookup searches on the add/edit forms.
 */
@SuppressWarnings('PMD.CyclomaticComplexity,PMD.NcssMethodCount')
//TODO make this method and classes overridable to better support other custom implementations
public with sharing class SimpleSOQLQueryBuilder {
    // Creating some vars just to get around SF dynamic SOQL limitations
    // add more here if needed with the same naming convention
    private Set<Id> idSet0 = new Set<Id>();
    private Set<Id> idSet1 = new Set<Id>();
    private Set<Id> idSet2 = new Set<Id>();
    private Set<Id> idSet3 = new Set<Id>();
    private Set<Id> idSet4 = new Set<Id>();
    private Set<Id> idSet5 = new Set<Id>();
    private Set<Id> idSet6 = new Set<Id>();
    private Set<Id> idSet7 = new Set<Id>();
    private Set<Id> idSet8 = new Set<Id>();
    private Set<Id> idSet9 = new Set<Id>();
    private List<Set<Id>> idSets = new List<Set<Id>>{
            idSet0, idSet1, idSet2, idSet3, idSet4, idSet5,
            idSet6, idSet7, idSet8, idSet9
    };
    private Integer maxNumberOfSets = idSets.size();
    private Integer currSetCount = 0;

    private static final String PREPEND_AND = 'AND';
    private static final String PREPEND_OR = 'OR';
    private static final Set<String> ALLOWED_OPERATIONS = new Set<String>{
            'LIKE', 'NOT LIKE', 'IN', 'NOT IN', '=', '!=', '>', '<', '>=', '<='
    };

    private static Map<String, SObjectType> globalDescribeMap;

    static {
        globalDescribeMap = Schema.getGlobalDescribe();
    }

    private String removeLastNChars(String targetString, Integer numCharsToRemove) {
        if (targetString == null) {
            return targetString;
        }

        return targetString.substring(0, targetString.length() - numCharsToRemove);
    }


    private String getSelectAsQueryString(Query query, SOQLQueryBuilderSecurity securityClass, Boolean useFormat) {
        String selectString = 'SELECT ';

        if (securityClass == null) {
            throw new SimpleSOQLQueryBuilderException('No custom setting specified');
        }

        Set<String> allowedSelectFields = new Set<String>();

        String selectFieldsAllowed = securityClass.getSelectFieldsAllowed(query.otherSettings);
        Boolean restrictSelectFieldsToAllowedList =
                securityClass.getRestrictSelectFieldsToAllowedList(query.otherSettings);

        if (restrictSelectFieldsToAllowedList
                && selectFieldsAllowed == null) {
            throw new SimpleSOQLQueryBuilderException('Select fields allowed not defined correctly. ' +
                    'Please ensure a value is in this field');
        } else if (restrictSelectFieldsToAllowedList) {
            for (String currAllowedField : selectFieldsAllowed.split(',')) {
                allowedSelectFields.add(currAllowedField.trim());
            }
        }

        for (String currAPIName : query.selectFields) {
            String trimmedString = currAPIName.trim();
            if (restrictSelectFieldsToAllowedList == false || allowedSelectFields.contains(trimmedString)) {
                if (useFormat) {
                    selectString += 'FORMAT(' + trimmedString + '),';
                } else {
                    selectString += trimmedString + ',';
                }
            } else {
                throw new SimpleSOQLQueryBuilderException('The field: ' + trimmedString + ' is not allowed');
            }
        }

        // Get inner select queries if needed.
        if (query.innerSelectQueries != null) {
            for (Query currInnerQuery : query.innerSelectQueries) {
                selectString += '( ' + buildSOQLQuery(currInnerQuery) + '),';
            }
        }

        // remove the last comma
        return removeLastNChars(selectString, 1);
    }

    private String getWhereAsQueryString(Query query, SOQLQueryBuilderSecurity securityClass) {
        String whereString = '';

        Integer openParenthesisCount = 0;

        Set<String> allowedWhereFields = new Set<String>();


        Boolean restrictWhereFieldsToAllowedList = securityClass.getRestrictSelectFieldsToAllowedList(query.otherSettings);
        String whereFieldsAllowed = securityClass.getWhereFieldsAllowed(query.otherSettings);

        if (restrictWhereFieldsToAllowedList && whereFieldsAllowed == null) {
            throw new SimpleSOQLQueryBuilderException('No allowed where fields specified');
        } else if (restrictWhereFieldsToAllowedList) {
            for (String currField : whereFieldsAllowed.split(',')) {
                allowedWhereFields.add(currField.trim());
            }
        }


        for (WhereStructure currWhereStructure : query.whereFields) {
            String currWhereString = '';

            if (currWhereStructure.prependWithOr == null) {
                currWhereStructure.prependWithOr = false;
            }

            if (currWhereStructure.prependWithAnd == null) {
                currWhereStructure.prependWithAnd = false;
            }

            if (currWhereStructure.parenthesisStart == null) {
                currWhereStructure.parenthesisStart = false;
            }

            if (currWhereStructure.parenthesisEnd == null) {
                currWhereStructure.parenthesisEnd = false;
            }


            if (currWhereStructure.parenthesisStart) {
                currWhereString += '(';
                openParenthesisCount++;
            }

            String trimmedAPIName = String.escapeSingleQuotes(currWhereStructure.fieldAPIName.trim());
            String trimmedOperation = String.escapeSingleQuotes(currWhereStructure.operation.trim());
            String trimmedValue = null;
            if (currWhereStructure.value != null) {
                trimmedValue = String.escapeSingleQuotes(currWhereStructure.value.trim());
            }

            if (restrictWhereFieldsToAllowedList == false
                    || allowedWhereFields.contains(trimmedAPIName)) {

                if (!ALLOWED_OPERATIONS.contains(trimmedOperation)) {
                    throw new SimpleSOQLQueryBuilderException('This is not an allowed operation: '
                            + currWhereStructure.operation);
                }

                if (trimmedOperation == 'NOT LIKE') {
                    currWhereString += '(NOT ' + trimmedAPIName + ' LIKE ' + getValueAsSOQL(securityClass.getObjectAPIName(query.otherSettings), trimmedAPIName, trimmedValue) + ')';
                } else if (trimmedOperation == 'NOT IN') {
                    Set<Id> currSet = idSets.get(currSetCount);
                    List<SObject> innerQueryResults = executeQuery(currWhereStructure.innerWhereQuery);
                    for (SObject currSObject : innerQueryResults) {
                        currSet.add(currSObject.Id);
                    }

                    currWhereString += trimmedAPIName + ' NOT IN :idSet' + currSetCount;
                    currSetCount++;

                } else if (trimmedOperation == 'IN') {
                    Set<Id> currSet = idSets.get(currSetCount);
                    List<SObject> innerQueryResults = executeQuery(currWhereStructure.innerWhereQuery);
                    for (SObject currSObject : innerQueryResults) {
                        currSet.add(currSObject.Id);
                    }

                    currWhereString += trimmedAPIName + ' IN :idSet' + currSetCount;
                    currSetCount++;
                } else {
                    currWhereString += trimmedAPIName + ' ' + trimmedOperation + ' '
                            + getValueAsSOQL(securityClass.getObjectAPIName(query.otherSettings), trimmedAPIName, trimmedValue);
                }
            } else {
                throw new SimpleSOQLQueryBuilderException('The field: ' + trimmedAPIName
                        + ' is not allowed in the where query');
            }

            if (currWhereStructure.parenthesisEnd) {
                if (openParenthesisCount == 0) {
                    throw new SimpleSOQLQueryBuilderException('There is no starting ' +
                            'parenthesis for this closing parenthesis.');
                }
                openParenthesisCount--;
                currWhereString += ')';
            }

            if (currWhereStructure.parenthesisStart && currWhereStructure.parenthesisEnd
                    && currWhereString.length() == 2) {
                throw new SimpleSOQLQueryBuilderException('There is an empty pair of parenthesis in this query');
            }


            if (whereString == '') {
                whereString += 'WHERE ' + currWhereString;
            } else {
                if (currWhereStructure.prependWithAnd == false && currWhereStructure.prependWithOr == false) {
                    throw new SimpleSOQLQueryBuilderException('No prepend with specified. Please set ' +
                            'either prependWithAnd or prependWithOr to true');
                }
                if (currWhereStructure.prependWithAnd == true && currWhereStructure.prependWithOr == true) {
                    throw new SimpleSOQLQueryBuilderException('Both prependWithAnd and prependWithOr are set to true. ' +
                            'Please set only one to true.');
                }

                String prependWith = PREPEND_AND;
                if (currWhereStructure.prependWithOr) {
                    prependWith = PREPEND_OR;
                }

                whereString += ' ' + prependWith + ' ' + currWhereString;
            }
        }


        if(!String.isBlank(securityClass.getAdditionalWhereFilters(query.otherSettings))) {
            if(!String.isBlank(whereString)) {
                whereString += ' AND (' + securityClass.getAdditionalWhereFilters(query.otherSettings) + ')';
            }
        }

        if(!String.isBlank(securityClass.getAdditionalWhereORFilters(query.otherSettings))) {
            if(!String.isBlank(whereString)) {
                whereString += ' OR (' + securityClass.getAdditionalWhereORFilters(query.otherSettings) + ')';
            }
        }

        return whereString;

    }

    private static String getValueAsSOQL(String objectName, String fieldName, String value) {
        DisplayType fieldType = getDisplayType(objectName, fieldName);

        if (fieldType == Schema.DisplayType.DATE || fieldType == Schema.DisplayType.DATETIME ||
                fieldType == Schema.DisplayType.CURRENCY || fieldType == Schema.DisplayType.INTEGER
                || fieldType == Schema.DisplayType.DOUBLE) {
            return value;
        } else {
            return '\'' + value + '\'';
        }

    }

    private static DisplayType getDisplayType(String objectName, String fieldName) {
        String fieldNameLowercase = fieldName.toLowerCase();
        String objectNameLowercase = objectName.toLowerCase();

        SObjectField fieldResult = null;
        if (fieldNameLowercase.contains('.')) {
            fieldNameLowercase = fieldNameLowercase.replace('__r', '__c');

            List<String> fieldNameArr = fieldNameLowercase.split('[.]');
            if (fieldNameArr.size() < 2) {
                throw new SimpleSOQLQueryBuilderException('Invalid where field');
            }

            Map<String, Schema.SObjectField> fieldSchemaMap = null;
            String prevObjectName = objectNameLowercase;
            String curr = null;
            for (Integer i = 0; i < fieldNameArr.size(); i++) {
                curr = fieldNameArr[i];
                Schema.SObjectType objectType = globalDescribeMap.get(prevObjectName);
                if (objectType == null) {
                    throw new SimpleSOQLQueryBuilderException('Object: ' + prevObjectName + ' not defined in the system for field: ' +
                            fieldName);
                }

                fieldSchemaMap = objectType.getDescribe().fields.getMap();

                if (curr == 'account') {
                    curr = 'accountid';
                }
                fieldResult = fieldSchemaMap.get(curr);

                if (fieldResult == null) {
                    throw new SimpleSOQLQueryBuilderException('Cannot find field: ' + curr + ' defined in the system');
                }

                if (fieldResult.getDescribe().getType() !== DisplayType.REFERENCE) {
                    if (i < fieldNameArr.size() - 1) {
                        throw new SimpleSOQLQueryBuilderException('Field ' + curr + ' is not referenced in: ' + fieldName);
                    } else {
                        break;
                    }
                }

                List<SObjectType> referenceTo = fieldResult.getDescribe().getReferenceTo();
                if (referenceTo == null || referenceTo.size() < 1) {
                    throw new SimpleSOQLQueryBuilderException('No references found for field: ' + curr);
                }

                prevObjectName = referenceTo.get(0).getDescribe().getName();
                fieldNameLowercase = curr;

            }

            if (fieldResult == null) {
                throw new SimpleSOQLQueryBuilderException('Field result is null');
            }
            return fieldResult.getDescribe().getType();

        } else {
            Schema.SObjectType objectType = globalDescribeMap.get(objectNameLowercase);

            if (objectType == null) {
                throw new SimpleSOQLQueryBuilderException('Object: ' + objectNameLowercase + ' not defined in the system for field: ' +
                        fieldName);
            }

            Map<String, Schema.SObjectField> fieldSchemaMap =
                    objectType.getDescribe().fields.getMap();

            fieldResult = fieldSchemaMap.get(fieldNameLowercase);

            if (fieldResult == null) {
                throw new SimpleSOQLQueryBuilderException('Cannot find field: ' + fieldNameLowercase + ' defined in the system');
            }

            return fieldResult.getDescribe().getType();
        }

    }

    /*
        Note: className must extend SOQLQueryBuilderSecurity
     */
//    private SOQLQueryBuilderSetting__mdt buildSettingObjectFromClass(SOQLQueryBuilderSetting__mdt originalSetting,
//                String className, Object additionalParams) {
//        Type t = Type.forName(className);
//        SOQLQueryBuilderSecurity securityClass = (SOQLQueryBuilderSecurity) t.newInstance();
//        SOQLQueryBuilderSetting__mdt settingToReturn = new SOQLQueryBuilderSetting__mdt(
//                Label = 'securityGeneratedSetting',
//                DeveloperName = 'securityGeneratedSetting',
//                Object_Name__c = securityClass.getObjectAPIName(originalSetting, null),
//                Select_Fields_Allowed__c = securityClass.getSelectFieldsAllowed(originalSetting, null),
//                Where_Fields_Allowed__c = securityClass.getWhereFieldsAllowed(originalSetting, null),
//                Restrict_Select_Fields_To_Allowed_List__c =
//                        securityClass.getRestrictSelectFieldsToAllowedList(originalSetting, null),
//                Restrict_Where_Fields_To_Allowed_List__c =
//                        securityClass.getRestrictWhereFieldsToAllowedList(originalSetting, null),
//                Max_Allowed_Limit__c = securityClass.getMaxAllowedLimit(originalSetting, null)
//        );
//    }

    private String buildSOQLQuery(Query query) {
        String queryString = '';
        List<SOQLQueryBuilderSetting__mdt> settings = [
                SELECT Restrict_Where_Fields_To_Allowed_List__c, Is_Active__c, Security_Class__c,
                        Restrict_Select_Fields_To_Allowed_List__c, Object_Name__c, Where_Fields_Allowed__c,
                        Select_Fields_Allowed__c, Is_Test_Meta_Data__c, Max_Allowed_Limit__c
                FROM
                        SOQLQueryBuilderSetting__mdt
                WHERE Label = :query.customSettingLabelName WITH SECURITY_ENFORCED
        ];

        if (settings.size() == 0) {
            throw new SimpleSOQLQueryBuilderException('No custom setting found for this name: '
                    + query.customSettingLabelName);
        }

        SOQLQueryBuilderSetting__mdt setting = null;
        for(SOQLQueryBuilderSetting__mdt currSetting : settings) {
            if(currSetting.Is_Active__c || currSetting.Is_Test_Meta_Data__c) {
                setting = currSetting;
                break;
            }
        }

        if(setting == null) {
            throw new SimpleSOQLQueryBuilderException('No active custom setting found for this name: '
                    + query.customSettingLabelName);
        }

        if (setting.Is_Test_Meta_Data__c == true && !Test.isRunningTest()) {
            throw new SimpleSOQLQueryBuilderException('This is test metadata.');
        }

        SOQLQueryBuilderSecurity securityClass;
        if (Test.isRunningTest() && query.otherSettings != null && query.otherSettings.containsKey('parentId')) {
            setting.Security_Class__c = 'FormDefinitionSOQLSecurity';
        }
        if (!String.isBlank(setting.Security_Class__c)) {

            // check if there is a namespace
            List<String> securityClassPieces = setting.Security_Class__c.split('__');

            Type t = null;
            if(securityClassPieces.size() == 2) {
                t = Type.forName(securityClassPieces[0], securityClassPieces[1]);
            } else {
                t = Type.forName(setting.Security_Class__c);
            }

            securityClass = (SOQLQueryBuilderSecurity) t.newInstance();
        } else {
            securityClass = new SOQLQueryBuilderSecurity();
        }

        securityClass.setSetting(setting);

        String objectName = securityClass.getObjectAPIName(query.otherSettings);//setting.Object_Name__c;
        if (objectName == null || objectName == '') {
            throw new SimpleSOQLQueryBuilderException('No object name specified.');
        }


        queryString = getSelectAsQueryString(query, securityClass, true);

        if (query.whereFields != null && !query.whereFields.isEmpty()) {
            queryString += ' FROM ' + objectName + ' ' + getWhereAsQueryString(query, securityClass);
        } else {
            queryString += ' FROM ' + objectName;
        }

        Integer maxAllowedLimit = securityClass.getMaxAllowedLimit(query.otherSettings);//Integer.valueOf(setting.Max_Allowed_Limit__c);

        if (maxAllowedLimit == null) {
            throw new SimpleSOQLQueryBuilderException('No limit set on this custom setting: '
                    + query.customSettingLabelName);
        }

        if (maxAllowedLimit != -1 && query.recordLimit > maxAllowedLimit) {
            throw new SimpleSOQLQueryBuilderException('record limit is greater than max allowed limit');
        }

        if (query.recordLimit == null) {
            if (maxAllowedLimit > -1) {
                query.recordLimit = maxAllowedLimit;
            }
        }

        if (query.recordLimit != null) {
            queryString += query.recordLimit;
        }

        return queryString;
    }

    public List<SObject> executeQuery(Query query) {
        String queryString = buildSOQLQuery(query);
        return Database.query(queryString); //NOPMD
    }


    @AuraEnabled
    public static List<SObject> executeQueryStatic(String queryJSON) {
        Query query = (Query) JSON.deserialize(queryJSON, SimpleSOQLQueryBuilder.Query.class);
        SimpleSOQLQueryBuilder queryBuilder = new SimpleSOQLQueryBuilder();
        return queryBuilder.executeQuery(query);
    }


    public class Query {
        String customSettingLabelName;
        List<String> selectFields;
        List<Query> innerSelectQueries;
        List<SimpleSOQLQueryBuilder.WhereStructure> whereFields;
        String orderByFields;
        String orderByDirection; //ASC, DESC
        Integer recordLimit;
        Map<String, String> otherSettings;
    }

    public class WhereStructure {
        // if parenthesisStart or parenthesisEnd can be filled in by themselves or with other fields
        Boolean parenthesisStart = false;
        Boolean parenthesisEnd = false;
        Boolean prependWithAnd = false;
        Boolean prependWithOr = false;
        String fieldAPIName;
        String operation;
        String value;
        SimpleSOQLQueryBuilder.Query innerWhereQuery;

    }

    public class SimpleSOQLQueryBuilderException extends Exception {
    }
}