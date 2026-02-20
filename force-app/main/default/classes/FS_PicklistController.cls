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
 * @description The controller for the FS_Picklist component
 */
public with sharing class FS_PicklistController {
    /**
     * Gets the picklist information as a JSON String
     * @param objectApiName - the api name of the object that the picklist is one
     * @param fieldApiName - the api name of the picklist field on the object.
     *
     * @return - the picklist information as a JSON string.
     */
    private static String getPicklistJSONString(String objectApiName, String fieldApiName) {
        Map<String, Schema.SObjectType> sObjectsMap = Schema.getGlobalDescribe();
        if (!sObjectsMap.containsKey(objectApiName)) {
            return '';
        }
        
        Map<String, Schema.SObjectField> fieldMap = sObjectsMap.get(objectApiName).getDescribe().fields.getMap();
        
        if (fieldMap.containsKey(fieldApiName)) {
            List<Schema.PicklistEntry> fieldValues = fieldMap.get(fieldApiName).getDescribe().picklistValues;
            return JSON.serialize(fieldValues);
        }
        return '';
    }

    /**
     * Get the picklist values as a string. For now it calls the getPicklistJSONString
     * @param customSettingName - unused right now
     * @param objectApiName - the api name of the object that the picklist is one
     * @param fieldApiName - the api name of the picklist field on the object.
     * @param objJSONString - unused right now
     *
     * @return - the picklist information as a JSON string.
     */
    @AuraEnabled
    public static String getPicklistValues(String customSettingName, String objectApiName,
                                           String fieldApiName, String objJSONString) {
                                               return getPicklistJSONString(objectApiName, fieldApiName);
                                           }


   /*

   // TODO support this method and remove the getPicklistValues(String customSettingName, String objectApiName, String fieldApiName, String objJSONString) above
   @AuraEnabled
    public static String getPicklistValues(String customSettingName, String objectApiName,
            String fieldApiName, String objJSONString) {

        Object obj = JSON.deserializeUntyped(objJSONString);

        //TODO feature enhancement - support PicklistControllerSecurity interface

        if(customSettingName != null && customSettingName != '') {
            // See if users can view the requested fields
            // Get custom setting
            List<Picklist_Settings__mdt> picklistSettings = [
                    SELECT Allowed_Object_API_Names__c,
                            Allowed_Field_API_Names__c,
                            Security_Class__c
                    FROM Picklist_Settings__mdt
                    WHERE Label = :customSettingName
            ];


            if(picklistSettings.size() > 0){


                if(picklistSettings.get(0).Allowed_Object_API_Names__c != null
                        && picklistSettings.get(0).Allowed_Field_API_Names__c != null) {

                    List<String> allowedObjects = picklistSettings.get(0).Allowed_Object_API_Names__c.split(',');
                    List<String> allowedFields = picklistSettings.get(0).Allowed_Field_API_Names__c.split(',');

                    Boolean foundAllowedObject = false;
                    Boolean foundAllowedField = false;
                    for(String currObject : allowedObjects) {
                        if(currObject.trim() == objectApiName) {
                            foundAllowedObject = true;
                            break;
                        }
                    }

                    for(String currField : allowedFields) {
                        if(currField.trim() == fieldApiName) {
                            foundAllowedField = true;
                            break;
                        }
                    }

                    if(foundAllowedObject && foundAllowedField) {
                        return getPicklistJSONString(objectApiName, fieldApiName);
                    }
                } else if(picklistSettings.get(0).Security_Class__c != null) {
                    Type t = null;
                    List<String> securityClassPieces = picklistSettings.get(0).Security_Class__c.split('__');
                    if(securityClassPieces.size() == 2) {
                        t = Type.forName(securityClassPieces[0], securityClassPieces[1]);
                    } else {
                        t = Type.forName(picklistSettings.get(0).Security_Class__c);
                    }
                    PicklistControllerSecurity security = (PicklistControllerSecurity) t.newInstance();

                    if(security.canAccess(obj, objectApiName, fieldApiName)) {
                        return getPicklistJSONString(objectApiName, fieldApiName);
                    }
                }

            }
        }

        return '';
    }
*/
   
}