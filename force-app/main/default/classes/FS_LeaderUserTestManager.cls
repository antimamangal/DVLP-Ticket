@IsTest
@TestVisible
private class FS_LeaderUserTestManager {
    private static final String EMAIL_SUFFIX = 'example.com';
    private static final String LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY = 'Test Fonteva Customer Community';
    private static final String PROFILE_FONTEVA_CUSTOMER_COMMUNITY_LOGIN_USER = 'Fonteva Customer Community Login';
    private static final String PROFILE_SYSTEM_ADMINISTRATOR = 'System Administrator';
    private static final String LAST_NAME_ADMIN = 'Test Admin';

    @TestVisible
    private static final String AMS_ADMIN_PROFILE_NAME;

    static {
        AMS_ADMIN_PROFILE_NAME = FS_Constants__mdt.getInstance('FS_AMS_Leader_Profile_Name').FS_Text_Value__c;
    }

    private static final UserRole CEO_USER_ROLE = [SELECT Id FROM UserRole WHERE DeveloperName = 'CEO' LIMIT 1];

    @TestVisible
    private static String customerUserProfile = PROFILE_FONTEVA_CUSTOMER_COMMUNITY_LOGIN_USER;

    @TestVisible
    private User testAdminUser;

    @TestVisible
    private PermissionSetAssignment testPermissionSetAssignment;

    private Account testAccount;
    @TestVisible
    private Account testCGAccount;
    @TestVisible
    private Account testNewAccount;

    @TestVisible
    private Contact testContact;
    @TestVisible
    private User testUser;

    @TestVisible
    private PagesApi__Community_Group__c testCommunityGroup;
    @TestVisible
    private PagesApi__Community_Group_Member__c testCommunityGroupMember;

    @TestVisible
    private FS_Position__c testPosition;
    @TestVisible
    private OrderApi__Badge_Type__c testBadgeType;

    @TestVisible
    private OrderApi__Badge__c testBadge;

    @TestVisible
    private CronTrigger testCronTrigger;

    @TestVisible
    private void setup() {
        this.createAdminUser();
        System.runAs(this.testAdminUser) {
            this.createAccount();
            this.createContact();
            this.createCustomerUser();
            this.createCommunityGroup();
            this.createCommunityGroupMember();
        }
    }

    @TestVisible
    private void setupNoUser() {
        this.createAdminUser();
        System.runAs(this.testAdminUser) {
            this.createAccount();
            this.createContact();
            this.createInactiveCustomerUser();
            this.createCommunityGroup();
            this.createCommunityGroupMember();
        }
    }

    @TestVisible
    private void install() {
        System.runAs(this.testAdminUser) {
            this.setupInstallation();
            this.setupRegisteredObject();
            this.setupRoutingRule();
        }
    }

    private void setupInstallation() {
        Framework.Installer.install();
        PagesApi.PackageScripts.install();
        OrderApi.PackageScripts.install();
        EventApi.PackageScripts.install();
    }

    private void setupRegisteredObject() {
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
    }

    private void setupRoutingRule() {
        Framework.RoutingRule[] rules = new List<Framework.RoutingRule>();
        Framework.RoutingRule routingRule = new Framework.RoutingRule();
        routingRule.apexClass = FS_LeaderUserRoutingRule.class.getName();
        routingRule.namespace = '';
        routingRule.isEnabled = true;
        routingRule.sObjectName = FS_Position__c.getSObjectType().getDescribe().getName();
        routingRule.executionOrder = 20;
        rules.add(routingRule);

        Framework.Config.push(rules);
    }

    private void createAdminUser() {
        this.testAdminUser = new User(
                LastName = LAST_NAME_ADMIN,
                Alias = LAST_NAME_ADMIN.left(8),
                Email = LAST_NAME_ADMIN.replaceAll(' ', '-') + '@' + EMAIL_SUFFIX,
                Username = LAST_NAME_ADMIN.replaceAll(' ', '-') + System.now().getTime() + '@' + EMAIL_SUFFIX,
                ProfileId = [SELECT Id, Name FROM Profile WHERE Name = :PROFILE_SYSTEM_ADMINISTRATOR].Id,
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'GMT',
                LanguageLocaleKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                UserRoleId = CEO_USER_ROLE.Id,
                ISOC_Global_Member__c = false
        );

        Framework.Dispatcher.disableTriggerInContext.put('User', true);
        insert this.testAdminUser;
    }

    private void createAccount() {
        this.testAccount = new Account(
                Name = 'Account - ' + LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY
        );
        this.testCGAccount = new Account(
                Name = 'CG Account - ' + LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY
        );
        this.testNewAccount = new Account(
                Name = 'NEW Account - ' + LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY
        );

        insert this.testAccount;
        insert this.testCGAccount;
        insert this.testNewAccount;
    }

    private void createContact() {
        this.testContact = new Contact(
                FirstName = 'First Name',
                LastName = 'Last Name',
                Email = 'test@test.invalid.off',
                MailingCountry = 'United States',
                AccountId = this.testAccount.Id,
                FS_Original_Account__c = this.testNewAccount.Id,
                ISOC_Global_Member__c = true
        );

        insert this.testContact;
    }

