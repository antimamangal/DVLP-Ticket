@IsTest
private class ISOC_HomepageControllerTest {

    @IsTest
    private static void getUser_ValidContact_RetrieveName() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();

        Test.startTest();
        ISOC_HomepageController.HomepageResponse response = ISOC_HomepageController.getUser();
        Test.stopTest();

        dataManager.reQueryData();
        System.assertEquals(dataManager.testContact.Name, response.Name);
        System.assertNotEquals(null, response.ImageURL);
    }

    private class TestDataManager {

        private Contact testContact;

        private void setup() {
            this.createContact();
            ISOC_HomepageController.testContactId = this.testContact.Id;
        }

        private void createContact() {
            this.testContact = new Contact(
                    FirstName = 'Test',
                    LastName = 'Contact',
                    MailingCountry = 'United States',
                    Email = 'test@test.invalid.com'
            );
            insert this.testContact;
        }

        private void reQueryData() {
            this.testContact = [SELECT Name FROM Contact WHERE Id = :this.testContact.Id];
        }
    }

}