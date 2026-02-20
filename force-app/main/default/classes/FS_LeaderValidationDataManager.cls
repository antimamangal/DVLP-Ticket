@IsTest
@TestVisible
private class FS_LeaderValidationDataManager {
    @TestVisible
    private Contact testContact;

    private PagesApi__Community_Group__c testCommunityGroup;
    @TestVisible
    private PagesApi__Community_Group_Member__c testCommunityGroupMember;
    private PagesApi__Community_Group__c testSecondCommunityGroup;
    @TestVisible
    private PagesApi__Community_Group_Member__c testSecondCommunityGroupMember;

    @TestVisible
    private void install() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        Framework.RegisteredObject[] regObjs = new List<Framework.RegisteredObject>();
        Framework.RegisteredObject regObj = new Framework.RegisteredObject();
        regObj.apexClass = FS_Position.class.getName();
        regObj.isEnabled = true;
        regObj.isStandard = false;
        regObj.namespace = '';
        regObj.sObjectName = FS_Position__c.getSObjectType().getDescribe().getName();
        regObj.soqlLimit = String.valueOf(2000);
        regObj.triggersEnabled = true;
        regObj.validationDisabled = false;
        regObjs.add(regObj);
        Framework.Config.push(regObjs);

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_LeaderValidationRoutingRule.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = FS_Position__c.getSObjectType().getDescribe().getName();
        routingRule.executionOrder = 0;
        rules.add(routingRule);
        Framework.Config.push(rules);
    }

    @TestVisible
    private void setup() {
        this.createContact();
        this.createCommunityGroup();
        this.createCommunityGroupMember();
    }

    private void createContact() {
        this.testContact = new Contact(
                FirstName = 'Test First Name',
                LastName = 'Test Last Name',
                MailingCountry = 'United States',
                Email = 'test@test.invalid'
        );
        insert this.testContact;
    }

    private void createCommunityGroup() {
        this.testCommunityGroup = new PagesApi__Community_Group__c(
                Name = 'Test Chapter Group',
                PagesApi__Type__c = 'Chapter'
        );
        this.testSecondCommunityGroup = new PagesApi__Community_Group__c(
                Name = 'Test Second Chapter Group',
                PagesApi__Type__c = 'Chapter'
        );

        insert this.testCommunityGroup;
    }

    private void createCommunityGroupMember() {
        this.testCommunityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = this.testCommunityGroup.Id,
                PagesApi__Contact__c = this.testContact.Id
        );
        this.testSecondCommunityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = this.testSecondCommunityGroup.Id,
                PagesApi__Contact__c = this.testContact.Id
        );

        insert this.testCommunityGroupMember;
    }

    @TestVisible
    private FS_Position__c createNonLeaderPosition() {
        return new FS_Position__c(
                FS_Position_Start_Date__c = System.today(),
                FS_Position_End_Date__c = System.today().addMonths(1),
                FS_Community_Group_Member__c = this.testCommunityGroupMember.Id,
                FS_Community_Group__c = this.testCommunityGroup.Id,
                FS_Is_Active__c = true
        );
    }

    @TestVisible
    private FS_Position__c createLeaderPosition(String position, PagesApi__Community_Group_Member__c communityGroupMember) {
        return new FS_Position__c(
                FS_Position_Start_Date__c = System.today(),
                FS_Position_End_Date__c = System.today().addMonths(1),
                FS_Community_Group_Member__c = communityGroupMember.Id,
                FS_Community_Group__c = communityGroupMember.PagesApi__Community_Group__c,
                FS_Is_Active__c = true,
                FS_Position__c = position
        );
    }

}