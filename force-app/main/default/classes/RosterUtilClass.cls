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
 * @description Abstract class instantiated by the RosterComponentControllerWithSharing and
 * RosterComponentControllerWOut classes. This class has inherited sharing.
 */
@SuppressWarnings('PMD')
public abstract inherited sharing class RosterUtilClass {
    private static final String DISPLAY_TYPE_TILE = 'Tile';

    public virtual RosterWrapper tableCreation(String rosterSetting, String parentId, String recordParamId) {
        try {
            Boolean hasRoster = System.FeatureManagement.checkPackageBooleanValue('Has_Roster_License');

            if(!hasRoster && !Test.isRunningTest()) {
                throw new AuraHandledException('Does not have access to Roster');
            }

        } catch(NoDataFoundException e) {
            System.debug(Logginglevel.ERROR,e.getMessage());
        }


        String userId = UserInfo.getUserId();

        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, FS_Display_Type__c, Additional_Fields__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting LIMIT 1];

        if(String.isBlank(rs.Object_to_Display__c)) {
            // TODO return a label here, in the event the label does not exist, return the error message below
            throw new AuraHandledException('There is no Object to Display');
        }

        if(rs.User_View_Restriction_Query__c != null) {
            String viewRestrictionQuery = 'SELECT Id FROM User WHERE Id = \'' + userId + '\' AND (' + rs.User_View_Restriction_Query__c + ') LIMIT 1';

            List<User> u = Database.query(viewRestrictionQuery);

            if(u.size() == 0) {
                // TODO return a label here, in the event the label does not exist, return the error message below
                throw new AuraHandledException('User does not pass the User View Restriction');
            }
        }

        RosterWrapper roster = new RosterWrapper();

        roster.version = (Integer)rs.Version__c;

        if(roster.version == null) {
            roster.version = 1;
        }

        roster.canEdit = true;

        if(rs.User_Edit_Restriction_Query__c != null) {

            String editRestrictionQuery = 'SELECT Id FROM User WHERE Id = \'' + userId + '\' AND (' + rs.User_Edit_Restriction_Query__c + ') LIMIT 1';

            List<User> u = Database.query(editRestrictionQuery);

            if(u.size() == 0) {
                roster.canEdit = false;
            }
        }

        if(rs.Empty_Table_Message__c != null && rs.Empty_Table_Message__c != '') {
            roster.emptyTableMessage = rs.Empty_Table_Message__c;
        } else {
            roster.emptyTableMessage = 'There are no records to display.';
        }

        roster.profileOfUsers = rs.Profile_of_Users__c;

        if(String.isBlank(rs.Fields_Settings__c)) {
            // TODO return a label here, in the event the label does not exist, return the error message below
            throw new AuraHandledException('There is no Fields Setting');
        }

        roster.rosterConfigurationSettings = rs.Roster_Configuration_Settings__c;

        FieldSettingsJSON fieldsJSON = (FieldSettingsJSON) System.JSON.deserialize(rs.Fields_Settings__c, FieldSettingsJSON.class);

        if(rs.FS_Display_Type__c == DISPLAY_TYPE_TILE) {
            TileViewSettingsWrapper tileView = fieldsJSON.tileView;
            roster.tileViewSettings = tileView;
        }

        roster.sortField = fieldsJSON.sortField;
        roster.sortDirection = fieldsJSON.sortDirection;

        List<Map<String,String>> listFields = fieldsJSON.fields;
        roster.fieldAPIs = new List<String>();

        //create list of wrapper object here. start adding to it
        roster.fieldSettings = new List<FieldSettingWrapper>();
        Boolean hasSomethingToEdit = false;

        String otherFieldAPIsString = '';

        Boolean addPossible = false;

        Map<String, String> inputMap = new Map<String, String>();
        inputMap.put('String', 'text');
        inputMap.put('Email', 'email');
        inputMap.put('Boolean', 'checkbox');
        inputMap.put('Date', 'date');
        inputMap.put('Double', 'text');
        inputMap.put('Currency', 'text');
        inputMap.put('DateTime', 'datetime');
        inputMap.put('Percent', 'number');
        inputMap.put('Phone', 'tel');
        inputMap.put('Picklist', 'picklist');
        inputMap.put('Multipicklist', 'multipicklist');

        SObjectType sObjectTypeConverted = Schema.getGlobalDescribe().get(rs.Object_to_Display__c);
        Map<String,Schema.SObjectField> fields = sObjectTypeConverted.getDescribe().fields.getMap();

        for(Integer i = 0; i < listFields.size(); i++) {

            FieldSettingWrapper fieldSetting = new FieldSettingWrapper();

            fieldSetting.header = listFields[i].get('header').trim();
            fieldSetting.fieldAPI = listFields[i].get('api').trim();
            fieldSetting.useType = listFields[i].get('useType').trim();

            if(fieldSetting.useType.contains('Add')) {
                addPossible = true;
            }

            fieldSetting.editable = Boolean.valueOf(listFields[i].get('editable'));
            fieldSetting.required = Boolean.valueOf(listFields[i].get('required'));
            fieldSetting.helpText = listFields[i].get('helpText');

            fieldSetting.fieldType = getDisplayType(rs.Object_to_Display__c, listFields[i].get('api').trim());


            if(fieldSetting.fieldType == 'Picklist') {

                Map<String, String> specialAttributes = new Map<String,String>();

                if(listFields[i].get('specialValues') != null && listFields[i].get('specialValues') != '') {

                    List<Map<String,String>> otherFieldsList = (List<Map<String,String>>)System.JSON.deserialize(listFields[i].get('otherFieldsList'), List<Map<String,String>>.class);

                    for (Integer otherFieldsListIndex = 0; otherFieldsListIndex < otherFieldsList.size(); otherFieldsListIndex++) {

                        otherFieldAPIsString += ',' + otherFieldsList[otherFieldsListIndex].get('otherFieldAPI');

                        otherFieldsList[otherFieldsListIndex].put('otherFieldType', getDisplayType(rs.Object_to_Display__c, otherFieldsList[otherFieldsListIndex].get('otherFieldAPI')));
                    }

                    listFields[i].put('otherFieldsList', JSON.serialize(otherFieldsList));
                    specialAttributes.put('specialValues', listFields[i].get('specialValues'));
                    specialAttributes.put('otherFieldsList', listFields[i].get('otherFieldsList'));

                    //specialAttributes.put(listFields[i].get('specialValues'), listFields[i].get('otherFieldsList'));
                }

                if(listFields[i].get('otherLabel') != null) {
                    specialAttributes.put('otherLabel', listFields[i].get('otherLabel'));
                }

                if(listFields[i].get('otherHelpText') != null && listFields[i].get('otherHelpText') != '') {
                    specialAttributes.put('otherHelpText', listFields[i].get('otherHelpText'));
                }

                if(listFields[i].get('searchable') != null) {
                    specialAttributes.put('searchable', listFields[i].get('searchable'));
                }

                if(listFields[i].get('otherReplace') != null) {
                    specialAttributes.put('otherReplace', listFields[i].get('otherReplace'));
                }

                if(listFields[i].get('notChooseOne') != null) {
                    specialAttributes.put('notChooseOne', listFields[i].get('notChooseOne'));
                }

                if(!specialAttributes.isEmpty()) {
                    fieldSetting.specialAttributes = specialAttributes;
                }
            } else if(fieldSetting.fieldType == 'Lookup') {

                Map<String, String> specialAttributes = new Map<String,String>();

                if(listFields[i].get('lookupDisplayField') != null) {
                    specialAttributes.put('lookupDisplayField', listFields[i].get('lookupDisplayField'));
                }

                if(listFields[i].get('lookupDisplayFieldTable') != null) {
                    specialAttributes.put('lookupDisplayFieldTable', listFields[i].get('lookupDisplayFieldTable'));
                }

                if(listFields[i].get('lookupFieldAPIs') != null) {
                    specialAttributes.put('lookupFieldAPIs', listFields[i].get('lookupFieldAPIs'));
                }

                if(listFields[i].get('lookupDelimiter') != null) {
                    specialAttributes.put('lookupDelimiter', listFields[i].get('lookupDelimiter'));
                }

                if(listFields[i].get('lookupWhereFields') != null) {
                    String tempWhereQuery = listFields[i].get('lookupWhereFields');
                    if (tempWhereQuery.indexOf(':usrObj.') != -1) {
                        tempWhereQuery = parseUsrObj(tempWhereQuery);
                    }
                    specialAttributes.put('lookupWhereFields', tempWhereQuery);
                }

                if(listFields[i].get('lookupWhereClauseAnd') != null) {
                    String tempWhereQuery = listFields[i].get('lookupWhereClauseAnd');
                    if (tempWhereQuery.indexOf(':usrObj.') != -1) {
                        tempWhereQuery = parseUsrObj(tempWhereQuery);
                    }
                    specialAttributes.put('lookupWhereClauseAnd', tempWhereQuery);
                }

                if(listFields[i].get('lookupWhereClauseOr') != null) {
                    String tempWhereQuery = listFields[i].get('lookupWhereClauseOr');
                    if (tempWhereQuery.indexOf(':usrObj.') != -1) {
                        tempWhereQuery = parseUsrObj(tempWhereQuery);
                    }
                    specialAttributes.put('lookupWhereClauseOr', tempWhereQuery);
                }

                if(listFields[i].get('specialValues') != null && listFields[i].get('specialValues') != '') {

                    List<Map<String,String>> otherFieldsList = (List<Map<String,String>>)System.JSON.deserialize(listFields[i].get('otherFieldsList'), List<Map<String,String>>.class);

                    for (Integer otherFieldsListIndex = 0; otherFieldsListIndex < otherFieldsList.size(); otherFieldsListIndex++) {

                        otherFieldAPIsString += ',' + otherFieldsList[otherFieldsListIndex].get('otherFieldAPI');

                        otherFieldsList[otherFieldsListIndex].put('otherFieldType', getDisplayType(rs.Object_to_Display__c, otherFieldsList[otherFieldsListIndex].get('otherFieldAPI')));
                    }

                    listFields[i].put('otherFieldsList', JSON.serialize(otherFieldsList));
                    specialAttributes.put('specialValues', listFields[i].get('specialValues'));
                    specialAttributes.put('otherFieldsList', listFields[i].get('otherFieldsList'));

                    //specialAttributes.put(listFields[i].get('specialValues'), listFields[i].get('otherFieldsList'));
                }

                if(!specialAttributes.isEmpty()) {
                    fieldSetting.specialAttributes = specialAttributes;
                }

            } else if(fieldSetting.fieldType == 'Currency' || fieldSetting.fieldType == 'Double') {
                Integer scale = fields.get(fieldSetting.fieldAPI).getDescribe().getScale();
                fieldSetting.step = String.valueOf(1.0 * Math.pow(10, -1 * scale));
            }

            //REMOVE THIS
            roster.fieldAPIs.add(listFields[i].get('api').trim());
            if(Boolean.valueOf(listFields[i].get('editable'))) {
                hasSomethingToEdit = true;
            }

            fieldSetting.inputType = inputMap.get(fieldSetting.fieldType);

            roster.fieldSettings.add(fieldSetting);

        }


        if(!hasSomethingToEdit) {
            roster.canEdit = false;
        }


        //create map and put the key value pair in it?
        Map<String, String> additionalFieldsMap = new Map<String, String>();

        //additional fields are set on create only, not update
        if(rs.Additional_Fields__c != null) {

            List<String> additionalFields = rs.Additional_Fields__c.split(',');
     

            for(String assignment : additionalFields) {

                List<String> assignmentSplit = assignment.split('=');

                String field = assignmentSplit[0].trim();
                String value = assignmentSplit[1].trim();

                //CRUD + FLS Check
                if (!fields.get(field).getDescribe().isCreateable()) {
                    throw new AuraHandledException('Cannot update field: ' + assignmentSplit[0]);
                }

                if(value.indexOf(':usrObj.') != -1) {
                    value = parseUsrObj(value).remove('\'');
                }

                if(value.indexOf(':selectedId') != -1) {
                    value = value.replace(':selectedId', parentId);
                }

                if(value.indexOf(':recordParamId') != -1) {
                    value = value.replace(':recordParamId', recordParamId);
                }

                additionalFieldsMap.put(field, value);
            }
        }

        roster.rosterTitle = rs.Roster_Title__c;
        roster.richTextAbove = rs.Rich_Text_Above_Roster_List__c;
        roster.richTextBelow = rs.Rich_Text_Below_Roster_List__c;
        roster.textBelowButton = rs.Rich_Text_After_Submit_Button__c;
        roster.objectToDisplay = rs.Object_to_Display__c;
        roster.showAddButton = rs.Show_Add_Record_Button__c;
        roster.additionalFieldsMap = additionalFieldsMap;
        roster.deletableRow = rs.Deletable_Row__c;
        roster.allAtOnce = rs.All_at_Once__c;

        String dateFormat = getDateFormat();
        roster.dateFormat = dateFormat;

        if(rs.All_at_Once_Text__c == null || rs.All_at_Once_Text__c == '') {
            roster.allAtOnceText = 'Save All';
        } else {
            roster.allAtOnceText = rs.All_at_Once_Text__c;
        }

        roster.highlightEdits = rs.Highlight_Edits__c;


        roster.addButtonText = rs.Add_Record_Button_Text__c;
        roster.generateUser = rs.Generate_User__c;

        if(!addPossible) {
            roster.showAddButton = false;
        }

        //start deprecating this
        roster.fieldTypes = getDisplayTypes(rs.Object_to_Display__c, roster.fieldAPIs);


        Map<String, String> dependentPicklistMap = new Map<String, String>();
        List<String> hiddenControllingPicklists = new List<String>();
        Map<String, List<String>> tempHiddenControllingPicklistToValues = new Map<String, List<String>>();


        for(Integer i = 0; i < roster.fieldTypes.size(); i++) {

            if((roster.fieldTypes[i] == 'Picklist' || roster.fieldTypes[i] == 'Multipicklist') && !roster.fieldAPIs[i].contains('.')) {
                
                Schema.DescribeFieldResult fieldResult = fields.get(roster.fieldAPIs[i]).getDescribe();

                if(fieldResult.getController() != null) {

                    String controllingField = fieldResult.getController().getDescribe().getName();

                    //Adds the controlling field to the query even though the user did not include it. Will not be displayed but will be used for the dependent part
                    if(!roster.fieldAPIs.contains(controllingField)) {
                        hiddenControllingPicklists.add(controllingField);

                        List<Schema.PicklistEntry> controllingFields = fieldResult.getController().getDescribe().getPicklistValues();
                        List<String> controllingFieldsValues = new List<String>();

                        for(Schema.PicklistEntry picklistEntry : controllingFields) {
                            controllingFieldsValues.add(picklistEntry.getValue());
                        }

                        tempHiddenControllingPicklistToValues.put(controllingField, controllingFieldsValues);

                    }

                    dependentPicklistMap.put(roster.fieldAPIs[i], controllingField);
                }
            }
        }

        roster.hiddenControllingPicklistToValues = tempHiddenControllingPicklistToValues;

        String missingControllingPicklistString = '';


        //check this is the right field
        for(Integer i = 0; i < hiddenControllingPicklists.size(); i++) {
            missingControllingPicklistString += hiddenControllingPicklists[i] + ',';
        }

        missingControllingPicklistString = missingControllingPicklistString.removeEnd(',');

        roster.hiddenControllingPicklists = hiddenControllingPicklists;

        roster.dependentPicklistMap = dependentPicklistMap;

        String formattedFieldsToDisplay = getFormattedFieldsToDisplay(roster.fieldSettings, roster.objectToDisplay);

        String whereQueryRevised = '';

        String soqlString = '';

        if(otherFieldAPIsString != '') {
            //remove leading comma
            formattedFieldsToDisplay += otherFieldAPIsString;
        }


        if(missingControllingPicklistString != '') {
            Set<String> filterFieldsSet = new Set<String>();
            List<String> filterFieldsList = new List<String>();
            filterFieldsSet.addAll((formattedFieldsToDisplay + ',' + missingControllingPicklistString).deleteWhitespace().split(','));
            filterFieldsList.addAll(filterFieldsSet);
            soqlString = 'SELECT ' + String.join(filterFieldsList, ',') + ' FROM ' + rs.Object_to_Display__c;
        } else {
            Set<String> filterFieldsSet = new Set<String>();
            List<String> filterFieldsList = new List<String>();
            filterFieldsSet.addAll(formattedFieldsToDisplay.deleteWhitespace().split(','));
            filterFieldsList.addAll(filterFieldsSet);
            soqlString = 'SELECT ' + String.join(filterFieldsList, ',') + ' FROM ' + rs.Object_to_Display__c;
        }

        if(!String.isEmpty(rs.Where_Query__c)) {

            //Calls helper method to parse usrObj if it's found, if not just use regular query
            if(rs.Where_Query__c.indexOf(':usrObj.') != -1) {
                whereQueryRevised = parseUsrObj(rs.Where_Query__c);
            } else {
                whereQueryRevised = rs.Where_Query__c;
            }

            if(rs.Where_Query__c.indexOf(':selectedId') != -1) {
                whereQueryRevised = whereQueryRevised.replace(':selectedId', '\'' + parentId + '\'');
            }

            if(rs.Where_Query__c.indexOf(':recordParamId') != -1) {
                whereQueryRevised = whereQueryRevised.replace(':recordParamId', '\'' + recordParamId + '\'');
            }

            soqlString += ' WHERE (' + whereQueryRevised + ')';

        }

        soqlString += ' LIMIT 50000';

        List<Sobject> results = Database.query(soqlString);

        roster.resultsJSON = JSON.serialize(results);

        return roster;
    }

     //return true or false if it inserted or not
    public virtual Boolean addRecord(String objectType, Map<String, String> fieldMap, Boolean generateUser, String parentId, String profileOfUsers, Map<String, String> additionalFieldsMap, String rosterSetting){
        SObject sObj;

        fieldMap = removeReadOnlyFields(fieldMap, rosterSetting, OperationType.ADD);

        sObj = getSObjectParse(objectType, fieldMap);

        if(additionalFieldsMap != null) {
            sObj = checkAdditionalFieldsMapAccessBeforeSavingTheRecord(objectType,sObj,additionalFieldsMap);

        }
        //CRUD + FLS Check
        if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isCreateable()) {
            throw new AuraHandledException('Cannot insert object of type: ' + objectType);
        }

        //if object type is contact, then call helper method
        if(objectType == 'Contact') {
            return RosterComponentControllerHelper.addContactsAndUsers(sObj, generateUser, profileOfUsers);
        }

        Boolean addResult = false;
        try {
            Database.SaveResult sr = Database.insert(sObj);
            addResult =sr.isSuccess();
            if(sr.isSuccess()){
                return true;
            }

        } catch(Exception e ){
            throw new AuraHandledException('Something went wrong: '
                    + e.getMessage());

        }

        return addResult;

    }


    /**
     * Return true or false if it inserted or not
     */
    public virtual Boolean editRecord(String objectType, Map<String, String> fieldMap, String recordId, String rosterSetting){

        fieldMap = removeReadOnlyFields(fieldMap, rosterSetting, OperationType.EDIT);

        sObject sObj = getSObjectParse(objectType, fieldMap);

        sObj.Id = recordId;

        //CRUD + FLS Check
        if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isUpdateable()) {
            throw new AuraHandledException('Cannot update object of type: ' + objectType);
        }
        Boolean editResult = false;
        try {
            Database.SaveResult sr = Database.update(sObj);
            editResult =sr.isSuccess();
            if(sr.isSuccess()) {
                return true;
            }

        } catch(Exception e ){
            throw new AuraHandledException('Something went wrong: '
                    + e.getMessage());
        }

        return editResult;

    }

    private static Map<String,String> removeReadOnlyFields(Map<String,String> fieldMap, String rosterSetting, OperationType rosterOperation) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED  LIMIT 1];

        RosterSettingsWrapper fieldsJSON = (RosterSettingsWrapper) System.JSON.deserialize(rs.Fields_Settings__c, RosterSettingsWrapper.class);

        List<Map<String,String>> listFields = fieldsJSON.fields;

        for(Integer i = 0; i < listFields.size(); i++) {
            if (rosterOperation == OperationType.EDIT) {
                if (listFields[i].get('editable') == 'false') {
                    fieldMap.remove(listFields[i].get('api'));
                }
            }
        }
        return fieldMap;
    }


    public virtual Boolean deleteRecord(String recordId, String objectType){
        //CRUD + FLS Check
        if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isDeletable()) {
            throw new AuraHandledException('Cannot delete object of type: ' + objectType);
        }

        Boolean deleteResult = false;
        try {
            Database.DeleteResult result = Database.delete(recordId);
            deleteResult =result.isSuccess();

            if(result.isSuccess()){
                return true;
            }

        } catch(Exception e ){
            throw new AuraHandledException('Something went wrong: '
                    + e.getMessage());
        }

        return deleteResult;


    }

    public virtual Boolean submitAll(String objectType, List<Object> addList, List<String> deleteList, Object editMap, Map<String, String> additionalFieldsMap){

        Savepoint sp = Database.setSavepoint();

        if(addList != null && addList.size() > 0) {

            Boolean addBoolean = true;

            List<sObject> addListParsed = new List<sObject>();

            for(Integer i = 0; i < addList.size(); i++) {
                Map<String, Object> addListMapping = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(addList[i]));
                Map<String, String> tempMap = new Map<String, String>();

                for (String key : addListMapping.keySet()) {
                    if(!key.contains('__r')) {
                        tempMap.put(key, String.valueOf(addListMapping.get(key)));
                    }
                }

                sObject sObj = getSObjectParse(objectType, tempMap);

                if(additionalFieldsMap != null) {
                    for (String fieldName : additionalFieldsMap.keySet()){
                        sObj.put(fieldName, additionalFieldsMap.get(fieldName));
                    }
                }

                addListParsed.add(sObj);

            }

            //CRUD + FLS Check
            if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isCreateable()) {
                throw new AuraHandledException('Cannot insert object of type: ' + objectType);
            }

            List<Database.SaveResult> results = Database.insert(addListParsed);

            for(Database.SaveResult result : results){
                if(!result.isSuccess()){
                    addBoolean = false;
                    break;
                }
            }

            if(!addBoolean) {
                Database.rollback(sp);
                return false;
            }

        }


        if(editMap != null) {

            Boolean editBoolean = true;

            List<sObject> editList = new List<sObject>();
            Map<String, Object> editMapping = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(editMap));


            for(Id idKey: editMapping.keySet()) {

                Map<String, String> tempMap = new Map<String, String>();
                Map<String, Object> valuesMapping = (Map<String, Object>) editMapping.get(idKey);

                for (String key : valuesMapping.keySet()) {
                    if(!key.contains('__r')) {
                        tempMap.put(key, String.valueOf(valuesMapping.get(key)));
                    }
                }

                sObject sObj = getSObjectParse(objectType, tempMap);
                sObj.put('Id', idKey);

                editList.add(sObj);

            }

            //CRUD + FLS Check
            if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isUpdateable()) {
                throw new AuraHandledException('Cannot insert object of type: ' + objectType);
            }

            List<Database.SaveResult> results = Database.update(editList);

            for(Database.SaveResult result : results){
                if(!result.isSuccess()){
                    editBoolean = false;
                    break;
                }
            }

            if(!editBoolean) {
                Database.rollback(sp);
                return false;
            }

        }

        if(deleteList != null) {

            Boolean deleteBoolean = true;

            List<sObject> deleteListSObjects = new List<sObject>();

            for(Id deleteId : deleteList) {
                sObject sObj = Schema.getGlobalDescribe().get(objectType).newSObject();
                sObj.Id = deleteId;
                deleteListSObjects.add(sObj);
            }

            //CRUD + FLS Check
            if (!Schema.getGlobalDescribe().get(objectType).getDescribe().isDeletable()) {
                throw new AuraHandledException('Cannot insert object of type: ' + objectType);
            }

            List<Database.DeleteResult> results = Database.delete(deleteListSObjects);

            for(Database.DeleteResult result : results){
                if(!result.isSuccess()){
                    deleteBoolean = false;
                    break;
                }
            }

            if(!deleteBoolean) {
                Database.rollback(sp);
                return false;
            }

        }


        return true;

    }


    private static String getDisplayType(String objectType, String fieldAPIName) {

        String fieldType = '';

        Map<String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();

        //TODO null check leadSchema
        Schema.SObjectType leadSchema = schemaMap.get(objectType);
        Map<String, Schema.SObjectField> fieldMap = leadSchema.getDescribe().fields.getMap();

        Schema.SObjectType tempSchema = null;
        Map<String, Schema.SObjectField> tempFieldMap = null;


        if (fieldAPIName.contains('.')) {

            fieldAPIName = fieldAPIName.replace('__r', '__c');
            List<String> fieldNameArr = fieldAPIName.split('[.]');

            if (fieldNameArr.size() < 2) {
                //TODO use custom label
                throw new AuraHandledException('Invalid where field');
            }

            String actualField = fieldNameArr[fieldNameArr.size() - 1];
            String actualObject = fieldNameArr[fieldNameArr.size() - 2];

            tempSchema = schemaMap.get(actualObject);
            if(tempSchema == null) {

                //make it a standard object
                if(actualObject.endsWith('__c')) {
                    actualObject = actualObject.removeEnd('__c');

                    tempSchema = schemaMap.get(actualObject);
                    tempFieldMap = tempSchema.getDescribe().fields.getMap();

                    fieldType = getStringDisplayType(tempFieldMap.get(actualField).getDescribe().getType());
                } else {
                    //TODO replace with label
                    throw new AuraHandledException('Invalid field');
                }

            } else {

                tempFieldMap = tempSchema.getDescribe().fields.getMap();

                fieldType = getStringDisplayType(tempFieldMap.get(actualField).getDescribe().getType());
            }

            if (!tempFieldMap.get(actualField).getDescribe().isAccessible() || (tempFieldMap.get(actualField).getDescribe().encrypted && isNotVAD(UserInfo.getUserId()))) {
                throw new AuraHandledException('Cannot access field: ' + actualField);
            }

        } else {
            fieldType = getStringDisplayType(fieldMap.get(fieldAPIName).getDescribe().getType());

            if (!fieldMap.get(fieldAPIName).getDescribe().isAccessible() || (fieldMap.get(fieldAPIName).getDescribe().encrypted && isNotVAD(UserInfo.getUserId()))) {
                throw new AuraHandledException('Cannot access field: ' + fieldAPIName);
            }


        }

        return fieldType;
    }


    //REMOVE THIS
    private static List<String> getDisplayTypes(String objectType, List<String> fieldAPIs) {

        List<String> fieldTypes = new List<String>();

        Map<String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();

        //TODO null check leadSchema
        Schema.SObjectType leadSchema = schemaMap.get(objectType);
        Map<String, Schema.SObjectField> fieldMap = leadSchema.getDescribe().fields.getMap();

        Schema.SObjectType tempSchema = null;
        Map<String, Schema.SObjectField> tempFieldMap = null;

        for (String fieldAPIName : fieldAPIs) {

            if (fieldAPIName.contains('.')) {

                fieldAPIName = fieldAPIName.replace('__r', '__c');
                List<String> fieldNameArr = fieldAPIName.split('[.]');

                if (fieldNameArr.size() < 2) {
                    //TODO use custom label
                    throw new AuraHandledException('Invalid where field');
                }

                String actualField = fieldNameArr[fieldNameArr.size() - 1];
                String actualObject = fieldNameArr[fieldNameArr.size() - 2];

                tempSchema = schemaMap.get(actualObject);
                if(tempSchema == null) {

                    //make it a standard object
                    if(actualObject.endsWith('__c')) {
                        actualObject = actualObject.removeEnd('__c');

                        tempSchema = schemaMap.get(actualObject);
                        tempFieldMap = tempSchema.getDescribe().fields.getMap();

                        fieldTypes.add(getStringDisplayType(tempFieldMap.get(actualField).getDescribe().getType()));
                    } else {
                        //TODO replace with label
                        throw new AuraHandledException('Invalid field');
                    }

                } else {

                    tempFieldMap = tempSchema.getDescribe().fields.getMap();
                    fieldTypes.add(getStringDisplayType(tempFieldMap.get(actualField).getDescribe().getType()));
                }

                if (!tempFieldMap.get(actualField).getDescribe().isAccessible() || (tempFieldMap.get(actualField).getDescribe().encrypted && isNotVAD(UserInfo.getUserId()))) {
                    throw new AuraHandledException('Cannot access field: ' + actualField);
                }

            } else {
                fieldTypes.add(getStringDisplayType(fieldMap.get(fieldAPIName).getDescribe().getType()));

                if (!fieldMap.get(fieldAPIName).getDescribe().isAccessible() || (fieldMap.get(fieldAPIName).getDescribe().encrypted && isNotVAD(UserInfo.getUserId()))) {
                    throw new AuraHandledException('Cannot access field: ' + fieldAPIName);
                }


            }
        }

        return fieldTypes;
    }


    /**
     * Checks if you have permission to view an encrypted field. This has SOQL in a for loop but the loop is small
     */

    @TestVisible
    private static Boolean isNotVAD(ID userid){
        // check for user Profile if it has VAD enabled
        id pID = UserInfo.getProfileId();
        Boolean isVAD = [SELECT PermissionsViewEncryptedData FROM Profile WHERE ID =: pID].PermissionsViewEncryptedData;
        if (isVAD) {
            return false;
        }

        // check all Permisssion Sets and check if any has VAD enabled
        list<id> psIDs= new list<id>();
        for (PermissionSetAssignment psa : [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId =:userid]){
            psIDs.add(psa.PermissionSetId);
        }
        for (permissionset ps : [SELECT PermissionsViewEncryptedData FROM PermissionSet WHERE id IN :psIDs]){
            if (ps.PermissionsViewEncryptedData) {
                return false;
            }
        }
        return true;
    }
    private static SObject checkAdditionalFieldsMapAccessBeforeSavingTheRecord(String objectType,SObject sObj,Map<String, String> additionalFieldsMap){
        //CRUD + FLS Check
        for (String fieldName : additionalFieldsMap.keySet()){
            String[] s = new String[]{objectType};
            if (!Schema.describeSObjects(s)[0].fields.getMap().get(fieldName).getDescribe().isAccessible() && !Schema.describeSObjects(s)[0].fields.getMap().get(fieldName).getDescribe().isCreateable()) {
                throw new AuraHandledException('Cannot update the field: ' + fieldName);
            }
            sObj.put(fieldName, additionalFieldsMap.get(fieldName));
        }
        return sObj;
    }


    /**
     * This method adds FORMAT() to fields of types like currency
     */
    private static String getFormattedFieldsToDisplay(List<FieldSettingWrapper> fieldSettings, String objectToDisplay) {

        String formattedFieldsToDisplay = '';

        for (Integer i = 0; i < fieldSettings.size(); i++) {
            if(fieldSettings[i].fieldType == 'Currency') {
                formattedFieldsToDisplay += 'FORMAT(' + fieldSettings[i].fieldAPI + ') ' + fieldSettings[i].fieldAPI + ',';
            } else if(fieldSettings[i].fieldType == 'Lookup'){

                String fieldAPI = '';
                Boolean isCustom = Schema.getGlobalDescribe().get(objectToDisplay).getDescribe().isCustom();

                for (Schema.SObjectField currField : Schema.getGlobalDescribe().get(objectToDisplay).getDescribe().fields.getMap().values()) {
                    if (currField.getDescribe().getType() == DisplayType.REFERENCE) {
                        if(currField.getDescribe().getName() == fieldSettings[i].fieldAPI) {

                            if(!isCustom && !currField.getDescribe().isCustom()) {
                                fieldAPI = currField.getDescribe().getReferenceTo().get(0).getDescribe().getName();
                            } else {
                                fieldAPI = currField.getDescribe().getName();
                            }

                            break;
                        }

                    }
                }


                formattedFieldsToDisplay += fieldAPI.replace('__c', '__r') + '.' + fieldSettings[i].specialAttributes.get('lookupDisplayFieldTable') + ',';
            } else {
                formattedFieldsToDisplay += fieldSettings[i].fieldAPI + ',';
            }
        }

        formattedFieldsToDisplay = formattedFieldsToDisplay.removeEnd(',');

        return formattedFieldsToDisplay;
    }

    private static String getStringDisplayType(Schema.DisplayType displayType) {
        String stringDisplayType = '';
        //TODO ADD MORE TYPES
        if(displayType == Schema.DisplayType.STRING || displayType == Schema.DisplayType.ADDRESS || displayType == Schema.DisplayType.URL) {
            stringDisplayType = 'String';
        } else if (displayType == Schema.DisplayType.BOOLEAN) {
            stringDisplayType = 'Boolean';
        } else if(displayType == Schema.DisplayType.EMAIL) {
            stringDisplayType = 'Email';
        } else if(displayType == Schema.DisplayType.DATE) {
            stringDisplayType = 'Date';
        } else if(displayType == Schema.DisplayType.DOUBLE) {
            stringDisplayType = 'Double';
        } else if(displayType == Schema.DisplayType.CURRENCY){
            stringDisplayType = 'Currency';
        } else if(displayType == Schema.DisplayType.DATETIME) {
            stringDisplayType = 'DateTime';
        } else if(displayType == Schema.DisplayType.PERCENT) {
            stringDisplayType = 'Percent';
        } else if(displayType == Schema.DisplayType.PHONE) {
            stringDisplayType = 'Phone';
        } else if(displayType == Schema.DisplayType.PICKLIST) {
            stringDisplayType = 'Picklist';
        } else if(displayType == Schema.DisplayType.TEXTAREA) {
            stringDisplayType = 'TextArea';
        } else if(displayType == Schema.DisplayType.REFERENCE) {
            stringDisplayType = 'Lookup';
        } else if (displayType == Schema.DisplayType.MULTIPICKLIST) {
            stringDisplayType = 'Multipicklist';
        } else {
            stringDisplayType = 'String';
        }
        return stringDisplayType;
    }

    private static sObject getSObjectParse(String objectType, Map<String, String> fieldMap) {

        SObject sObj = Schema.getGlobalDescribe().get(objectType).newSObject();

        //TODO move Schema.getGlobalDescribe to a static private variable and reference that variable everywhere where needed
        SObjectType sObjectTypeConverted = Schema.getGlobalDescribe().get(objectType);
        Map<String,Schema.SObjectField> fields = sObjectTypeConverted.getDescribe().fields.getMap();

        String fieldType = '';

        for(String key : fieldMap.keySet()) {
            //TODO this is unneeded here, you can immediately use the ENUM to do the comparison.
            if (!fields.get(key).getDescribe().isCalculated()) { //This code is used to avoid updates toFormula fields
                //CRUD + FLS Check
                if (!fields.get(key).getDescribe().isUpdateable()) {
                    throw new AuraHandledException('Cannot update field: ' + key);
                }

                fieldType = getStringDisplayType(fields.get(key).getDescribe().getType());

                if (fieldType == 'Boolean') {
                    sObj.put(key, Boolean.valueOf(fieldMap.get(key)));
                } else if (fieldType == 'Multipicklist' || fieldType == 'String' || fieldType == 'Email' || fieldType == 'Phone' || fieldType == 'Picklist' || fieldType == 'TextArea' || fieldType == 'Lookup') {
                    sObj.put(key, fieldMap.get(key));
                } else if ((fieldType == 'Double' || fieldType == 'Percent' || fieldType == 'Currency')) {
                    if (fieldMap.get(key) == '' || fieldMap.get(key) == null) {
                        sObj.put(key, null);
                    } else {
                        sObj.put(key, Decimal.valueOf(fieldMap.get(key)));
                    }
                } else if (fieldType == 'DateTime') {

                    if (fieldMap.get(key) == '' || fieldMap.get(key) == null) {
                        sObj.put(key, null);
                    } else {
                        sObj.put(key, Datetime.valueOf(fieldMap.get(key)));
                    }

                } else if (fieldType == 'Date') {
                    if (fieldMap.get(key) == '' || fieldMap.get(key) == null) {
                        sObj.put(key, null);
                    } else {
                        sObj.put(key, Date.valueOf(fieldMap.get(key)));
                    }
                }
            }
        }

        return sObj;
    }

    //returns query string with usrobj fields parsed
    private static String parseUsrObj(String whereQuery) {

        String userId = UserInfo.getUserId();

        Pattern myPattern = Pattern.compile('(?<=:usrObj[.])[^\\(\\) ]+');

        Matcher myMatcher = MyPattern.matcher(whereQuery);

        List<String> userMatches = new List<String>();

        String userQuery = 'SELECT';

        //should be at least one match since this method is called if there is one
        while(MyMatcher.find()) {
            if (!userMatches.contains(MyMatcher.group())) {
                userQuery += ' ' + MyMatcher.group() + ',';
                userMatches.add(MyMatcher.group());
            }
        }


        userQuery = userQuery.removeEnd(',');
        userQuery += ' FROM User WHERE Id = \'' + userId + '\' LIMIT 1';

        User usrObj = Database.query(userQuery);


        String fieldValue = '';

        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.User.fields.getMap();

        for (String field : userMatches) {

            Schema.DisplayType displayType;

            if (field.contains('.')) {

                //for lookup fields
                Map<String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();
                Schema.SObjectType tempSchema = null;
                Map<String, Schema.SObjectField> tempFieldMap = null;

                field = field.replace('__r', '__c');
                List<String> fieldNameArr = field.split('[.]');

                if (fieldNameArr.size() < 2) {
                    //TODO use custom label
                    throw new AuraHandledException('Invalid where field');
                }

                String actualField = fieldNameArr[fieldNameArr.size() - 1];
                String actualObject = fieldNameArr[fieldNameArr.size() - 2];

                tempSchema = schemaMap.get(actualObject);
                if (tempSchema == null) {

                    //make it a standard object
                    if (actualObject.endsWith('__c')) {
                        actualObject = actualObject.removeEnd('__c');

                        tempSchema = schemaMap.get(actualObject);
                        tempFieldMap = tempSchema.getDescribe().fields.getMap();
                        displayType = tempFieldMap.get(actualField).getDescribe().getType();

                    } else {
                        //TODO replace with label
                        throw new AuraHandledException('Invalid field');
                    }

                } else {

                    tempFieldMap = tempSchema.getDescribe().fields.getMap();
                    displayType = tempFieldMap.get(actualField).getDescribe().getType();

                }

            } else {
                displayType = fieldMap.get(field).getDescribe().getType();
            }

            fieldValue = getFieldValue(usrObj, field, displayType);

            whereQuery = whereQuery.replace(':usrObj.' + field, fieldValue);

        }

        return whereQuery;
    }

    private static String getFieldValue(SObject o, String field, Schema.DisplayType displayType) {

        String valueToReturn = null;

        //used for lookup fields if necessary
        String fieldString = null;
        List<String> fieldSplit = new List<String>();

        if(field.contains('.')) {
            fieldSplit = field.split('\\.');
        }


        if(displayType == Schema.DisplayType.STRING || displayType == Schema.DisplayType.ID || displayType == Schema.DisplayType.REFERENCE || displayType == Schema.DisplayType.EMAIL || displayType == Schema.DisplayType.ADDRESS || displayType == Schema.DisplayType.PHONE) {

            if(!field.contains('.')) {
                valueToReturn = (String) o.get(field);
            } else {

                SObject temp = o;
                fieldString = fieldSplit[fieldSplit.size() - 1];

                //Iterates over multiple lookups like Account.ParentAccount.Id
                for(Integer i = 0; i < fieldSplit.size() - 1; i++) {
                    temp = temp.getSObject(fieldSplit[i]);
                }

                valueToReturn = (String) temp.get(fieldString);
            }

            valueToReturn = '\'' + valueToReturn + '\'';

        } else if (displayType == Schema.DisplayType.BOOLEAN) {

            if(!field.contains('.')) {
                valueToReturn = (Boolean.valueOf(o.get(field))) ? 'true' : 'false';
            } else {

                SObject temp = o;
                fieldString = fieldSplit[fieldSplit.size() - 1];

                //Iterates over multiple lookups like Account.ParentAccount.Id
                for(Integer i = 0; i < fieldSplit.size() - 1; i++) {
                    temp = temp.getSObject(fieldSplit[i]);
                }

                valueToReturn = (Boolean.valueOf(temp.get(fieldString))) ? 'true' : 'false';
            }

        } else if(displayType == Schema.DisplayType.DOUBLE || displayType == Schema.DisplayType.CURRENCY || displayType == Schema.DisplayType.DATETIME || displayType == Schema.DisplayType.PERCENT) {

            if(!field.contains('.')) {
                valueToReturn = String.valueOf(o.get(field));
            } else {

                SObject temp = o;
                fieldString = fieldSplit[fieldSplit.size() - 1];

                //Iterates over multiple lookups like Account.ParentAccount.Id
                for(Integer i = 0; i < fieldSplit.size() - 1; i++) {
                    temp = temp.getSObject(fieldSplit[i]);
                }

                valueToReturn = String.valueOf(temp.get(fieldString));
            }

        } else if(displayType == Schema.DisplayType.DATE) {

            if(!field.contains('.')) {
                valueToReturn = String.valueOf((Date)o.get(field));
            } else {

                SObject temp = o;
                fieldString = fieldSplit[fieldSplit.size() - 1];

                //Iterates over multiple lookups like Account.ParentAccount.Id
                for(Integer i = 0; i < fieldSplit.size() - 1; i++) {
                    temp = temp.getSObject(fieldSplit[i]);
                }

                valueToReturn = String.valueOf((Date)temp.get(fieldString));
            }
        }


        return valueToReturn;
    }

    private static String getDateFormat() {
        Date testDate = date.newInstance(2000, 1, 2);
        if (testDate.format() == '02/01/2000' || testDate.format() == '2/1/2000') {
            return 'DD/MM/YYYY';
        } else if (testDate.format() == '2000/01/02' || testDate.format() == '2000/1/2') {
            return 'YYYY/MM/DD';
        }
        return 'MM/DD/YYYY';
    }


    @TestVisible
    public class RosterWrapper{

        @AuraEnabled
        public String rosterTitle;

        @AuraEnabled
        public String profileOfUsers;

        @AuraEnabled
        public Boolean canEdit;

        @AuraEnabled
        public List<FieldSettingWrapper> fieldSettings;

        @AuraEnabled
        public List<String> fieldAPIs;

        @AuraEnabled
        public List<String> fieldTypes;

        @AuraEnabled
        public String richTextAbove;

        @AuraEnabled
        public String richTextBelow;

        @AuraEnabled
        public String textBelowButton;

        @AuraEnabled
        public Boolean showAddButton;

        @AuraEnabled
        public String addButtonText;

        @AuraEnabled
        public String allAtOnceText;

        @AuraEnabled
        public String resultsJSON;

        @AuraEnabled
        public String objectToDisplay;

        @AuraEnabled
        public Boolean generateUser;

        @AuraEnabled
        public Map<String, String> dependentPicklistMap;

        @AuraEnabled
        public List<String> hiddenControllingPicklists;

        @AuraEnabled
        public String parentId;

        @AuraEnabled
        public Map<String, String> additionalFieldsMap;

        @AuraEnabled
        public Map<String, List<String>> hiddenControllingPicklistToValues;

        @AuraEnabled
        public Boolean deletableRow;

        @AuraEnabled
        public Boolean allAtOnce;

        @AuraEnabled
        public String emptyTableMessage;

        @AuraEnabled
        public Boolean highlightEdits;

        @AuraEnabled
        public String rosterConfigurationSettings;

        @AuraEnabled
        public Integer version;

        @AuraEnabled
        public String dateFormat;

        @AuraEnabled
        public String sortField;

        @AuraEnabled
        public String sortDirection;

        @AuraEnabled
        public TileViewSettingsWrapper tileViewSettings;

    }

    private class FieldSettingsJSON {
        public String sortField;
        public String sortDirection;
        public List<Map<String, String>> fields;
        public TileViewSettingsWrapper tileView;
    }

    @TestVisible
    private class FieldSettingWrapper {

        @AuraEnabled
        public Boolean editable;

        @AuraEnabled
        public Boolean required;

        @AuraEnabled
        public String header;

        @AuraEnabled
        public String fieldAPI;

        @AuraEnabled
        public String fieldType;

        @AuraEnabled
        public String helpText;

        @AuraEnabled
        public String useType;

        @AuraEnabled
        public String inputType;

        @AuraEnabled
        public Map<String, String> specialAttributes;

        @AuraEnabled
        public String step;
    }

    @TestVisible
    private class FieldSetWrapper {

        @AuraEnabled
        public Boolean required;

        @AuraEnabled
        public String fieldLabel;

        @AuraEnabled
        public String fieldAPI;

        @AuraEnabled
        public String fieldType;

        @AuraEnabled
        public Map<String, String> specialAttributes;

    }

    @TestVisible
    private class TileViewSettingsWrapper {

        @AuraEnabled
        public String displaySelected;

        @AuraEnabled
        public String numberOfTilesPerPage;

        @AuraEnabled
        public List<String> filterFields;

        @AuraEnabled
        public List<String> sortByFields;

        @AuraEnabled
        public List<FieldLabelsObjSelected> fieldLabelsObjSelected;

        @AuraEnabled
        public String templateRichText;
    }

    @TestVisible
    private class FieldLabelsObjSelected {
        @AuraEnabled
        public String apiName;
        @AuraEnabled
        public Boolean showFieldLabel;
        @AuraEnabled
        public Boolean showFieldWhenEmpty;
        @AuraEnabled
        public String emptyPlaceHolderText;
    }

    private enum OperationType {
        ADD,
        EDIT
    }

    private class RosterSettingsWrapper {
        private final List<Map<String,String>> fields;
        private final String sortField;
        private final String sortDirection;

        private RosterSettingsWrapper() {}
    }
}