    private void createCustomerUser() {
        this.testUser = new User(
                LastName = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY,
                Alias = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.left(8),
                Email = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.replaceAll(' ', '-') + '@' + EMAIL_SUFFIX,
                Username = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.replaceAll(' ', '-') + System.now().getTime() + '@' + EMAIL_SUFFIX,
                ProfileId = [SELECT Id, Name FROM Profile WHERE Name = :customerUserProfile].Id,
                ContactId = this.testContact.Id,
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'GMT',
                LanguageLocaleKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                IsActive = true,
                ISOC_Global_Member__c = false
        );
        insert this.testUser;
    }

    private void createInactiveCustomerUser() {
        this.testUser = new User(
                LastName = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY,
                Alias = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.left(8),
                Email = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.replaceAll(' ', '-') + '@' + EMAIL_SUFFIX,
                Username = LAST_NAME_FONTEVA_CUSTOMER_COMMUNITY.replaceAll(' ', '-') + System.now().getTime() + '@' + EMAIL_SUFFIX,
                ProfileId = [SELECT Id, Name FROM Profile WHERE Name = :PROFILE_FONTEVA_CUSTOMER_COMMUNITY_LOGIN_USER].Id,
                ContactId = this.testContact.Id,
                LocaleSidKey = 'en_US',
                TimeZoneSidKey = 'GMT',
                LanguageLocaleKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                IsActive = true
        );
    }

    private void createCommunityGroup() {
        this.testCommunityGroup = new PagesApi__Community_Group__c(
                ISOC_Public_Group_Sharing_Name__c = '01-test',
                Name = 'Test CG',
                ISOC_Account__c = this.testCGAccount.Id,
                PagesApi__Type__c = 'Chapter',
                ISOC_Status__c = 'Full',
                PagesApi__Is_Published__c = true,
                ISOC_Charter_Date__c = System.Today()
        );
        insert this.testCommunityGroup;
    }

    private void createCommunityGroupMember() {
        this.testCommunityGroupMember = new PagesApi__Community_Group_Member__c(
                PagesApi__Contact__c = this.testContact.Id,
                PagesApi__Community_Group__c = this.testCommunityGroup.Id,
                PagesApi__Is_Manager__c = true
        );
        insert this.testCommunityGroupMember;
    }

    @TestVisible
    private void createPosition(String position, Boolean active) {
        System.runAs(this.testAdminUser) {
            this.testPosition = new FS_Position__c(
                    FS_Contact__c = this.testContact.Id,
                    FS_Community_Group__c = this.testCommunityGroup.Id,
                    FS_Community_Group_Member__c = this.testCommunityGroupMember.Id,
                    FS_Position__c = position,
                    FS_Position_Start_Date__c = System.today(),
                    FS_Position_End_Date__c = System.today().addMonths(1),
                    FS_Is_Active__c = active
            );
            insert this.testPosition;
        }
    }

    @TestVisible
    private void createBadgeType() {
        System.runAs(this.testAdminUser) {
            this.testBadgeType = new OrderApi__Badge_Type__c(
                    Name = 'Leader'
            );
            insert this.testBadgeType;
        }
    }

    @TestVisible
    private void markUserForUpgrade() {
        System.runAs(this.testAdminUser) {
            this.testContact.FS_Upgrade_User__c = true;
            this.testContact.FS_Downgrade_User__c = false;
            update this.testContact;
        }
    }

    @TestVisible
    private void markUserForPendingAction(String action) {
        System.runAs(this.testAdminUser) {
            this.testContact.ISOC_Pending_Actions__c = action;
            update this.testContact;
        }
    }

    @TestVisible
    private void markLeaderForUpgrade() {
        System.runAs(this.testAdminUser) {
            this.testContact.FS_Leader_To_AMS_Admin__c = true;
            update this.testContact;
        }
    }

    @TestVisible
    private void reQueryPosition() {
        this.testPosition = [SELECT FS_Is_Active__c, FS_Position__c, FS_Community_Group__r.ISOC_Public_Group_Sharing_Name__c FROM FS_Position__c WHERE Id = :this.testPosition.Id];
    }

    @TestVisible
    private void reQueryData() {
        this.testContact = [SELECT AccountId, FS_Leader_To_AMS_Admin__c, FS_AMS_Admin_To_Leader__c, ISOC_Pending_Actions__c, FS_Upgrade_User__c, FS_Downgrade_User__c FROM Contact WHERE Id = :this.testContact.Id];
        this.testCommunityGroupMember = [SELECT PagesApi__Status__c FROM PagesApi__Community_Group_Member__c WHERE Id = :this.testCommunityGroupMember.Id];
        this.testUser = [SELECT IsActive, UserPermissionsMarketingUser FROM User WHERE Id = :this.testUser.Id];
    }

    @TestVisible
    private void reQueryPartnerUser(Id userId) {
        this.testPermissionSetAssignment = [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = :userId];
    }
}