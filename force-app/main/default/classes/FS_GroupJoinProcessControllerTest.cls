@IsTest
private class FS_GroupJoinProcessControllerTest {

    @IsTest
    private static void getCommunityGroup_ExistingCommunityGroupRichText_ReturnWrapper() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();

        FS_GroupJoinProcessController.contactId = dataManager.testContact.Id;

        Test.startTest();
        FS_GroupJoinProcessController.JoinProcessResult result = FS_GroupJoinProcessController.getCommunityGroup(dataManager.testCommunityGroup.Id,
                'Rich Text Field', 'ISOC_Group_Information__c');
        Test.stopTest();

        System.assert(!result.IsGlobalMember);
        System.assertEquals(dataManager.testCommunityGroup.Name, result.CommunityGroup.Name);
        System.assert(!result.CommunityGroup.IsMember);
    }

    @IsTest
    private static void getCommunityGroup_ExistingCommunityGroupFieldSet_ReturnWrapper() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();

        FS_GroupJoinProcessController.contactId = dataManager.testContact.Id;

        Test.startTest();
        FS_GroupJoinProcessController.JoinProcessResult result = FS_GroupJoinProcessController.getCommunityGroup(dataManager.testCommunityGroup.Id,
                'Field Set', 'ISOC_Chapter_Group_Join_Field_Set');
        Test.stopTest();

        System.assert(!result.IsGlobalMember);
        System.assertEquals(dataManager.testCommunityGroup.Name, result.CommunityGroup.Name);
        System.assert(!result.CommunityGroup.IsMember);
    }

    @IsTest
    private static void submitApplication_NonAutoApproved_CreateApplicationRecord() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();

        FS_GroupJoinProcessController.contactId = dataManager.testContact.Id;

        Test.startTest();
        FS_GroupJoinProcessController.submitApplication(dataManager.testCommunityGroup.Id);
        Test.stopTest();

        dataManager.reQueryData();
        System.assertEquals(dataManager.testCommunityGroup.Id, dataManager.testGroupApplication.ISOC_Community_Group__c);
        System.assertEquals(dataManager.testContact.Id, dataManager.testGroupApplication.ISOC_Contact__c);
        System.assertEquals(System.today(), dataManager.testGroupApplication.ISOC_Submitted_Date__c);
        System.assertEquals(System.today(), dataManager.testGroupApplication.ISOC_Term_Start_Date__c);
        System.assertEquals('Pending', dataManager.testGroupApplication.ISOC_Status__c);
    }

    private class TestDataManager {
        private Contact testContact;
        private PagesApi__Community_Group__c testCommunityGroup;
        private ISOC_Group_Application__c testGroupApplication;

        private void setup() {
            this.createContact();
            this.createCommunityGroup();
        }

        private void createContact() {
            this.testContact = new Contact(
                    FirstName = 'Test First Name',
                    LastName = 'Test Last Name',
                    MailingCountry = 'United States',
                    Email = 'test@test.com.off'
            );
            insert this.testContact;
        }

        private void createCommunityGroup() {
            this.testCommunityGroup = new PagesApi__Community_Group__c(
                    Name = 'Test Group'
            );
            insert this.testCommunityGroup;
        }

        private void reQueryData() {
            this.testGroupApplication = [
                    SELECT ISOC_Community_Group__c, ISOC_Contact__c, ISOC_Submitted_Date__c, ISOC_Term_Start_Date__c, ISOC_Status__c
                    FROM ISOC_Group_Application__c
            ];
        }
    }

}