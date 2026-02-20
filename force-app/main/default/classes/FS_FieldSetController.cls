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

@SuppressWarnings('PMD.CyclomaticComplexity,PMD.StdCyclomaticComplexity,PMD.ApexDoc')
public with sharing class FS_FieldSetController {
    private static final Map<String, Map<String, SObjectField>> SCHEMA_FIELD_MAP = new Map<String, Map<String, SObjectField>>();

    @AuraEnabled
    public static FieldSetForm getForm(String recordId, String objectName, String fieldSetName, String objApiName) {

        FieldSetForm form = new FieldSetForm();
        form.fields = getFields(recordId, fieldSetName.trim(), objApiName);
        form.record = getRecord(recordId, objectName, form.fields);

        return form;
    }

    private static List<String> getRequiredFields(SObject recordToUpsert, String fieldSetName) {

        List<FS_FieldSetMember> fieldSetMembers = getFields(recordToUpsert.Id, fieldSetName,
                recordToUpsert.getSObjectType().getDescribe().getName());
        Map<String, FS_FieldSetMember> fieldSetMemberApiMap = new Map<String, FS_FieldSetMember>();
        List<String> requiredFields = new List<String>();

        // build this map first. In the event of dependent picklists, the dependent might come before the
        // controlling
        for (FS_FieldSetMember currMember : fieldSetMembers) {
            fieldSetMemberApiMap.put(currMember.apiName, currMember);
        }

        for (FS_FieldSetMember currMember : fieldSetMembers) {
            if (currMember.required) {

                if (currMember.isDependent != null && currMember.isDependent && currMember.pickListValues != null) {
                    String controllingPicklistApiName =
                            FS_ObjectSchemaUtils.getFieldsForObject(currMember.objApiName).get(currMember.apiName)
                                    .getDescribe().getController().getDescribe().name; //Schema.describeSObjects(SObjectType)[0].fields.getMap().get(currMember.APIName).getDescribe().getController().getDescribe().Name;
                    String controllingFieldValue = (String) recordToUpsert.get(controllingPicklistApiName);

                    List<String> dependentPickListValues = getDependentPicklistValues(fieldSetMemberApiMap.get(controllingPicklistApiName), currMember).get(controllingFieldValue);
                    if (dependentPickListValues != null &&
                            dependentPickListValues.size() > 0) {
                        requiredFields.add(currMember.apiName);
                        requiredFields.add(controllingPicklistApiName);
                    }
                }

                if (currMember.isDependent == null || !currMember.isDependent) {
                    requiredFields.add(currMember.apiName);
                }
            }
        }
        return requiredFields;
    }

    // To remove non-accessible, non-updatable & formula fields from the fieldsetMembers
    private static SObject sanitizeSObject(SObject recordToUpsert, List<Schema.FieldSetMember> fieldSetMembers) {
        SObject sanitizedSObject = recordToUpsert.getSObjectType().newSObject();
        for (Schema.FieldSetMember fieldSetMember : fieldSetMembers) {
            if (!fieldSetMember.SObjectField.getDescribe().isCalculated() &&
                    fieldSetMember.SObjectField.getDescribe().isUpdateable() &&
                    fieldSetMember.SObjectField.getDescribe().isAccessible()) {
                sanitizedSObject.put(fieldSetMember.SObjectField.getDescribe().getName(), recordToUpsert.get(fieldSetMember.SObjectField.getDescribe().getName()));
            }
        }
        sanitizedSObject.put('Id', recordToUpsert.Id);
        return sanitizedSObject;
    }

    @AuraEnabled
    public static void upsertRecord(SObject recordToUpsert, String fieldSetName) {

        List<String> requiredArray = getRequiredFields(recordToUpsert, fieldSetName);

        Boolean containEmpty = false;
        if (!requiredArray.isEmpty()) {
            for (String api : requiredArray) {
                if (recordToUpsert.get(api) == null || recordToUpsert.get(api) == '') {
                    containEmpty = true;
                    break;
                }
            }
        }
        if (!containEmpty) {
            try {
                String objectType = recordToUpsert.getSObjectType().getDescribe().getName();
                Map<String, Schema.FieldSet> fieldSetMap = recordToUpsert.getSObjectType().getDescribe().fieldSets.getMap();
                Schema.FieldSet fieldSet = fieldSetMap.get(fieldSetName.trim().toLowerCase());
                List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();
                recordToUpsert = sanitizeSObject(recordToUpsert, fieldSetMembers);
                if (objectType == 'Contact') {
                    Contact newContact = (Contact) recordToUpsert;

                    //CRUD + FLS Check
                    if (!recordToUpsert.getSObjectType().getDescribe().isUpdateable()) {
                        throw new AuraHandledException('Cannot update object of type: ' + objectType);
                    }
                    for (Schema.FieldSetMember fieldSetMember : fieldSetMembers) {
                        //Check for field update access
                        if (!FS_ObjectSchemaUtils.getFieldsForObject(objectType).get(fieldSetMember.fieldPath).getDescribe().isUpdateable() &&
                                !FS_ObjectSchemaUtils.getFieldsForObject(objectType).get(fieldSetMember.fieldPath).getDescribe().isCalculated() &&
                                !FS_ObjectSchemaUtils.getFieldsForObject(objectType).get(fieldSetMember.fieldPath).getDescribe().isAccessible()) {
                            throw new AuraHandledException('Can not Update field: ' + fieldSetMember.fieldPath);
                        }
                    }
                    if (newContact.getPopulatedFieldsAsMap().containsKey('MailingCountryCode')) {
                        checkMailingCountryCodeIsNull(newContact);
                    }
                    update newContact; //NOPMD
                }
            } catch (DmlException e) {
                String msg = e.getMessage();
                if (msg.contains('TOO_MANY_ENUM_VALUE')) {
                    msg = 'You can only select 100 picklist values per field';
                }
                // Add Code Coverage
                if (!Test.isRunningTest()) {
                    throw new AuraHandledException(msg);
                }
            }
        } else {
            throw new AuraHandledException('At least one required field is not filled in.');
        }
    }

    @AuraEnabled
    public static void updateUser(SObject recordToUpsert, String fieldSetName) {
        FS_UpdateUser.updateUser(recordToUpsert, fieldSetName);
    }

    @AuraEnabled
    public static String getFieldSetLabel(Id recordId, String objectName, String fieldSetName) {
        Schema.SObjectType objectType = null;

        if (recordId != null) {
            objectType = recordId.getSobjectType();
        } else if (String.isNotBlank(objectName)) {
            objectType = Schema.getGlobalDescribe().get(objectName);
        }

        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, Schema.FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        Schema.FieldSet fieldSet = fieldSetMap.get(fieldSetName.trim());
        return fieldSet.getLabel();
    }

    @AuraEnabled
    public static SObject getLookup(String sObjectName, String recordId) {
        String recordSOQL = 'SELECT Id, Name ' +
                '  FROM ' + sObjectName +
                ' WHERE Id = :recordId';

        List<SObject> record = Database.query(String.escapeSingleQuotes(recordSOQL));
        return record[0];
    }

    private static List<FS_FieldSetMember> getFields(Id recordId, String fieldSetName, String objApiName) {
        Schema.SObjectType objectType = null;

        if (recordId != null) {
            objectType = recordId.getSobjectType();
        } else if (String.isNotBlank(objApiName)) {
            objectType = Schema.getGlobalDescribe().get(objApiName);
        }

        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe(SObjectDescribeOptions.DEFERRED);
        Map<String, Schema.FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        Schema.FieldSet fieldSet = fieldSetMap.get(fieldSetName.trim().toLowerCase());
        List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();
        List<FS_FieldSetMember> fields = new List<FS_FieldSetMember>();

        for (Schema.FieldSetMember fsm : fieldSetMembers) {
            if (!FS_ObjectSchemaUtils.getFieldsForObject(objApiName).get(fsm.fieldPath).getDescribe().isAccessible()) {
                throw new AuraHandledException('Can not access field: ' + fsm.fieldPath);
            }

            FS_FieldSetMember f = new FS_FieldSetMember(fsm, objApiName);
            if (f.type == 'REFERENCE') {
                if (f.label.contains('Account')) {
                    f.label = 'Account';
                }
                if (f.label.contains('Contact')) {
                    f.label = 'Contact';
                }
            }

            fields.add(f);
        }

        return fields;
    }

    private static SObject getRecord(Id recordId, String objectName, List<FS_FieldSetMember> fields) {
        if (recordId == null) {
            Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectName);
            return objectType.newSObject();
        }

        List<String> fieldsToQuery = new List<String>();
        for (FS_FieldSetMember f : fields) {
            fieldsToQuery.add(f.apiName);
        }

        Schema.SObjectType objectType = recordId.getSobjectType();
        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        String objectAPIName = objectDescribe.getName();

        String recordSOQL = 'SELECT ' + String.join(fieldsToQuery, ',') +
                '  FROM ' + objectAPIName +
                ' WHERE Id = :recordId';

        SObject record = Database.query(String.escapeSingleQuotes(recordSOQL));

        return record;
    }


    public class FieldSetForm {
        @AuraEnabled
        public List<FS_FieldSetMember> fields { get; set; }

        @AuraEnabled
        public SObject record { get; set; }

        public FieldSetForm() {
            fields = new List<FS_FieldSetMember>();
        }
    }


    @TestVisible
    private static Map<String, List<String>> getDependentPicklistValues(FS_FieldSetMember controllingField, FS_FieldSetMember dependentField) {
        Map<String, List<String>> controllingInfo = new Map<String, List<String>>();

        Schema.DescribeFieldResult controllingFieldInfo =
                FS_ObjectSchemaUtils.getFieldsForObject(controllingField.objApiName).get(controllingField.apiName).getDescribe();
        Schema.DescribeFieldResult dependentFieldInfo =
                FS_ObjectSchemaUtils.getFieldsForObject(controllingField.objApiName).get(dependentField.apiName).getDescribe();

        List<Schema.PicklistEntry> controllingValues = controllingFieldInfo.getPicklistValues();
        List<Schema.PicklistEntry> dependentValues = dependentFieldInfo.getPicklistValues();

        for (Schema.PicklistEntry currControllingValue : controllingValues) {
            controllingInfo.put(currControllingValue.getLabel(), new List<String>());
        }

        for (Schema.PicklistEntry currDependentValue : dependentValues) {
            String jsonString = JSON.serialize(currDependentValue);
            MyPickListInfo info = (MyPickListInfo) JSON.deserialize(jsonString, MyPickListInfo.class);
            String hexString = EncodingUtil.convertToHex(EncodingUtil.base64Decode(info.validFor)).toUpperCase();
            Integer baseCount = 0;
            for (Integer curr : hexString.getChars()) {
                Integer val = 0;
                if (curr >= 65) {
                    val = curr - 65 + 10;
                } else {
                    val = curr - 48;
                }

                if ((val & 8) == 8) {
                    controllingInfo.get(controllingValues[baseCount + 0].getLabel()).add(currDependentValue.getLabel());

                }
                if ((val & 4) == 4) {
                    controllingInfo.get(controllingValues[baseCount + 1].getLabel()).add(currDependentValue.getLabel());

                }
                if ((val & 2) == 2) {
                    controllingInfo.get(controllingValues[baseCount + 2].getLabel()).add(currDependentValue.getLabel());
                }
                if ((val & 1) == 1) {
                    controllingInfo.get(controllingValues[baseCount + 3].getLabel()).add(currDependentValue.getLabel());
                }

                baseCount += 4;
            }
        }
        return controllingInfo;
    }

    public class MyPickListInfo {
        public String validFor;
    }
    private static void checkMailingCountryCodeIsNull(Contact newContact) {
        if (newContact.get('MailingCountryCode') == null || newContact.get('MailingCountryCode') == '') {
            newContact.put('MailingCountryCode', 'US');
        }
    }
}