@IsTest
private without sharing class FS_DMLManagerTest {

    @IsTest
    private static void performDML_1Ok1FailingDML_ExpectRecordInserted() {
        // 10/18/24: the below was commented out by Tolu McCary
        //FS_DMLManager.ERROR_EMAIL_RECIPIENTS = 'test@test.off';
        
        // 10/18/24: MailingCountryCode = 'US' added by TM
        List<Contact> testContactList = new List<Contact> {
                new Contact(),
                new Contact(FirstName = 'Test', LastName = 'Test', Email = 'test@test.off', MailingCountryCode = 'US')
        };

        Test.startTest();
        FS_DMLManager.performDML(testContactList, FS_DMLManager.DMLType.DML_INSERT);
        Integer emailSent = Limits.getEmailInvocations();
        Test.stopTest();

        List<Contact> contactAfterInsert = [
                SELECT Id
                FROM Contact
        ];

        System.assertEquals(1, contactAfterInsert.size());
        System.assertEquals(1, emailSent, 'Email Sent failed - Check Email Deliverability');
    }

    @IsTest
    private static void performDML_1Ok1FailingDML_ExpectRecordUpdate() {
        // 10/18/24: the below was commented out by TM
        //FS_DMLManager.ERROR_EMAIL_RECIPIENTS = 'test@test.off';
        
        // 10/18/24: MailingCountryCode = 'US' added by TM
        List<Contact> testContactList = new List<Contact> {
                new Contact(FirstName = 'Test 1', LastName = 'Test 1', Email = 'test1@test.off', MailingCountryCode = 'US'),
                new Contact(FirstName = 'Test 2', LastName = 'Test 2', Email = 'test2@test.off', MailingCountryCode = 'US')
        };
        insert testContactList;

        testContactList[0].FirstName = null;
        testContactList[0].LastName = null;

        Test.startTest();
        FS_DMLManager.performDML(testContactList, FS_DMLManager.DMLType.DML_UPDATE);
        Integer emailSent = Limits.getEmailInvocations();
        Test.stopTest();

        List<Contact> contactAfterInsert = [
                SELECT Id
                FROM Contact
        ];

        System.assertEquals(2, contactAfterInsert.size());
        System.assertEquals(1, emailSent, 'Email Sent failed - Check Email Deliverability');
    }

}