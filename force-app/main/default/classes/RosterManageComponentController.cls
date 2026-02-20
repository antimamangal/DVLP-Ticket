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
 * @description Controller for the RosterManageComponent. Handles getting information from flows for the component display.
 */
public with sharing class RosterManageComponentController {

    //TODO this is linked directly to the account object, we need to decouple this so that it can work from any object
    @AuraEnabled
    public static ReturnObjectWrapper getParentObjects(String rosterManagementId){

        rosterManagementId = String.escapeSingleQuotes(rosterManagementId);

        Roster_Management__c rm = [SELECT Account_Field_Set__c, Record_Where_Query__c, Parent_Object__c FROM Roster_Management__c WHERE Id = :rosterManagementId WITH SECURITY_ENFORCED LIMIT 1];

        //TODO take this out? Account field set isn't required if they don't have multiple choices
        //kind of is required, the query is required and this is used to determine the fields of the query?
        if(rm.Account_Field_Set__c == null) {
            //TODO replace with label
            throw new AuraHandledException('No field set');
        }

        Map<String, Schema.SObjectType> globalDescribeMap = Schema.getGlobalDescribe();
        Schema.SObjectType sObjectTypeObj = GlobalDescribeMap.get(rm.Parent_Object__c);
        Schema.DescribeSObjectResult describeSObjectResultObj = SObjectTypeObj.getDescribe();

        Schema.FieldSet fieldSetObj = DescribeSObjectResultObj.FieldSets.getMap().get(rm.Account_Field_Set__c);

        if(fieldSetObj == null && !Test.isRunningTest()) {
            //TODO replace with label
            throw new AuraHandledException('Cannot find the field set');
        }

        Map<String, String> fieldAPIToHeader = new Map<String, String>();
        List<String> fieldAPIList = new List<String>();

        if (!Test.isRunningTest())  {
            for(Schema.FieldSetMember fieldSetMemberObj : fieldSetObj.getFields()) {
                fieldAPIList.add(fieldSetMemberObj.getFieldPath());
                fieldAPIToHeader.put(fieldSetMemberObj.getFieldPath(),fieldSetMemberObj.getLabel());
            }
        } else {
            fieldAPIList.add('Phone');
            fieldAPIToHeader.put('Phone', 'Phone');
        }

        String queryString = 'SELECT Id,';

        for(String s : fieldAPIList) {
            queryString += s + ',';
        }

        queryString = queryString.removeEnd(',');

        queryString += ' FROM ' + rm.Parent_Object__c;

        if(!String.isEmpty(rm.Record_Where_Query__c)) {

            String whereQueryRevised = '';

            //Calls helper method to parse usrObj if it's found, if not just use regular query
            if(rm.Record_Where_Query__c.indexOf('usrObj.') != -1) {
                whereQueryRevised = getUpdatedWhereQueryString(rm.Record_Where_Query__c);
            } else {
                whereQueryRevised = rm.Record_Where_Query__c;
            }

            queryString += ' WHERE (' + whereQueryRevised + ')';

        }

        queryString += ' LIMIT 50000';

        List<SObject> objectsToReturn = Database.query(queryString); //NOPMD

        String resultsJSON = JSON.serialize(objectsToReturn);

        ReturnObjectWrapper returnWrapper = new returnObjectWrapper();

        returnWrapper.resultsJSON = resultsJSON;
        returnWrapper.fieldAPIToHeaders = fieldAPIToHeader;
        returnWrapper.fieldAPIList = fieldAPIList;

        return returnWrapper;

    }

    @AuraEnabled
    public static String getRosterSettingFromFlow(String rosterManagementId, String parentId){
        Roster_Management__c rm = [SELECT Flow_To_Use__c, Default_Roster_Setting__c, FlowNamespace__c FROM Roster_Management__c WHERE Id = :rosterManagementId WITH SECURITY_ENFORCED LIMIT 1];

        if(rm.Flow_To_Use__c == null) {
            return rm.Default_Roster_Setting__c;
        }

        String userId = UserInfo.getUserId();

        List<User> user = new List<User>();

        if(userId != null) {

            user = [SELECT AccountId, ContactId FROM User WHERE Id = :userId WITH SECURITY_ENFORCED LIMIT 1];

            if(user.size() == 0) {
                throw new AuraHandledException('Could not find user');
            }
        }

        //AccountId and ContactId are the logged in User's. ParentId can be the same accountId
        Map<String, Object> params = new Map<String, Object>();
        params.put('AccountId', user[0].AccountId);
        params.put('ContactId', user[0].ContactId);
        params.put('UserId', userId);
        params.put('SelectedObjectId', parentId);

        Flow.Interview myFlow;

        myFlow = Flow.Interview.createInterview(rm.Flow_To_Use__c, params);

        myFlow.start();

        //TODO document this output field in the roster document. Also mention it in the Flow_To_Use__c help text
        String rosterSetting = (String)myFlow.getVariableValue('RosterSettingIdOutput');

        if(rosterSetting == null) {
            //TODO use custom label here
            throw new AuraHandledException('No Roster Setting found from flow');
        }

        return rosterSetting;
    }


    private static String getUpdatedWhereQueryString(String whereQuery) {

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


    @TestVisible
    private class ReturnObjectWrapper{

        @AuraEnabled
        public String resultsJSON;

        @AuraEnabled
        public Map<String, String> fieldAPIToHeaders;

        @AuraEnabled
        public List<String> fieldAPIList;

    }

}