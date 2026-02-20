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
 * @description Virtual security class for SimpleSOQLQueryBuilder
 */

global virtual class SOQLQueryBuilderSecurity {
    private SOQLQueryBuilderSetting__mdt setting;

    // Cant use constructors since SF dosnt support this with Type.newInstance :(
//    global SOQLQueryBuilderSecurity(SOQLQueryBuilderSetting__mdt setting) {
//        this.setting = setting;
//    }

    /**
     * @description please ensure you have called this before proceeding! Otherwise all other methods will throw
     * exceptions
     *
     * @param setting is SOQLQueryBuilderSetting__mdt setting
     */
    global virtual void setSetting(SOQLQueryBuilderSetting__mdt setting) {
        this.setting = setting;
    }

    /**
     * @description Returns a positive integer with the max allowed size
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return Maximum Limit
     */
    global virtual Integer getMaxAllowedLimit(Map<String, String> otherSettings) {
        return Integer.valueOf(setting.Max_Allowed_Limit__c);
    }

    /**
     * @description Returns a comma separated list of strings that contains the field api names
     * to be allowed in the select portion of the query
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return Comma separated list of  API Names Allowed to be queried.
     */
    global virtual String getSelectFieldsAllowed(Map<String, String> otherSettings) {
        return setting.Select_Fields_Allowed__c;
    }


    /**
     * @description Return true you want to restrict the select fields to the select fields allowed list.
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return Check if you want to restrict the select fields to the select fields allowed list.
     */
    global virtual Boolean getRestrictSelectFieldsToAllowedList(Map<String, String> otherSettings) {
        return setting.Restrict_Select_Fields_To_Allowed_List__c;
    }

    /**
     * @description Returns the Map<String, String> to run the query on (The Map<String, String> name in the FROM Clause)
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return The object name in the FROM Clause
     */
    global virtual String getObjectAPIName(Map<String, String> otherSettings) {
        return setting.Object_Name__c;
    }

    /**
     * @description Return a comma separated string of API Name allowed in where clause
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return Comma separated list of API Name allowed in where clause.
     */
    global virtual String getWhereFieldsAllowed(Map<String, String> otherSettings) {
        return setting.Where_Fields_Allowed__c;
    }

    /**
     * @description Return true if you want to restrict the where fields to the where fields allowed list.
     *
     * @param otherSettings any additional fields that may be needed.
     *
     * @return Check if you want to restrict the where fields to the where fields allowed list.
     */
    global virtual Boolean getRestrictWhereFieldsToAllowedList(Map<String, String> otherSettings) {
        return setting.Restrict_Where_Fields_To_Allowed_List__c;
    }

    /**
     *
     * @description Returns any additional filters that you wish to place on the WHERE part of the query. These are AND-ed to the
     * original query.
     * @param otherSettings any additional fields that may be needed
     *
     * @return empty
     */
    global virtual String getAdditionalWhereFilters(Map<String, Object> otherSettings) {
        return '';
    }

    /**
      *
      * @description Returns any additional filters that you wish to place on the WHERE part of the query. These are OR-ed to the
      * original query. Therefore it can include more records than the original query. Be careful with this method
      * as it does not exclude records like the above method.
      * @param otherSettings any additional fields that may be needed
      *
      * @return empty
      */
    global virtual String getAdditionalWhereORFilters(Map<String, Object> otherSettings) {
        return '';
    }
}