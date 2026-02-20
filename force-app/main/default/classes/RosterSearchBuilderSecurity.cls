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
 * @description It is Used in searching. Allows the Search controller to get the appropriate fields when searching.
 */
public with sharing class RosterSearchBuilderSecurity extends SOQLQueryBuilderSecurity{

    public override String getSelectFieldsAllowed(Map<String, String> otherSettings){
        return otherSettings.get('selectFieldsAllowed');
    }

    public override Boolean getRestrictSelectFieldsToAllowedList(Map<String, String> otherSettings){
        return true;
    }

    public override String getObjectAPIName(Map<String, String> otherSettings){
        String toReturn = '';

        for (Schema.SObjectField currField : Schema.getGlobalDescribe().get(otherSettings.get('objectToDisplay')).getDescribe().fields.getMap().values()) {
            if (currField.getDescribe().getType() == DisplayType.REFERENCE) {
                if(currField.getDescribe().getName() == otherSettings.get('apiName')) {
                    toReturn = currField.getDescribe().getReferenceTo().get(0).getDescribe().getName();
                    break;
                }

            }
        }

        return toReturn;
    }

    public override String getWhereFieldsAllowed(Map<String, String> otherSettings){
        return otherSettings.get('whereFieldsAllowed');
    }

    public override Boolean getRestrictWhereFieldsToAllowedList(Map<String, String> otherSettings) {
        return true;
    }

    public override String getAdditionalWhereFilters(Map<String, Object> otherSettingsIn) {
        Map<String, String> otherSettings = (Map<String, String>) otherSettingsIn;

        if(otherSettings.get('whereFilter') != null) {
            return otherSettings.get('whereFilter');
        }

        return null;
    }

    public override String getAdditionalWhereORFilters(Map<String, Object> otherSettingsIn) {
        Map<String, String> otherSettings = (Map<String, String>) otherSettingsIn;

        if(otherSettings.get('whereFilterOr') != null) {
            return otherSettings.get('whereFilterOr');
        }

        return null;
    }


}