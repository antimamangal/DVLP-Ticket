@TestVisible
@IsTest
private class FS_LeaveGroupTestManager {

    private Contact testContact;
    private PagesApi__Community_Group__c testCommunityGroup;
    @TestVisible
    private PagesApi__Community_Group_Member__c testCommunityGroupMember;
    @TestVisible
    private FS_Community_Group_Member_Term__c testCommunityGroupMemberTerm;
    private FS_Position__c testPosition;

    @TestVisible
    private void setup() {
        this.createContact();
        this.createCommunityGroup();
        this.createCommunityGroupMember();
        this.createCommunityGroupMemberTerm();
    }

    @TestVisible
    private void setupInstallation() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();

        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_LeaveGroupRoutingRule.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = PagesApi__Community_Group_Member__c.getSObjectType().getDescribe().getName();
        routingRule.executionOrder = 50;
        rules.add(routingRule);
        Framework.Config.push(rules);
    }

    private void createContact() {
        this.testContact = new Contact(
                FirstName = 'Test',
                LastName = 'Test',
                Email = 'test@test.com',
                MailingCountry = 'United States'
        );
        insert this.testContact;
    }

    private void createCommunityGroup() {
        this.testCommunityGroup = new PagesApi__Community_Group__c(
                Name = 'Test Group'
        );
        insert this.testCommunityGroup;
    }

    private void createCommunityGroupMember() {
        this.testCommunityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Community_Group__c = this.testCommunityGroup.Id,
                PagesApi__Contact__c = this.testContact.Id,
                PagesApi__Status__c = 'Active'
        );
        insert this.testCommunityGroupMember;
    }

    private void createCommunityGroupMemberTerm() {
        this.testCommunityGroupMemberTerm = new FS_Community_Group_Member_Term__c(
                FS_CGM_Term_Start_Date__c = System.today(),
                FS_CGM_Term_End_Date__c = System.today().addYears(1),
                FS_CGM_Term_Grace_Period_End_Date__c = System.today().addYears(1),
                FS_Community_Group_Member__c = this.testCommunityGroupMember.Id
        );
        insert this.testCommunityGroupMemberTerm;
    }

    @TestVisible
    private void createPosition() {
        this.testPosition = new FS_Position__c(
                FS_Contact__c = this.testContact.Id,
                FS_Community_Group__c = this.testCommunityGroup.Id,
                FS_Community_Group_Member__c = this.testCommunityGroupMember.Id,
                FS_Position__c = 'Officer',
                FS_Position_Start_Date__c = System.today(),
                FS_Position_End_Date__c = System.today().addYears(1),
                FS_Is_Active__c = true
        );
        insert this.testPosition;
    }

    @TestVisible
    private static PagesApi__Community_Group_Member__c createOldCommunityGroupMember() {
        return new PagesApi__Community_Group_Member__c(
                ISOC_Leave_Group__c = false
        );
    }

    @TestVisible
    private void reQueryData() {
        this.testCommunityGroupMemberTerm = [
                SELECT FS_CGM_Term_Grace_Period_End_Date__c, FS_CGM_Term_End_Date__c, FS_Is_Active__c
                FROM FS_Community_Group_Member_Term__c
                WHERE Id = :this.testCommunityGroupMemberTerm.Id
        ];
    }
}