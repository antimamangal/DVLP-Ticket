/**
 * Created by bdogan on 10/28/24.
 */

@IsTest
public class ISOC_DonationProcessRecordBatchTest {
    @TestSetup
    private static void makeData() {
        Account account = new Account(Name = 'Test');
        insert account;

        Contact contact = new Contact(
                FirstName = 'Contact',
                LastName = 'Test LastName1',
                Email = 'test@fusionspan.com',
                AccountId = account.Id,
                MailingCountry = 'United States');
        insert contact;

        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(
                Name = 'Test Item Class',
                OrderApi__Is_Contribution__c = true
        );
        insert itemClass;

        OrderApi__Item__c item = new OrderApi__Item__c(
                Name = 'Test Item',
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Price__c = 1,
                OrderApi__Is_Contribution__c = true
        );
        insert item;
    }

    @IsTest
    private static void testDonation_MatchingEmail_ExpectToUseExistingContact() {
        ISOC_Donation_Record__c donation = new ISOC_Donation_Record__c();
        donation.id__c = 'DONATE123';
        donation.supporter_first_name__c = 'Supporter 1';
        donation.supporter_last_name__c = 'Test LastName1';
        donation.supporter_email__c = 'test@fusionspan.com';
        donation.supporter_address_line1__c = '12611 Tide View Ct.';
        donation.supporter_address_city__c = 'Bristow';
        donation.supporter_address_region__c = 'VA';
        donation.supporter_address_postal_code__c = '20136';
        donation.supporter_address_country__c = 'US';
        donation.amount__c = 500.00;
        donation.currency__c = 'usd';
        donation.payout_amount_in_default_currency__c = 500.00;
        donation.amount_in_default_currency__c = 500.00;
        donation.Process_Status__c = 'Pending';
        insert donation;

        Test.startTest();
        Database.executeBatch(new ISOC_DonationProcessRecordBatch());
        Test.stopTest();

        List<ISOC_Donation_Record__c> donations = getDonationRecords();
        List<Contact> contacts = getContacts();

        Assert.isNotNull(donations);
        Assert.areEqual(1, donations.size(), 'No new donation is created');
        Assert.isNotNull(donations[0].Process_Contact__c, 'Donation contact info should be populated');
        Assert.isNotNull(donations[0].Process_Sales_Order__c, 'Donation SalesOrder info should be populated');
        Assert.areEqual(1, contacts.size(), 'There should be only 1 contact, no new contact created');
        Assert.areEqual(contacts[0].Id, donations[0].Process_Contact__c, 'Existing contact should be used');
        Assert.areEqual('Processed', donations[0].Process_Status__c, 'Status should change to Processed');
    }

    @IsTest
    private static void testDonation_NoMatchingEmail_ExpectToCreateNewContact() {
        ISOC_Donation_Record__c donation = new ISOC_Donation_Record__c();
        donation.id__c = 'DONATE123';
        donation.supporter_first_name__c = 'Supporter 2';
        donation.supporter_last_name__c = 'Test LastName2';
        donation.supporter_email__c = 'testnew@fusionspan.com';
        donation.supporter_address_line1__c = '12611 Tide View Ct.';
        donation.supporter_address_city__c = 'Bristow';
        donation.supporter_address_region__c = 'VA';
        donation.supporter_address_postal_code__c = '20136';
        donation.supporter_address_country__c = 'US';
        donation.amount__c = 500.00;
        donation.currency__c = 'usd';
        donation.payout_amount_in_default_currency__c = 500.00;
        donation.amount_in_default_currency__c = 500.00;
        donation.Process_Status__c = 'Pending';
        insert donation;

        Test.startTest();
        Database.executeBatch(new ISOC_DonationProcessRecordBatch());
        Test.stopTest();

        List<ISOC_Donation_Record__c> donations = getDonationRecords();
        List<Contact> contacts = getContacts();
        System.debug('-->' + contacts);

        Assert.isNotNull(donations);
        Assert.areEqual(1, donations.size(), 'No new donation is created');
        Assert.isNotNull(donations[0].Process_Contact__c, 'Donation contact info should be populated');
        Assert.isNotNull(donations[0].Process_Sales_Order__c, 'Donation SalesOrder info should be populated');
        Assert.areEqual(2, contacts.size(), 'There should be only 2 contact, no new contact created');
        Assert.areEqual(contacts[1].Id, donations[0].Process_Contact__c, 'New created contact should be used');
        Assert.areEqual('Processed', donations[0].Process_Status__c, 'Status should change to Processed');
        System.debug('-->' + contacts[0].Id + '-' + donations[0].Process_Contact__c);
    }

