@IsTest
private class FS_TerminatePositionValidationRRTest {

    @IsTest
    private static void update_ExistingPosition_ExpectError() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();
        dataManager.createPosition();
        dataManager.install();

        dataManager.testTerm.FS_CGM_Term_Start_Date__c = System.today();
        dataManager.testTerm.FS_CGM_Term_End_Date__c = System.today();
        dataManager.testTerm.FS_CGM_Term_Grace_Period_End_Date__c = System.today();
        dataManager.testTerm.FS_Is_Active__c = false;

        String errorMessage = null;

        Test.startTest();
        try {
            update dataManager.testTerm;
        } catch (DmlException e) {
            errorMessage = e.getDmlMessage(0);
        }
        Test.stopTest();

        System.assertEquals( String.format(Label.FS_Term_Position_Validation_Error, new List<String> {
                String.format('{0} {1}', new List<String> { dataManager.testContact.FirstName, dataManager.testContact.LastName }),
                dataManager.testCommunityGroup.Name
        }), errorMessage);
    }

    @IsTest
    private static void update_NoPosition_ExpectNoError() {
        TestDataManager dataManager = new TestDataManager();
        dataManager.setup();
        dataManager.install();

        dataManager.testTerm.FS_CGM_Term_Start_Date__c = System.today();
        dataManager.testTerm.FS_CGM_Term_End_Date__c = System.today();
        dataManager.testTerm.FS_CGM_Term_Grace_Period_End_Date__c = System.today();
        dataManager.testTerm.FS_Is_Active__c = false;

        String errorMessage = null;

        Test.startTest();
        try {
            update dataManager.testTerm;
        } catch (DmlException e) {
            errorMessage = e.getDmlMessage(0);
        }
        Test.stopTest();

        System.assertEquals(null, errorMessage);
    }

    private class TestDataManager {

        private Contact testContact;
        private PagesApi__Community_Group__c testCommunityGroup;
        private PagesApi__Community_Group_Member__c testCommunityGroupMember;
        private FS_Community_Group_Member_Term__c testTerm;
        private FS_Position__c testPosition;

        private void setup() {
            this.createContact();
            this.createCommunityGroup();
            this.createCommunityGroupMember();
            this.createTerm();
        }

        private void install() {
            Framework.Installer.install();
            PagesApi.PackageScripts.install();
            OrderApi.PackageScripts.install();
            EventApi.PackageScripts.install();

            Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
            Framework.RegisteredObject regObj = new Framework.RegisteredObject();
            regObj.apexClass = FS_Community_Group_Member_Terms.class.getName();
            regObj.isEnabled = true;
            regObj.isStandard = false;
            regObj.namespace = '';
            regObj.sObjectName = FS_Community_Group_Member_Term__c.getSObjectType().getDescribe().getName();
            regObj.soqlLimit = String.valueOf(2000);
            regObj.triggersEnabled = true;
            regObj.validationDisabled = false;
            regObjs.add(regObj);
            Framework.Config.push(regObjs);

            Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
            Framework.RoutingRule subscriptionRule = new Framework.RoutingRule();
            subscriptionRule.apexClass = FS_TerminatePositionValidationRR.class.getName();
            subscriptionRule.namespace = ' ';
            subscriptionRule.isEnabled = true;
            subscriptionRule.sObjectName = FS_Community_Group_Member_Term__c.getSObjectType().getDescribe().name;
            subscriptionRule.executionOrder = 20;
            rules.add(subscriptionRule);
            Framework.Config.push(rules);
        }

        private void createContact() {
            this.testContact = new Contact(
                    FirstName = 'Test Name',
                    LastName = 'Test Name',
                    Email = 't.n@test.off',
                    MailingCountry = 'United States'
            );
            insert this.testContact;
        }

        private void createCommunityGroup() {
            this.testCommunityGroup = new PagesApi__Community_Group__c(
                    Name = 'Test Group',
                    PagesApi__Type__c = 'Chapter'
            );
            insert this.testCommunityGroup;
        }

        private void createCommunityGroupMember() {
            this.testCommunityGroupMember = new PagesApi__Community_Group_Member__c(
                    PagesApi__Contact__c = this.testContact.Id,
                    PagesApi__Community_Group__c = this.testCommunityGroup.Id
            );
            insert this.testCommunityGroupMember;
        }

        private void createTerm() {
            this.testTerm = new FS_Community_Group_Member_Term__c(
                    FS_CGM_Term_Start_Date__c = System.today(),
                    FS_CGM_Term_End_Date__c = System.today().addDays(1),
                    FS_CGM_Term_Grace_Period_End_Date__c = System.today().addDays(1),
                    FS_Community_Group_Member__c = this.testCommunityGroupMember.Id,
                    FS_Is_Active__c = true
            );
            insert this.testTerm;
        }

        private void createPosition() {
            this.testPosition = new FS_Position__c(
                    FS_Position__c = 'Officer',
                    FS_Community_Group_Member__c = this.testCommunityGroupMember.Id,
                    FS_Community_Group__c = this.testCommunityGroup.Id,
                    FS_Position_Start_Date__c = System.today(),
                    FS_Position_End_Date__c = System.today().addDays(1),
                    FS_Is_Active__c = true
            );
            insert this.testPosition;
        }
    }

}