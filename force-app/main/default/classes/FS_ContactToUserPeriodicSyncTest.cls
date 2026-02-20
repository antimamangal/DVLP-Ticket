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
public without sharing class FS_ContactToUserPeriodicSyncTest {

    private static final String PROFILE = 'Fonteva 	Customer Community Login User';
    private static final String LIVE_PROFILE = 'Fonteva Customer Community Login';
    public static Boolean runCallOut = false;

    @IsTest
    private static void testUpdatingContact_ExpectUserUpdated() {
        runCallOut = false;
        Profile p;
        Account acc = new Account(Name = 'Test fusionSpan Account');
        insert acc;

        Contact con = new Contact(FirstName = 'Test',
                LastName = 'Fusionspan',
                AccountId = acc.Id,
                Email = 'test@example.com',
                MailingCountry = 'United States');
        insert con;

        try {
            p = [SELECT Id FROM Profile WHERE Name = :PROFILE];

        } catch (Exception e) {
            p = [SELECT Id FROM Profile WHERE Name = :LIVE_PROFILE];
        }

        User testUser = new User(
                FirstName = 'Test',
                LastName = 'fusionSpan',
                Email = 'test@example.com',
                Username = 'test@example.com',
                Alias = 'test',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                ContactId = con.Id
        );
        insert testUser;

        con.Email = 'test234@example.com';
        update con;

        Test.startTest();
//        Database.executeBatch(new FS_UpdateUserFormulaFields());
        FS_ContactToUserPeriodicSync sched = new FS_ContactToUserPeriodicSync();
        FS_ContactToUserPeriodicSync.fieldMappings = null;
        String cron = '0 0 23 * * ?';
        System.schedule('Test Sched', cron, sched);
        sched.execute(null);
        Test.stopTest();

        User usr = [SELECT Id, Email FROM User WHERE Id = :testUser.Id];
        System.assertEquals(con.Email, usr.Email);

    }

    @IsTest
    private static void testRemovingContactMembership_ExpectUserUpdated() {
        runCallOut = false;
        Profile p;
        Account acc = new Account(Name = 'Test fusionSpan Account');
        insert acc;

        Contact con = new Contact(FirstName = 'Test',
                LastName = 'Fusionspan',
                AccountId = acc.Id,
                Email = 'test@example.com',
                MailingCountry = 'United States');
        insert con;

        try {
            p = [SELECT Id FROM Profile WHERE Name = :PROFILE];

        } catch (Exception e) {
            p = [SELECT Id FROM Profile WHERE Name = :LIVE_PROFILE];
        }

        User testUser = new User(
                FirstName = 'Test',
                LastName = 'fusionSpan',
                Email = 'test@example.com',
                Username = 'test@example.com',
                Alias = 'test',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                ContactId = con.Id
        );
        insert testUser;

        con.FirstName = 'fusionSpan';
        con.LastName = 'Test';
        update con;

        Test.startTest();
        FS_ContactToUserPeriodicSync sched = new FS_ContactToUserPeriodicSync();
        FS_ContactToUserPeriodicSync.fieldMappings = null;
        String cron = '0 0 23 * * ?';
        System.schedule('Test Sched', cron, sched);
        sched.execute(null);
        Test.stopTest();

        User usr = [SELECT Id, FirstName, LastName FROM User WHERE Id = :testUser.Id];
        System.assertEquals(con.FirstName, usr.FirstName);
        System.assertEquals(con.LastName, usr.LastName);
    }
}