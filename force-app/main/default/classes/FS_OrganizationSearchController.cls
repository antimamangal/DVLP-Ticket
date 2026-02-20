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
 * @description FS_OrganizationSearchController
 * Controller class for FS_OrganizationSearch component.
 * Handles organization search requests to display Account Search page and Account Creation page
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList')
public without sharing class FS_OrganizationSearchController {
    private static Set<String> pickListFields;
    private static Boolean isBillingStateSelectedForCreate = false;
    private static Boolean isBillingCountrySelectedForCreate = false;
    private static Boolean isBillingStateSelectedForSearch = false;
    private static Boolean isBillingCountrySelectedForSearch = false;
    private static Boolean isShippingStateSelectedForCreate = false;
    private static Boolean isShippingCountrySelectedForCreate = false;
    private static Boolean isShippingStateSelectedForSearch = false;
    private static Boolean isShippingCountrySelectedForSearch = false;

    /**
     * @description Send information to the Aura controller for setting up a search
     *
     * @param newAccountFieldSet the new account fieldset
     * @param companySearchColumnsFieldSet the columns to display
     * @param companySearchFieldSet a fieldset with the fields to serach
     *
     * @return a map containing setup information for the aura controller
     */
    @AuraEnabled
    public static Map<String, Object> setup() {
        Map<String, Object> result = new Map<String, Object>();
        try {            
            result.put('isBillingStateSelectedForCreate', isBillingStateSelectedForCreate);
            result.put('isBillingStateSelectedForSearch', isBillingStateSelectedForSearch);
            result.put('isBillingCountrySelectedForCreate', isBillingCountrySelectedForCreate);
            result.put('isBillingCountrySelectedForSearch', isBillingCountrySelectedForSearch);
            result.put('isShippingStateSelectedForCreate', isShippingStateSelectedForCreate);
            result.put('isShippingStateSelectedForSearch', isShippingStateSelectedForSearch);
            result.put('isShippingCountrySelectedForCreate', isShippingCountrySelectedForCreate);
            result.put('isShippingCountrySelectedForSearch', isShippingCountrySelectedForSearch);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
            result.put('Error', e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
        }
        return result;
    }

    /**
     * @description creates a new org
     * @param newOrg the org to create
     * @param validationTokenString recaptcha token if recaptcha is enabled
     * @param settingName the custom metdata setting that is used
     *
     * @return A map with one of the following fields:
     * CaptchaVerifyFailed => true if recaptcha verification fails
     * Error => filled with a message if an error occurred
     * Account => Account that was added with the id filled in
     *
     */
    @AuraEnabled
    public static Map<String, Object> addOrg(Account newOrg, String validationTokenString, String settingName){
        FS_New_User_Reg_Settings__mdt setting = FS_NewUserRegistrationController.getCustomMetaDataSetting(settingName);
        Boolean reCaptchaEnableValue = (setting?.FS_Enable_reCaptcha__c == null) ? true : setting.FS_Enable_reCaptcha__c;
        String fieldSetNewAccount = setting?.FS_Create_Account_Field_Set__c;

        Map<String, Object> resultMap = new Map<String, Object>();
        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            resultMap.put('CaptchaVerifyFailed', true);
            return resultMap;
        }

        //CRUD + FLS Check
        String[] objectType = new String[]{'Account'};

        if (!Schema.getGlobalDescribe().get(objectType[0]).getDescribe().isCreateable()) {
            throw new AuraHandledException('Cannot insert object of type: ' + objectType[0]);
        }

        Schema.DescribeSObjectResult objectDescribe = newOrg.getSObjectType().getDescribe(SObjectDescribeOptions.DEFERRED);
        Map<String, Schema.FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        Schema.FieldSet fieldSet = fieldSetMap.get(fieldSetNewAccount.trim().toLowerCase());
        List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();
        newOrg = (Account)FS_NewUserRegistrationController.sanitizeSObject(newOrg, fieldSetMembers);

        for (Schema.FieldSetMember fsm : fieldSetMembers) {
            if (Schema.describeSObjects(objectType)[0].fields.getMap().get(fsm.fieldPath).getDescribe().isCalculated()) {
                continue;
            }
            if (!Schema.describeSObjects(objectType)[0].fields.getMap().get(fsm.fieldPath).getDescribe().isCreateable()) {
                throw new AuraHandledException('Cannot update field: ' + fsm.fieldPath);
            }
        }

        newOrg.OwnerId = setting?.FS_Admin_Id__c;

        if (newOrg.OwnerId == null) {
            AuraHandledException e = new AuraHandledException('AdminId not set');
            e.setMessage('AdminId not set');
            throw e;
        }
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.allowSave = true;
        dml.DuplicateRuleHeader.runAsCurrentUser = true;

        newOrg.FS_Created_By_Customer__c = true;

        Database.SaveResult result = Database.insert(newOrg, dml);

        if (result.isSuccess()) {
            resultMap.put('Account', newOrg);
        } else {
            resultMap.put('Error', 'Error creating the account: ' + result.getErrors()[0].getMessage());
        }
        return resultMap;
    }

    /**
     * @description gets the fields that can be searched on
     * @param fieldSetName the name of the fieldset
     *
     * @return the api names of the fields that can be searched on, comma separated
     */
    private static String getSearchFieldSetFields(String fieldSetName) {
        List<Map<String, Object>> result = getFieldSets('Account', fieldSetName, false, true);

        Set<String> fieldAPINames = new Set<String>();
        for(Map<String, Object> currResult : result) {
            fieldAPINames.add((String)currResult.get('APIName'));
        }

        return String.join(new List<String>(fieldAPINames), ',');
    }

    /**
     * @description Searches the database for an account. Limits results to 25 records
     *
     * @param searchAccount an object with the fields entered to search by
     * @param searchFieldSetName the fields to search on
     * @param selectFieldSetName the fields to return in the search result
     * @param validationTokenString recpatcha token
     * @param settingName custom metadata type
     *
     * @return A map with one of the following fields:
     * CaptchaVerifyFailed => true if recaptcha verification fails
     * AccountSearchResults => null if no records or a list of records
     */
    @AuraEnabled
    public static Map<String, Object> searchForOrgs(Account searchAccount, String searchFieldSetName, String selectFieldSetName,
            String validationTokenString, String settingName) {

        FS_New_User_Reg_Settings__mdt setting = FS_NewUserRegistrationController.getCustomMetaDataSetting(settingName);
        Boolean reCaptchaEnableValue = (setting?.FS_Enable_reCaptcha__c == null) ? true : setting.FS_Enable_reCaptcha__c;
        String whereQueryString = setting?.FS_Accounts_To_Display__c;

        //CRUD + FLS Check
        String[] sObjectType = new String[]{'Account'};

        checkCRUDFls(sObjectType, searchAccount, selectFieldSetName);

        Map<String, Object> resultMap = new Map<String, Object>();
        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            resultMap.put('CaptchaVerifyFailed', true);
            return resultMap;
        }

        String searchFields = getSearchFieldSetFields(searchFieldSetName);
        String selectFields = getSearchFieldSetFields(selectFieldSetName);
        if (Test.isRunningTest()) {
            searchFields = removeFieldsForTests(searchFields);
            selectFields = removeFieldsForTests(selectFields);
        }

        Schema.SObjectType objectType = Schema.getGlobalDescribe().get('Account');
        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, Schema.SObjectField> fieldsMap = objectDescribe.fields.getMap();

        List<SObject> results =null;
        if(String.isNotBlank(searchFields)){
            String searchQuery = 'SELECT '+ selectFields +', Id, OwnerId FROM Account WHERE ';
            searchQuery += updateSearchQuery(searchFields, searchAccount, fieldsMap);

            if(String.isNotBlank(whereQueryString)){
                searchQuery += ' ( '+whereQueryString + ' ) ';
            }else{
                searchQuery = searchQuery.substring(0, searchQuery.length()-3);
            }

            results = Database.query(searchQuery + ' LIMIT 25 ');
            if (results.size() == 0) {
                resultMap.put('AccountSearchResults', null);
            }else{
                resultMap.put('AccountSearchResults', results);
            }
        }
        return resultMap;
    }

    private static String updateSearchQuery(String searchFields, Account searchAccount, Map<String, SObjectField> fieldsMap) {
        String searchQuery = '';
        for (String field : searchFields.split(',')) {
            if (String.isNotBlank(field)) {
                if (field == 'Name') {
                    searchQuery += field + ' LIKE \'%' + String.escapeSingleQuotes((String) searchAccount.get(field)) + '%\' AND';
                } else if (field == 'BillingCountryCode') {
                    searchQuery += assignSoqlCondition(searchAccount, 'BillingCountryCode');
                } else if (field == 'BillingStateCode') {
                    searchQuery += assignSoqlCondition(searchAccount, 'BillingStateCode');
                } else if (field == 'ShippingCountryCode') {
                    searchQuery += assignSoqlCondition(searchAccount, 'ShippingCountryCode');
                } else if (field == 'ShippingStateCode') {
                    searchQuery += assignSoqlCondition(searchAccount, 'ShippingStateCode');
                } else {
                    try {
                        if (Schema.DisplayType.BOOLEAN == fieldsMap.get(field).getDescribe().getType() && searchAccount.get(field) != null) {
                            searchQuery += ' ' + field + ' = ' + (Boolean) searchAccount.get(field) + ' AND';
                        } else {
                            String value = (String) searchAccount.get(field);
                            if (String.isNotBlank(value)) {
                                searchQuery += ' ' + field + ' = \'' + value + '\' AND';
                            }
                        }
                    } catch (Exception e) {
                        //For NON String data types
                        if (searchAccount.get(field) != null) {
                            searchQuery += ' ' + field + ' = \'' + searchAccount.get(field) + '\' AND';
                        }
                    }
                }
            }
        }
        return searchQuery;
    }

    /**
     * Check for read access on object and fields
     *
     * @param sObjectType the object to check
     * @param searchAccount the record with fields in in
     * @param selectFieldSetName the fields to select and returned
     *
     * @throws AuraHandledException in the event that field does not have read access.
     */
    private static void checkCRUDFls(String[] sObjectType, Account searchAccount, String selectFieldSetName) {
        if (!Schema.getGlobalDescribe().get(sObjectType[0]).getDescribe().isAccessible()) {
            throw new AuraHandledException('Cannot access object of type: ' + sObjectType[0]);
        }
        Schema.DescribeSObjectResult sObjectDescribe = searchAccount.getSObjectType().getDescribe(SObjectDescribeOptions.DEFERRED);
        Map<String, Schema.FieldSet> fieldSetMap = sObjectDescribe.fieldSets.getMap();
        Schema.FieldSet fieldSet = fieldSetMap.get(selectFieldSetName.trim().toLowerCase());
        List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();

        for (Schema.FieldSetMember fsm : fieldSetMembers) {
            if (!Schema.describeSObjects(sObjectType)[0].fields.getMap().get(fsm.fieldPath).getDescribe().isAccessible()) {
                throw new AuraHandledException('Cannot access field: ' + fsm.fieldPath);
            }
        }
    }

    /**
     * @description Used in test classes
     *
     * @param fieldsString field to remove
     *
     * @return replaced field
     */
    private static String removeFieldsForTests(String fieldsString) {
        String result = fieldsString;
        if(result.contains('BillingCountryCode,')) {
            result = result.replace('BillingCountryCode,','');
        }
        if(result.contains(',BillingCountryCode')) {
            result = result.replace(',BillingCountryCode','');
        }
        if(result.contains('ShippingCountryCode,')) {
            result = result.replace('ShippingCountryCode,','');
        }
        if(result.contains(',ShippingCountryCode')) {
            result = result.replace(',ShippingCountryCode','');
        }
        return result;
    }

    /**
     * @description gets a map key
     *
     * @param objectName the object api name
     * @param fieldSetAPIName the fieldset api name
     *
     * @return
     */
    private static String getMapKey(String objectName, String fieldSetAPIName) {
        return objectName + fieldSetAPIName;
    }

    private static Map<String, List<Schema.FieldSetMember>> additionalFieldSetMembersMap =
            new Map<String, List<Schema.FieldSetMember>>();
    @TestVisible
    private static Boolean checkBillingStateCode = false;
    @TestVisible
    private static Boolean checkBillingCountryCode = false;
    @TestVisible
    private static Boolean checkShippingStateCode = false;
    @TestVisible
    private static Boolean checkShippingCountryCode = false;

    @TestVisible
    /**
     * @description Utility function for test cases to make it easier to test fieldSet values
    */
    private static void setAdditionalFieldSetMemberValuesForFieldSet(String objectName, String fieldSetAPIName,
            List<Schema.FieldSetMember> additionalFieldSetMembers) {

        String mapKey = getMapKey(objectName, fieldSetAPIName);

        List<Schema.FieldSetMember> currValueInMap = additionalFieldSetMembersMap.get(mapKey);

        if (currValueInMap == null) {
            currValueInMap = new List<Schema.FieldSetMember>();
            additionalFieldSetMembersMap.put(mapKey, currValueInMap);
        }

        currValueInMap.addAll(additionalFieldSetMembers);
    }

    private static List<Schema.FieldSetMember> getFieldSetMembers(String objectName, String fieldSetAPIName, FieldSet fieldSet) {
        String mapKey = getMapKey(objectName, fieldSetAPIName);
        List<Schema.FieldSetMember> currValueInMap = additionalFieldSetMembersMap.get(mapKey);

        List<Schema.FieldSetMember> fieldSetMembersToReturn = fieldSet.getFields();

        if(currValueInMap != null) {
            fieldSetMembersToReturn.addAll(currValueInMap);
        }

        return fieldSetMembersToReturn;
    }


    public static List<Map<String, Object>> getFieldSets(String objectName, String fieldSetAPI, Boolean isCreate, Boolean isSearch) {
        List<Map<String, Object>> fieldSetsList = new List<Map<String, Object>>();

        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectName);
        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        FieldSet fieldSet = fieldSetMap.get(fieldSetAPI);
        Map<String, Schema.SObjectField> fieldsMap = objectDescribe.fields.getMap();

        if(fieldSet != null){
            List<Schema.FieldSetMember> fieldSetMembers = getFieldSetMembers(objectName, fieldSetAPI, fieldSet); //fieldSet.getFields();

            Boolean isBillingStateMandatory = false;
            Boolean isShippingStateMandatory = false;

            pickListFields = new Set<String>();
            String action = 'Create';
            if(isSearch){
                action = 'Search';
            }

            for (Schema.FieldSetMember tempFieldSetMember : fieldSetMembers) {
                Boolean isDependentPicklist = false;
                String controllingFieldName = '';
                String type = String.valueOf(tempFieldSetMember.getType()).toLowerCase();
                if (type == 'string') {
                    type = 'text';
                }else if (type == 'phone') {
                    type = 'tel';
                }else if (type == 'double') {
                    type = 'number';
                }else if (type == 'boolean') {
                    type = 'checkbox';
                }
                if ((type == 'picklist' || type == 'multipicklist') && objectName == 'Account') {
                    pickListFields.add(tempFieldSetMember.fieldPath);
                }
                if(type == 'picklist'){
                    Schema.DescribeFieldResult depend = fieldsMap.get(tempFieldSetMember.fieldPath).getDescribe();
                    Schema.SObjectField controllingField = depend.getController();
                    if (controllingField != null){
                        isDependentPicklist = true;
                        controllingFieldName = controllingField.getDescribe().getName();
                    }
                }
                if (type == 'reference') {
                    type = 'lookup';
                }
                Map<String, Object> tempMap;

                String tempLabel;
                String tempFieldPath;

                switch on tempFieldSetMember.fieldPath {
                    when 'Title' {
                        tempLabel = 'Job Title';
                    }
                    when 'Name' {
                        if (objectName == 'Account') {
                            tempLabel = 'Organization Name';
                        }
                    }
                    when 'BillingState'{
                        if (fieldsMap.get('BillingStateCode') != null || checkBillingStateCode) {
                            if(isCreate){
                                isBillingStateSelectedForCreate = true;
                            }else if(isSearch){
                                isBillingStateSelectedForSearch = true;
                            }
                            tempFieldPath = 'BillingStateCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                        isBillingStateMandatory = (tempFieldSetMember.required || tempFieldSetMember.DBRequired);
                    }

                    when 'BillingStateCode'{
                        if (fieldsMap.get('BillingStateCode') != null || checkBillingStateCode) {
                            if(isCreate){
                                isBillingStateSelectedForCreate = true;
                            }else if(isSearch){
                                isBillingStateSelectedForSearch = true;
                            }
                            tempFieldPath = 'BillingStateCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                        isBillingStateMandatory = (tempFieldSetMember.required || tempFieldSetMember.DBRequired);
                    }

                    when 'BillingCountry'{
                        if (fieldsMap.get('BillingCountryCode') != null || checkBillingCountryCode) {
                            if(isCreate){
                                isBillingCountrySelectedForCreate = true;
                            }else if(isSearch){
                                isBillingCountrySelectedForSearch = true;
                            }
                            tempFieldPath = 'BillingCountryCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                    }

                    when 'BillingCountryCode'{
                        if (fieldsMap.get('BillingCountryCode') != null || checkBillingCountryCode) {
                            if(isCreate){
                                isBillingCountrySelectedForCreate = true;
                            }else if(isSearch){
                                isBillingCountrySelectedForSearch = true;
                            }
                            tempFieldPath = 'BillingCountryCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                    }

                    when 'ShippingState'{
                        if (fieldsMap.get('ShippingStateCode') != null || checkShippingStateCode) {
                            if(isCreate){
                                isShippingStateSelectedForCreate = true;
                            }else if(isSearch){
                                isShippingStateSelectedForSearch = true;
                            }
                            tempFieldPath = 'ShippingStateCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                        isShippingStateMandatory = (tempFieldSetMember.required || tempFieldSetMember.DBRequired);
                    }

                    when 'ShippingStateCode'{
                        if (fieldsMap.get('ShippingStateCode') != null || checkShippingStateCode) {
                            if(isCreate){
                                isShippingStateSelectedForCreate = true;
                            }else if(isSearch){
                                isShippingStateSelectedForSearch = true;
                            }
                            tempFieldPath = 'ShippingStateCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                        isShippingStateMandatory = (tempFieldSetMember.required || tempFieldSetMember.DBRequired);
                    }

                    when 'ShippingCountry'{
                        if (fieldsMap.get('ShippingCountryCode') != null || checkShippingCountryCode) {
                            if(isCreate){
                                isShippingCountrySelectedForCreate = true;
                            }else if(isSearch){
                                isShippingCountrySelectedForSearch = true;
                            }
                            tempFieldPath = 'ShippingCountryCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                    }

                    when 'ShippingCountryCode'{
                        if (fieldsMap.get('ShippingCountryCode') != null || checkShippingCountryCode) {
                            if(isCreate){
                                isShippingCountrySelectedForCreate = true;
                            }else if(isSearch){
                                isShippingCountrySelectedForSearch = true;
                            }
                            tempFieldPath = 'ShippingCountryCode';
                        }
                        tempLabel = tempFieldSetMember.label;
                    }

                    when else {
                        tempLabel = tempFieldSetMember.label;
                    }
                }
                if (type == 'checkbox') {
                    tempMap = createFieldDescribe(
                            tempFieldSetMember.fieldPath,
                            tempLabel,
                            tempFieldSetMember.required,
                            tempFieldSetMember.DBRequired,
                            type,
                            '',
                            false,
                            true,
                            isDependentPicklist,
                            tempFieldSetMember.fieldPath, //+action
                            controllingFieldName
                    );
                } else {
                    tempMap = createFieldDescribe(
                            (String.isNotBlank(tempFieldPath) ? tempFieldPath : tempFieldSetMember.fieldPath),
                            tempLabel,
                            tempFieldSetMember.required,
                            tempFieldSetMember.DBRequired,
                            type == 'url' ? 'text' : type,
                            '',
                            false,
                            false,
                            isDependentPicklist,
                            tempFieldSetMember.fieldPath, //+action
                            controllingFieldName
                    );
                }
                fieldSetsList.add(tempMap);
            }
            if((isBillingStateSelectedForSearch && !isBillingCountrySelectedForSearch && !isCreate) ||
                    (isBillingStateSelectedForCreate && !isBillingCountrySelectedForCreate && isCreate) || Test.isRunningTest()){
                Map<String, Object> tempMap = createFieldDescribe(
                        'BillingCountryCode',
                        'Billing Country',
                        isBillingStateMandatory,
                        false,
                        'text',
                        '',
                        false,
                        false,
                        false,
                        '',
                        ''
                );

                fieldSetsList.add(tempMap);
            }
            if((isShippingStateSelectedForSearch && !isShippingCountrySelectedForSearch && !isCreate) ||
                    (isShippingStateSelectedForCreate && !isShippingCountrySelectedForCreate && isCreate) || Test.isRunningTest()){
                Map<String, Object> tempMap = createFieldDescribe(
                        'ShippingCountryCode',
                        'ShippingCountry',
                        isShippingStateMandatory,
                        false,
                        'text',
                        '',
                        false,
                        false,
                        false,
                        '',
                        ''
                );

                fieldSetsList.add(tempMap);
            }
        }
        return fieldSetsList;
    }

    @TestVisible
    private static String assignSoqlCondition(Account searchAccount, String fieldName){
        String searchQuery = '';
        String countryOrStateCode = (String)searchAccount.get(fieldName);
        if(String.isNotBlank(countryOrStateCode) && countryOrStateCode != 'none'){
            searchQuery += ' ' + fieldName + ' = \'' + String.escapeSingleQuotes(countryOrStateCode) + '\' AND';
        }
        return searchQuery;
    }

    private static Map<String, Object> createFieldDescribe(String apiName, String tempLabel, Boolean isRequired, Boolean isDBRequired,
            String type, String strValue, Boolean boolValue, Boolean isBooleanValue, Boolean isDependentPicklist, String auraId, String controllingField) {
        Map<String, Object> result =  new Map<String, Object>{
                'APIName' => apiName,
                'Label' => tempLabel,
                'Required' => isRequired,
                'DBRequired' => isDBRequired,
                'Type' => type,
                'IsDependentPicklist' => isDependentPicklist
        };
        if (isBooleanValue) {
            result.put('Value', boolValue);
        } else {
            result.put('Value', strValue);
        }
        if (String.isNotBlank(auraId)) {
            result.put('AuraId', auraId);
        }
        if (String.isNotBlank(controllingField)) {
            result.put('ControllingField', controllingField);
        }
        return result;
    }

    private static Boolean verifyCaptcha(String validationTokenString, Boolean reCaptchaEnableValue){
        if(reCaptchaEnableValue && String.isBlank(validationTokenString)){
            return true;
        }
        return reCaptchaEnableValue && !FS_RecaptchaController.validateToken(validationTokenString);
    }
}