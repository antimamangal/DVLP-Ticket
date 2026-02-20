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
public with sharing class FS_FieldSetMemberTest {
    @IsTest
    private static void testGetResults1() {
        List<Schema.FieldSetMember> fields =
                Schema.SObjectType.Contact.fieldSets.getMap().get('FS_Contact_Information').getFields();
        Test.startTest();
        List<FS_FieldSetMember> fsList = new List<FS_FieldSetMember>();
        for (Schema.FieldSetMember f : fields) {
            fsList.add(new FS_FieldSetMember(f, 'Contact'));
        }
        System.assertEquals(fsList.size(), fields.size());
        Test.stopTest();
    }
}