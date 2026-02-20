public without sharing class FS_LeaderUserBatch implements Database.Batchable<SObject>, Database.Stateful {
    @TestVisible
    private static Boolean executeReactivationQueueable = true;

    private static final Id LEADER_PROFILE_ID;
    private static final Id LEADER_AMS_PROFILE_ID;

    private static final Map<String, FS_Chapter_Leader__mdt> CHAPTER_LEADER_MAP_BY_POSITION;
    static {
        CHAPTER_LEADER_MAP_BY_POSITION = new Map<String, FS_Chapter_Leader__mdt>();
        for (FS_Chapter_Leader__mdt chapterLeader : FS_Chapter_Leader__mdt.getAll().values()) {
            CHAPTER_LEADER_MAP_BY_POSITION.put(chapterLeader.FS_Leader_Role__c, chapterLeader);
        }

        String leaderProfileName = FS_Constants__mdt.getInstance('FS_Leader_Profile_Name').FS_Text_Value__c;
        String leaderAMSProfileName = FS_Constants__mdt.getInstance('FS_AMS_Leader_Profile_Name').FS_Text_Value__c;

        LEADER_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderProfileName].Id;
        LEADER_AMS_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderAMSProfileName].Id;
    }

    @TestVisible
    private Map<Id, FS_Position__c> leaderPositionMapByContactId;

    @TestVisible
    private String jobName;

    public FS_LeaderUserBatch() {
        this.leaderPositionMapByContactId = new Map<Id, FS_Position__c>();
    }

    private final List<String> errorList = new List<String>();

    @TestVisible
    private Map<Id, User> userMapByContactId;

    @TestVisible
    private List<User> allUserBatch;

    private Map<Id, User> reActivatedUserMapByContactId;
    @TestVisible
    private Map<Id, Contact> contactToResetMap;

    public Database.QueryLocator start(Database.BatchableContext context) {
        this.reActivatedUserMapByContactId = new Map<Id, User>();
        this.allUserBatch = new List<User>();
        this.contactToResetMap = new Map<Id, Contact>();

        return Database.getQueryLocator('SELECT Id FROM Contact WHERE (ISOC_Pending_Actions__c != NULL OR FS_Upgrade_User__c = TRUE OR FS_Downgrade_User__c = TRUE OR FS_Leader_To_AMS_Admin__c = TRUE OR FS_AMS_Admin_To_Leader__c = TRUE)');
    }

    public void execute(Database.BatchableContext context, List<SObject> sObjectBatch) {
        try {
            List<User> userBatch = [
                    SELECT FS_Inactive_Federation_Identifier__c, IsActive, Contact.FS_Upgrade_User_AMS__c, Contact.FS_AMS_Admin_To_Leader__c, Contact.FS_Leader_To_AMS_Admin__c,
                            Contact.FS_Upgrade_User__c, Contact.FS_Downgrade_User__c, FederationIdentifier, ContactId, Email,FirstName, LastName, Username, Alias, TimeZoneSidKey,
                            LocaleSidKey, Contact.AccountId, LanguageLocaleKey,EmailEncodingKey, ProfileId, Contact.Account.ISOC_Is_DSA_Signed__c, Contact.Account.Name, Contact.ISOC_Pending_Actions__c,
                            Contact.FS_Suppress_Background_Comms__c
                    FROM User
                    WHERE ContactId IN :sObjectBatch OR FederationIdentifier LIKE '%-old-%'
            ];

            // Filter users between users needing upgrade/downgrade and users with pending actions
            List<User> upgradeDowngradeUsers = new List<User>();
            List<User> pendingActionsUsers = new List<User>();
            List<User> usersDataToFix = new List<User>();
            Set<Id> pendingActionUsersContactId = new Set<Id>();

            for (User user : userBatch) {
                if (user.ContactId == null && user.FederationIdentifier != null) {
                    user.ContactId = user.FederationIdentifier?.split('-old-')[1];
                    usersDataToFix.add(user);
                }
                if (user.Contact.FS_Leader_To_AMS_Admin__c == true || user.Contact.FS_AMS_Admin_To_Leader__c == true ||
                        user.Contact.FS_Upgrade_User__c == true || user.Contact.FS_Downgrade_User__c == true) {
                    upgradeDowngradeUsers.add(user);
                } else {
                    pendingActionsUsers.add(user);
                    pendingActionUsersContactId.add(user.ContactId);
                }
            }


            this.cacheUserMapByContactId(userBatch);
            Framework.Dispatcher.disableTriggerInContext.put('User', true);
            this.deactivateUsers(userBatch);
            this.performLeaderAMSUpgradeDowngrade(upgradeDowngradeUsers);

            if (upgradeDowngradeUsers.isEmpty()) {
                // Perform pending actions when there is no need to upgrade/downgrade user/leader
                this.performPendingAction(pendingActionsUsers, pendingActionUsersContactId);
            }

            if (!usersDataToFix.isEmpty()) {
                update usersDataToFix;
            }
        }catch (System.DmlException e) {
                for (Integer i = 0; i < e.getNumDml(); i++) {
                    System.debug('DML Error occured: ' + e.getDmlMessage(i) + '\n' + 'Stack Trace String: ' + e.getStackTraceString() + '\n' + 'Record caused error: ' + e.getDmlId(i));
                    this.errorList.add('DML Error occured: ' + e.getDmlMessage(i) + '\n' + 'Stack Trace String: ' + e.getStackTraceString() + '\n' + 'Record caused error: ' + e.getDmlId(i)); 
                }
        }catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e);
            this.errorList.add('Error occured: ' + e.getMessage() + '\n' + 'Stack Trace String: ' + e.getStackTraceString());
        }
    }

    public void finish(Database.BatchableContext context) {
        if (!this.allUserBatch.isEmpty()) {
            System.debug('Running FS_LeaderUserReactivateQueueable');
            if (executeReactivationQueueable) {
                System.enqueueJob(new FS_LeaderUserReactivateQueueable(
                        this.allUserBatch,
                        this.userMapByContactId
                ));
            }
        }
        else {
            System.debug('Skipping FS_LeaderUserReactivateQueueable');
        }

        if (!this.contactToResetMap.isEmpty()) {
            update this.contactToResetMap.values();
        }

        this.jobName = String.format('{0}-{1}', new List<String> {
                FS_LeaderUserBatch.class.getName(),
                String.valueOf(Datetime.now().getTime())
        });
        System.scheduleBatch(new FS_LeaderUserBatch(), jobName, 5);

        if (!this.errorList.isEmpty()) {
            FS_LeaderEmailBuilder.sendErrorEmail(errorList);
        }
    }

    private void cacheUserMapByContactId(List<User> userBatch) {
        this.userMapByContactId = new Map<Id, User>();

        for (User u : userBatch) {
            if (!this.isLeaderUpgradeDowngrade(u)) {
                this.userMapByContactId.put(u.ContactId, u);
            }
        }
    }

    private void deactivateUsers(List<User> userBatch) {
        List<ThirdPartyAccountLink> thirdPartyAccountLinkList = [
                SELECT SsoProviderId, SsoProviderName, UserId,
                        RemoteIdentifier
                FROM ThirdPartyAccountLink
                WHERE UserId IN :userBatch
        ];
        for (ThirdPartyAccountLink link : thirdPartyAccountLinkList) {
            Auth.AuthToken.revokeAccess(link.SsoProviderId, 'open id connect', link.UserId, link.RemoteIdentifier);
        }
        for (User u : userBatch) {
            if (!this.isLeaderUpgradeDowngrade(u) && (this.shouldBeUpgraded(u) || this.shouldBeDowngraded(u))) {
                this.allUserBatch.add(u);

                u.FS_Inactive_Federation_Identifier__c = u.FederationIdentifier;
                u.FederationIdentifier = u.FederationIdentifier != null ? String.format('{0}{1}{2}', new List<String> {
                        u.FederationIdentifier,
                        '-old-',
                        u.ContactId
                }) : null;
                u.IsActive = false;
                u.IsPortalEnabled = false;
            }
            else if (u.FederationIdentifier != null && u.FederationIdentifier.contains('-old-')) {
                this.allUserBatch.add(u);
            }
        }

        update userBatch;
    }

    private void performLeaderAMSUpgradeDowngrade(List<User> userBatch) {
        List<User> userToUpdateLeaderProfileList = new List<User>();

        for (User u : userBatch) {
            if (this.isLeaderUpgradeDowngrade(u)) {
                if (u.Contact.FS_Leader_To_AMS_Admin__c) {
                    u.ProfileId = LEADER_AMS_PROFILE_ID;
                } else if (u.Contact.FS_AMS_Admin_To_Leader__c) {
                    u.ProfileId = LEADER_PROFILE_ID;
                }
                userToUpdateLeaderProfileList.add(u);

                u.Contact.FS_Downgrade_User__c = false;
                u.Contact.FS_Upgrade_User__c = false;
                u.Contact.FS_Leader_To_AMS_Admin__c = false;
                u.Contact.FS_AMS_Admin_To_Leader__c = false;

                this.contactToResetMap.put(u.ContactId, u.Contact);
            }
        }
        if (!Test.isRunningTest()) {
            update userToUpdateLeaderProfileList;
        }
    }

    private void performPendingAction(List<User> userBatch, Set<Id> contactIds) {

        PermissionSetGroup psg = [SELECT Id FROM PermissionSetGroup WHERE MasterLabel = 'Chapter Distributed Marketing'];
        List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> psaToRemove = new List<PermissionSetAssignment>();
        List<Id> usersToRemovePsa = new List<Id>();

        for (User user: userBatch) {
            List<String> pendingActions = user.Contact.ISOC_Pending_Actions__c.split(';');
            for (String action : pendingActions) {
                if (action == FS_LeaderUserService.REMOVE_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS) {
                    usersToRemovePsa.add(user.Id);
                    user.UserPermissionsMarketingUser = false;
                    user.Contact.ISOC_Pending_Actions__c = null;
                    this.contactToResetMap.put(user.ContactId, user.Contact);
                } else if (action == FS_LeaderUserService.GRANT_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS) {
                    PermissionSetAssignment assignment = new PermissionSetAssignment(AssigneeId = user.Id, PermissionSetGroupId = psg.Id);
                    permissionSetAssignments.add(assignment);
                    user.UserPermissionsMarketingUser = true;
                    user.Contact.ISOC_Pending_Actions__c = null;
                    this.contactToResetMap.put(user.ContactId, user.Contact);
                }
            }
        }

        insert permissionSetAssignments;
        delete [SELECT Id FROM PermissionSetAssignment WHERE AssigneeId IN :usersToRemovePsa AND PermissionSetGroupId = :psg.Id];
        update userBatch;
    }

    private Boolean shouldBeUpgraded(User u) {
        return u.Contact.FS_Upgrade_User__c;
    }

    private Boolean shouldBeDowngraded(User u) {
        return u.Contact.FS_Downgrade_User__c;
    }

    private Boolean isLeaderUpgradeDowngrade(User u) {
        return u.Contact.FS_Leader_To_AMS_Admin__c || u.Contact.FS_AMS_Admin_To_Leader__c;
    }
}