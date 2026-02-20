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
public class FS_LookupControllerTest {
    //lookup single account from exact name
    @IsTest
    static void testGetResults1() {
        String testName = 'lookupControllerTestName';
        Account acc = new Account(Name = testName);
        insert acc;

        Test.startTest();
        List<SObject> results = FS_LookupController.getResults('Account', testName);
        System.assertEquals(testName, results[0].get('Name'));
        Test.stopTest();
    }

    //lookup single account from partial name
    @IsTest
    static void testGetResults2() {
        String testName = 'lookupControllerTestName12345';
        Account acc = new Account(Name = testName);
        insert acc;

        Test.startTest();
        List<SObject> results = FS_LookupController.getResults('Account', 'lookupControllerTestName');
        System.assertEquals(testName, results[0].get('Name'));
        Test.stopTest();
    }

    //lookup multiple accounts from partial name
    @IsTest
    static void testGetResults3() {
        String testName1 = 'lookupControllerTestName001';
        String testName2 = 'lookupControllerTestName353';
        String testName3 = 'lookupControllerTestName794';
        Account acc1 = new Account(Name = testName1);
        Account acc2 = new Account(Name = testName2);
        Account acc3 = new Account(Name = testName3);
        insert acc1;
        insert acc2;
        insert acc3;

        Test.startTest();
        List<SObject> results = FS_LookupController.getResults('Account', 'lookupControllerTestName');
        System.assertEquals(3, results.size());
        System.assert(results.contains(acc1));
        System.assert(results.contains(acc2));
        System.assert(results.contains(acc3));
    }

    //lookup non-existent account
    @IsTest
    static void testGetResults4() {
        String testName = 'lookupControllerTestNameDoesNotExist';

        Test.startTest();
        List<SObject> results = FS_LookupController.getResults('Account', testName);
        System.assertEquals(0, results.size());
    }

    //lookup name from id
    @IsTest
    static void testGetRecordFromId() {
        String testName = 'lookupControllerTestName';
        Account acc = new Account(Name = testName);
        insert acc;
        Id accId = acc.Id;

        Test.startTest();
        SObject result = FS_LookupController.getRecordFromId('Account', accId);
        System.assertEquals(testName, result.get('Name'));
        Test.stopTest();
    }
}