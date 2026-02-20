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
 * @description Apex Controller for Field Set component. Responsible for querying information about fields related to the Object to Display
 * on the Roster Setting and for writing data back to the Roster Setting → Field Setting field
 */
public with sharing class FieldsSetupController {

//    private static final String TILE_DISPLAY_TYPE = 'Tile';

    @AuraEnabled
    public static FieldSetupWrapper getFieldsJSON(String rosterSettingId){

        FieldSetupWrapper fieldSetup = new FieldSetupWrapper();

        Roster_Setting__c rs = [SELECT Id, Fields_Settings__c, Object_to_Display__c, FS_Display_Type__c FROM Roster_Setting__c WHERE Id = :rosterSettingId WITH SECURITY_ENFORCED LIMIT 1];

        fieldSetup.fieldsSetting = rs.Fields_Settings__c;
        List<Map<String,String>> fieldNameWithAPINames = new List<Map<String,String>>();
        fieldNameWithAPINames.add(new Map<String, String>{'API'=>'','Label'=> '--None--'});
        String[] objectType = new String[]{rs.Object_to_Display__c};
        Map<String, Schema.SObjectField> mapOfDesiredObject = Schema.describeSObjects(objectType)[0].fields.getMap();
        for(Schema.SObjectField sObjectField : mapOfDesiredObject.values())
        {
            Schema.DescribeFieldResult field = sObjectField.getDescribe();
            fieldNameWithAPINames.add(new Map<String, String>{'API'=>field.getName(),'Label'=> field.getLabel()+' ' +'('+field.getName()+')'});
        }
        if(!fieldNameWithAPINames.isEmpty()){
            fieldSetup.fieldNameWithAPINames= fieldNameWithAPINames;
        }
        Schema.SObjectType leadSchema = Schema.getGlobalDescribe().get(rs.Object_to_Display__c);
        if(leadSchema == null) {
            throw new AuraHandledException('Object to Display is not valid');
        }

        Map<String, Schema.SObjectField> fieldMap = leadSchema.getDescribe().fields.getMap();
        Map<String, String> fieldTypes = new Map<String, String>();

        for(String field : fieldMap.keySet()) {
            Schema.DisplayType objType = fieldMap.get(field).getDescribe().getType();

            if(objType == Schema.DisplayType.STRING) {
                fieldTypes.put(field, 'String');
            } else if(objType == Schema.DisplayType.PICKLIST) {
                fieldTypes.put(field, 'Picklist');
            } else if(objType == Schema.DisplayType.MULTIPICKLIST) {
                fieldTypes.put(field, 'Multipicklist');
            } else if(objType == Schema.DisplayType.BOOLEAN) {
                fieldTypes.put(field, 'Boolean');
            } else if(objType == Schema.DisplayType.REFERENCE) {
                fieldTypes.put(field, 'Lookup');
            } else {
                fieldTypes.put(field, 'Other');
            }

        }

        fieldSetup.fieldTypes = fieldTypes;
        fieldSetup.displayType = rs.FS_Display_Type__c;

        return fieldSetup;
    }
    /**
     * @param rosterSettingId is the Created Roster setting record Id
     * @param fieldsJSON is Json Format of Fields which need to be displayed on the Roster to create/Update functionality
     *
     * @return If it success It will return True otherwise false.
     */
    @AuraEnabled
    public static Boolean setFieldsJSON(String rosterSettingId, String fieldsJSON){
        Roster_Setting__c updatedRosterSetting = new Roster_Setting__c(Id = rosterSettingId);
        updatedRosterSetting.Fields_Settings__c = fieldsJSON;

        Database.SaveResult sr = Database.update(updatedRosterSetting);

        return sr.isSuccess();
    }

    @TestVisible
    private class FieldSetupWrapper {

        @AuraEnabled
        public String fieldsSetting;

        @AuraEnabled
        public Map<String, String> fieldTypes;

        @AuraEnabled
        public List<Map<String, String>> fieldNameWithAPINames;

        @AuraEnabled
        public String displayType;
    }

}