    @IsTest
    private static void testDonation_WrongAddressInfo_ExpectStatusPendingWithErrorDetails() {
        ISOC_Donation_Record__c donation = new ISOC_Donation_Record__c();
        donation.id__c = 'DONATE123';
        donation.supporter_first_name__c = 'Supporter 2';
        donation.supporter_last_name__c = 'Test LastName2';
        donation.supporter_email__c = 'testnew@fusionspan.com';
        donation.supporter_address_line1__c = '12611 Tide View Ct.';
        donation.supporter_address_city__c = 'ABC City';
        donation.supporter_address_region__c = 'NewYork';
        donation.supporter_address_postal_code__c = '20136';
        donation.supporter_address_country__c = 'us';
        donation.amount__c = 500.00;
        donation.currency__c = 'usd';
        donation.payout_amount_in_default_currency__c = 500.00;
        donation.amount_in_default_currency__c = 500.00;
        donation.Process_Status__c = 'Pending';
        insert donation;

        Test.startTest();
        Database.executeBatch(new ISOC_DonationProcessRecordBatch());
        Test.stopTest();

        List<ISOC_Donation_Record__c> donations = getDonationRecords();
        List<Contact> contacts = getContacts();
        System.debug('-->' + contacts);

        Assert.isNotNull(donations);
        Assert.areEqual(1, donations.size(), 'No new donation is created');
        Assert.isNull(donations[0].Process_Contact__c, 'Donation contact info should be empty');
        Assert.isNull(donations[0].Process_Sales_Order__c, 'Donation SalesOrder info should be empty');
        Assert.areEqual(1, contacts.size(), 'No new contact created');
        Assert.areEqual('Failed', donations[0].Process_Status__c, 'Status should be Failed');
        Assert.isNotNull(donations[0].Process_Error_Message__c, 'Error details should be populated');
        System.debug('-->' + contacts[0].Id + '-' + donations[0].Process_Contact__c + '-' + donations[0].Process_Error_Message__c);
    }

    @IsTest
    private static void testDonation_scheduleBatch_ExpectBatchScheduled() {
        String cron = '0 0 23 * * ?';

        System.Test.startTest();
        ISOC_DonationProcessRecordBatch donationProcessBatch = new ISOC_DonationProcessRecordBatch();
        System.schedule('ISOC Donation Process Record Batch', cron, donationProcessBatch);
        System.Test.stopTest();

        AsyncApexJob apexJob = [
                SELECT ApexClassId,
                        ApexClass.Name
                FROM AsyncApexJob
                WHERE JobType = 'ScheduledApex'
                AND ApexClass.Name = 'ISOC_DonationProcessRecordBatch'
        ];
        Assert.areNotEqual(apexJob, null, 'Apex Job should be scheduled');
    }

    private static List<Contact> getContacts() {
        return [
                SELECT Id,
                        FirstName,
                        LastName
                FROM Contact
                ORDER BY LastName ASC
        ];
    }

    private static List<ISOC_Donation_Record__c> getDonationRecords() {
        return [
                SELECT Id, id__c, supporter_first_name__c, supporter_last_name__c, supporter_email__c,
                        supporter_address_line1__c, supporter_address_line2__c, supporter_address_city__c,
                        supporter_address_region__c, supporter_address_postal_code__c, supporter_address_country__c,
                        amount__c,
                        currency__c,
                        amount_in_default_currency__c,
                        Process_Status__c,
                        Process_Contact__c,
                        Process_Error_Message__c,
                        Process_Sales_Order__c
                FROM ISOC_Donation_Record__c
        ];
    }
}