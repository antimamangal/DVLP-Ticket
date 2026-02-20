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
 * @description Controller for the RosterComponent. It gives information that the component needs to
 * render the roster as well as handle’s creates/edits/deletes to records
 */
public with sharing class RosterComponentController {
    private static final String WITHOUT_SHARING_STRING = 'Without Sharing';

    /**
     * @param rosterSetting is the Created Roster setting record Id
     * @param parentId is parentId
     * @param recordParamId is recordParamId
     *
     * @return It will return the roster with Table
     */
    @AuraEnabled
    public static RosterUtilClass.RosterWrapper tableCreation(String rosterSetting, String parentId, String recordParamId) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED LIMIT 1];
        RosterUtilClass.RosterWrapper roster = new RosterUtilClass.RosterWrapper();
        if (rs.FS_Sharing_Control__c == WITHOUT_SHARING_STRING) {
            roster = new RosterComponentControllerWOut().tableCreation(rosterSetting, parentId, recordParamId);
        } else {
            roster = new RosterComponentControllerWithSharing().tableCreation(rosterSetting, parentId, recordParamId);
        }
        return roster;
    }
    /**
     * @param fieldMap is map of fields which are given on the Roster Setting record
     * @param parentId  is parentId
     * @param additionalFieldsMap is the Map of fields which are given on the Roster Setting record
     * @param rosterSetting is the created Roster setting Id
     *
     * @return It will create record and returns the Boolean response if it is successfully created or No.
     */
    @AuraEnabled
    public static Boolean addRecord( Map<String, String> fieldMap, String parentId,  Map<String, String> additionalFieldsMap, String rosterSetting) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED LIMIT 1];
        Boolean returnResponse;
        if (rs.FS_Sharing_Control__c == WITHOUT_SHARING_STRING) {
            returnResponse = new RosterComponentControllerWOut().addRecord(rs.Object_to_Display__c, fieldMap, rs.Generate_User__c, parentId, rs.Profile_of_Users__c, additionalFieldsMap, rosterSetting);
        } else {
            returnResponse = new RosterComponentControllerWithSharing().addRecord(rs.Object_to_Display__c, fieldMap, rs.Generate_User__c, parentId, rs.Profile_of_Users__c, additionalFieldsMap, rosterSetting);
        }
        return returnResponse;

    }
    /**
      * @param fieldMap is map of fields which are given on the Roster Setting record
      * @param rosterSetting is the created Roster setting Id
      *
      * @return It will update record and returns the Boolean response if it is successfully updated or No.
      */
    @AuraEnabled
    public static Boolean editRecord( Map<String, String> fieldMap, String recordId, String rosterSetting) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED  LIMIT 1];

        Boolean returnResponse;
        if (rs.FS_Sharing_Control__c == WITHOUT_SHARING_STRING) {
            returnResponse = new RosterComponentControllerWOut().editRecord(rs.Object_to_Display__c, fieldMap, recordId, rosterSetting);
        } else {
            returnResponse = new RosterComponentControllerWithSharing().editRecord(rs.Object_to_Display__c, fieldMap, recordId, rosterSetting);
        }
        return returnResponse;
    }
    /**
    * @param fieldMap is map of fields which are given on the Roster Setting record
    * @param rosterSetting is the created Roster setting Id
    *
    * @return It will delete record and returns the Boolean response if it is successfully deleted or No.
    */
    @AuraEnabled
    public static Boolean deleteRecord(String recordId, String rosterSetting) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED  LIMIT 1];

        Boolean returnResponse;
        if (rs.FS_Sharing_Control__c == WITHOUT_SHARING_STRING) {
            returnResponse = new RosterComponentControllerWOut().deleteRecord(recordId, rs.Object_to_Display__c);
        } else {
            returnResponse = new RosterComponentControllerWithSharing().deleteRecord(recordId, rs.Object_to_Display__c);
        }
        return returnResponse;
    }

    @AuraEnabled
    public static Boolean submitAll(List<Object> addList, List<String> deleteList, Object editMap, Map<String, String> additionalFieldsMap, String rosterSetting) {
        rosterSetting = String.escapeSingleQuotes(rosterSetting);
        Roster_Setting__c rs = [SELECT Id, Additional_Fields__c,FS_Sharing_Control__c, Fields_Settings__c, User_View_Restriction_Query__c, User_Edit_Restriction_Query__c, Deletable_Row__c, Where_Query__c, Object_to_Display__c, Add_Record_Button_Text__c, Roster_Title__c, Rich_Text_Above_Roster_List__c, Rich_Text_Below_Roster_List__c, Show_Add_Record_Button__c, Rich_Text_After_Submit_Button__c, Generate_User__c, Profile_of_Users__c, All_at_Once__c, All_at_Once_Text__c, Highlight_Edits__c, Empty_Table_Message__c, Roster_Configuration_Settings__c, Version__c FROM Roster_Setting__c WHERE Id = :rosterSetting WITH SECURITY_ENFORCED  LIMIT 1];

        Boolean returnResponse;
        if (rs.FS_Sharing_Control__c == WITHOUT_SHARING_STRING) {
            returnResponse = new RosterComponentControllerWOut().submitAll(rs.Object_to_Display__c, addList, deleteList, editMap, additionalFieldsMap);
        } else {
            returnResponse = new RosterComponentControllerWithSharing().submitAll(rs.Object_to_Display__c, addList, deleteList, editMap, additionalFieldsMap);
        }
        return returnResponse;

    }

}