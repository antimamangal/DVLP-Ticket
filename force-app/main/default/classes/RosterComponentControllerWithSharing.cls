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
 *@description If the Roster Setting → Sharing Control is set to “With Sharing” or if it is blank,
 * this class is used.  This class' sharing setting is  with sharing .
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RosterComponentControllerWithSharing extends RosterUtilClass{
    public override RosterWrapper tableCreation(String rosterSetting, String parentId, String recordParamId){
        return super.tableCreation( rosterSetting,  parentId,  recordParamId);
    }
    public override Boolean addRecord(String objectType, Map<String, String> fieldMap, Boolean generateUser, String parentId, String profileOfUsers, Map<String, String> additionalFieldsMap, String rosterSetting) {
        return super.addRecord( objectType, fieldMap, generateUser,  parentId, profileOfUsers,  additionalFieldsMap, rosterSetting);
    }
    public override Boolean editRecord(String objectType, Map<String, String> fieldMap, String recordId, String rosterSetting){
        return super.editRecord( objectType, fieldMap, recordId, rosterSetting);
    }
    public override Boolean deleteRecord(String recordId, String objectType){
        return super.deleteRecord(recordId,objectType);
    }
    public override Boolean submitAll(String objectType, List<Object> addList, List<String> deleteList, Object editMap, Map<String, String> additionalFieldsMap){
        return super.submitAll(objectType,  addList,  deleteList,  editMap, additionalFieldsMap);
    }
}