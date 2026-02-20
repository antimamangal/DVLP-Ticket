public inherited sharing class FS_LeaderUserReactivateQueueable implements Queueable {

    private final List<String> errorList = new List<String>();

    @TestVisible
    private static final Id LEADER_PROFILE_ID;
    @TestVisible
    private static final Id LEADER_AMS_PROFILE_ID;
    private static final Id NON_LEADER_PROFILE_ID;
    @TestVisible
    private static final Id DSA_PERMISSION_SET;

    private static final Map<String, FS_Chapter_Leader__mdt> CHAPTER_LEADER_MAP_BY_POSITION;

    static {
        CHAPTER_LEADER_MAP_BY_POSITION = new Map<String, FS_Chapter_Leader__mdt>();
        for (FS_Chapter_Leader__mdt chapterLeader : FS_Chapter_Leader__mdt.getAll().values()) {
            CHAPTER_LEADER_MAP_BY_POSITION.put(chapterLeader.FS_Leader_Role__c, chapterLeader);
        }

        String leaderProfileName = FS_Constants__mdt.getInstance('FS_Leader_Profile_Name').FS_Text_Value__c;
        String leaderAMSProfileName = FS_Constants__mdt.getInstance('FS_AMS_Leader_Profile_Name').FS_Text_Value__c;
        String nonLeaderProfileName = FS_Constants__mdt.getInstance('FS_Non_Leader_Profile_Name').FS_Text_Value__c;
        String dsaPermissionSetName = FS_Constants__mdt.getInstance('FS_DSA_Permission_Set_Name').FS_Text_Value__c;

        LEADER_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderProfileName].Id;
        LEADER_AMS_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderAMSProfileName].Id;
        NON_LEADER_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :nonLeaderProfileName].Id;

        DSA_PERMISSION_SET = [SELECT Id FROM PermissionSet WHERE Name = :dsaPermissionSetName].Id;
    }

    private final List<User> allUserBatch;
    private final Map<Id, User> userMapByContactId;

    private final List<User> userToInsertList;
    private final Map<String, Group> groupMapByName;
    private final Set<Id> contactNotInsertedIdSet;
    @TestVisible
    private final List<User> insertedUserList;
    @TestVisible
    private Map<Id, PagesApi__Community_Group__c> communityGroupByAccountIdMap;
    @TestVisible
    private Map<Id, Id> accountIdByContactIdMap;

    private final Map<Id, User> federationIdUserByContactId;

    @TestVisible
    private static Boolean forceDSA = false;

    public FS_LeaderUserReactivateQueueable(List<User> allUserBatch, Map<Id, User> userMapByContactId) {
        this.allUserBatch = allUserBatch;
        this.userMapByContactId = userMapByContactId;

        this.userToInsertList = new List<User>();
        this.groupMapByName = new Map<String, Group>();
        this.contactNotInsertedIdSet = new Set<Id>();
        this.insertedUserList = new List<User>();
        this.communityGroupByAccountIdMap = new Map<Id, PagesApi__Community_Group__c>();
        this.accountIdByContactIdMap = new Map<Id, Id>();
        this.federationIdUserByContactId = new Map<Id, User>();
    }

    public void execute(QueueableContext context) {
        try {
            if (!Test.isRunningTest()) {
                this.cacheCommunityGroupsByAccountId();
            }
            this.cacheOldUsers();
            this.cacheGroupsByName();
            this.reactivateUsers(this.allUserBatch);
            this.insertUsers(this.userToInsertList);
            this.assignGroupsAndPermissions(this.insertedUserList);
            System.enqueueJob(new FS_LeaderGroupReactivateQueueable(this.insertedUserList, this.errorList, this.contactNotInsertedIdSet));
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            this.errorList.add(e.getStackTraceString());
        }
    }

    private void cacheCommunityGroupsByAccountId() {
        Set<Id> accountIdSet = new Set<Id>();
        for (User u : this.allUserBatch) {
            accountIdSet.add(u.Contact.AccountId);
        }

        List<PagesApi__Community_Group__c> communityGroupList = [
                SELECT ISOC_Account__c, ISOC_Public_Group_Sharing_Name__c
                FROM PagesApi__Community_Group__c
                WHERE ISOC_Account__c IN :accountIdSet
        ];

        for (PagesApi__Community_Group__c communityGroup : communityGroupList) {
            this.communityGroupByAccountIdMap.put(communityGroup.ISOC_Account__c, communityGroup);
        }
    }

    private void cacheOldUsers() {
        List<User> oldUserList = [
                SELECT FederationIdentifier
                FROM User
                WHERE FederationIdentifier LIKE '%-old-%'
        ];
        for (User oldUser : oldUserList) {
            List<String> federationStrings = oldUser.FederationIdentifier.split('-old-');
            this.federationIdUserByContactId.put(federationStrings[1], oldUser);
        }
    }

    private void cacheGroupsByName() {
        List<Group> groupList = [
                SELECT Name
                FROM Group
        ];

        for (Group g : groupList) {
            this.groupMapByName.put(g.Name, g);
        }
    }

    private Group getGroup(String groupCodeName) {
        for (String groupName : this.groupMapByName.keySet()) {
            String sharingGroupCode = String.format('{0}-', new List<String> { groupCodeName });

            if (groupName != null && (groupCodeName == groupName || groupName.startsWith(sharingGroupCode))) {
                return this.groupMapByName.get(groupName);
            }
        }
        return null;
    }

    private void reactivateUsers(List<User> userBatch) {

        for (User u : userBatch) {
            this.contactNotInsertedIdSet.add(u.ContactId);
            if (!Test.isRunningTest()) {
                this.accountIdByContactIdMap.put(u.ContactId, u.Contact.AccountId);
            }
            User oldUser = this.federationIdUserByContactId.get(u.ContactId);

            String federationId = oldUser?.FederationIdentifier.split('-old-')[0];
            String contactId = u.ContactId;

            if (federationId == null) {
                federationId = u.FederationIdentifier?.split('-old-')[0];
            }

            if (contactId == null) {
                contactId = u.FederationIdentifier?.split('-old-')[1];
            }

            String emailAddress = u.Email;
            if(u.Contact.FS_Suppress_Background_Comms__c && !String.isEmpty(u.Email) && !u.Email.contains('invalid')){
                emailAddress += '.invalid';
            }
            this.userToInsertList.add(new User(
                    FederationIdentifier = federationId,
                    Email = emailAddress,
                    FirstName = u.FirstName,
                    LastName = u.LastName,
                    ProfileId = this.getProfileId(u),
                    ContactId = contactId,
                    Username = u.Username.startsWith('_') ? u.Username.substring(1) : u.Username,
                    Alias = u.Alias,
                    TimeZoneSidKey = u.TimeZoneSidKey,
                    LocaleSidKey = u.LocaleSidKey,
                    EmailEncodingKey = u.EmailEncodingKey,
                    LanguageLocaleKey = u.LanguageLocaleKey,
                    IsActive = true,
                    ISOC_Global_Member__c = false
            ));
        }
    }

    private void insertUsers(List<User> userToInsertList) {
        List<User> oldUserToUpdateList = new List<User>();

        Framework.Dispatcher.disableTriggerInContext.put('User', true);
        Framework.Dispatcher.disableTriggerInContext.put('Contact', true);

        List<Database.SaveResult> userActivationResultList = Database.insert(userToInsertList, false);

        for (Database.SaveResult saveResult : userActivationResultList) {
            if (saveResult.success) {
                User u = this.getUser(userToInsertList, saveResult.id);
                if (u.ContactId != null) {
                    this.insertedUserList.add(u);
                    this.contactNotInsertedIdSet.remove(u.ContactId);
                }

                User oldUser = this.federationIdUserByContactId.get(u.ContactId);
                if (oldUser != null) {
                    oldUser.FederationIdentifier = null;
                    oldUserToUpdateList.add(oldUser);
                }
            }
            else {
                String error = '';
                for (Database.Error err : saveResult.errors) {
                    error += err.message;
                }
                System.debug(LoggingLevel.ERROR, String.format('Failed to save User - {0}', new List<String> { error }));
            }
        }

        FS_DMLManager.performDML(oldUserToUpdateList, FS_DMLManager.DMLType.DML_UPDATE );
    }

    private User getUser(List<User> userList, Id userId) {
        for (User u : userList) {
            if (u.Id == userId) {
                return u;
            }
        }
        return null;
    }

    private void assignGroupsAndPermissions(List<User> insertedUsers) {
        List<GroupMember> memberToInsertList = new List<GroupMember>();
        List<PermissionSetAssignment> permissionSetAssignmentToInsertList = new List<PermissionSetAssignment>();

        for (User u : insertedUsers) {
            if (u.ProfileId == LEADER_PROFILE_ID || u.ProfileId == LEADER_AMS_PROFILE_ID) {
                Id accountId = this.accountIdByContactIdMap.get(u.ContactId);
                PagesApi__Community_Group__c communityGroup = this.communityGroupByAccountIdMap.get(accountId);

                if (communityGroup != null) {
                    Group sharingGroup = this.getGroup(communityGroup.ISOC_Public_Group_Sharing_Name__c);

                    if (sharingGroup != null) {
                        memberToInsertList.add(new GroupMember(
                                GroupId = sharingGroup.Id,
                                UserOrGroupId = u.Id
                        ));
                    }

                    User deactivatedUser = this.userMapByContactId.get(u.ContactId);
                    if (forceDSA || deactivatedUser.Contact.Account.ISOC_Is_DSA_Signed__c) {
                        permissionSetAssignmentToInsertList.add(new PermissionSetAssignment(
                                PermissionSetId = DSA_PERMISSION_SET,
                                AssigneeId = u.Id
                        ));
                    }
                }
            }
        }

        insert memberToInsertList;
        insert permissionSetAssignmentToInsertList;
    }

    private Id getProfileId(User u) {
        if (u.Contact.FS_Downgrade_User__c) {
            return NON_LEADER_PROFILE_ID;
        } else {
            if (u.Contact.FS_Upgrade_User_AMS__c || u.Contact.FS_Leader_To_AMS_Admin__c) {
                return LEADER_AMS_PROFILE_ID;
            } else {
                return LEADER_PROFILE_ID;
            }
        }
    }
}