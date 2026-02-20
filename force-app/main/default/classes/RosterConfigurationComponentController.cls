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
 * @description Controller class for the RosterConfigurationComponent.
  * Handles displaying information from the Roster Setting record and for saving information back to the Roster Setting record.
 */
public with sharing class RosterConfigurationComponentController {

    @AuraEnabled
    public static String getConfigurationSettings(String rosterSettingId){
        Roster_Setting__c setting = [SELECT Id, Roster_Configuration_Settings__c FROM Roster_Setting__c WHERE Id = :rosterSettingId WITH SECURITY_ENFORCED ];

        if(setting.Roster_Configuration_Settings__c == '' || setting.Roster_Configuration_Settings__c == null) {
            return '';
        }

        return setting.Roster_Configuration_Settings__c;
    }

    @AuraEnabled
    public static Boolean saveConfigurationSettings(String rosterSettingId, String settings){
        Roster_Setting__c updatedRosterSetting = new Roster_Setting__c(Id = rosterSettingId);
        updatedRosterSetting.Roster_Configuration_Settings__c = settings;

        Database.SaveResult sr = Database.update(updatedRosterSetting);

        return sr.isSuccess();
    }

}