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
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public with sharing class FS_PicklistControllerTest {
    private static final String CUSTOM_SETTING_NAME = 'TestPicklistSetting';

    @IsTest
    public static void testGetPicklistValues() {
        String result = FS_PicklistController.getPicklistValues(CUSTOM_SETTING_NAME, 'Contact', 'Salutation', JSON.serialize(''));

        System.assert(result.length() > 1);

    }
}