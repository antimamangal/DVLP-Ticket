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
@IsTest
private class FS_FormStateCountryPicklistTest {
    @IsTest
    private static void testCountryState() {
        String result = FS_FormStateCountryPicklist.getJSONCountriesAndStates();
        Map<String, Object> m = (Map<String, Object>) JSON.deserializeUntyped(result);
        System.assert(m.get('United States') != null);
    }
}