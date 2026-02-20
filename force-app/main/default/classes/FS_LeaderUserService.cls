public inherited sharing class FS_LeaderUserService {
    @TestVisible
    private static Boolean executeBatch = true;

    private static final String COMMUNITY_GROUP_MEMBER_STATUS_DEACTIVATED = 'Deactivated';

    private static final String COMMUNITY_GROUP_STATUS_FULL = 'Full';
    private static final String COMMUNITY_GROUP_TYPE_CHAPTER = 'Chapter';
    private static final String COMMUNICATION_OFFICER = 'Communication Officer';
    public static final String GRANT_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS = 'Grant Chapter Distributed Marketing Permissions';
    public static final String REMOVE_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS = 'Remove Chapter Distributed Marketing Permissions';

    @TestVisible
    private static final Id LEADER_PROFILE_ID;
    @TestVisible
    private static final Id LEADER_AMS_PROFILE_ID;
    @TestVisible
    private static Boolean testDoNotUpdateContacts = false;

    static {
        String leaderProfileName = FS_Constants__mdt.getInstance('FS_Leader_Profile_Name').FS_Text_Value__c;
        String leaderAMSProfileName = FS_Constants__mdt.getInstance('FS_AMS_Leader_Profile_Name').FS_Text_Value__c;

        LEADER_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderProfileName].Id;
        LEADER_AMS_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = :leaderAMSProfileName].Id;
    }

    private static final List<FS_Chapter_Leader__mdt> CHAPTER_LEADER_METADATA = FS_Chapter_Leader__mdt.getAll().values();

    @TestVisible
    private final List<FS_Position__c> positionToUpgradeList;
    @TestVisible
    private final List<FS_Position__c> positionToUpgradeAMSList;
    @TestVisible
    private final List<FS_Position__c> positionToDowngradeList;
    @TestVisible
    private final List<FS_Position__c> positionLeaderToAMSAdminList;
    @TestVisible
    private final List<FS_Position__c> positionAMSAdminToLeaderList;

    @TestVisible
    private final Map<Id, FS_Position__c> changePositionMapByContactId;
    private final Map<Id, List<FS_Position__c>> allPositionByContactId;
    private final Map<Id, User> userMapByContactId;
    private final Map<Id, List<PagesApi__Community_Group_Member__c>> communityGroupMemberMapByContactId;

    private final Map<Id, PagesApi__Community_Group_Member__c> communityGroupMemberByContactId;

    private final Map<Id, Contact> newContactMapByUserId;

    public FS_LeaderUserService() {
        this.positionToUpgradeList = new List<FS_Position__c>();
        this.positionToDowngradeList = new List<FS_Position__c>();
        this.positionLeaderToAMSAdminList = new List<FS_Position__c>();
        this.positionAMSAdminToLeaderList = new List<FS_Position__c>();
        this.positionToUpgradeAMSList = new List<FS_Position__c>();

        this.changePositionMapByContactId = new Map<Id, FS_Position__c>();
        this.allPositionByContactId = new Map<Id, List<FS_Position__c>>();
        this.userMapByContactId = new Map<Id, User>();
        this.communityGroupMemberMapByContactId = new Map<Id, List<PagesApi__Community_Group_Member__c>>();

        this.communityGroupMemberByContactId = new Map<Id, PagesApi__Community_Group_Member__c>();

        this.newContactMapByUserId = new Map<Id, Contact>();
    }

    // CG must be a Chapter and CG Status is FULL
    public void register(FS_Position__c position, FS_Position__c oldPosition) {
        if (position.FS_Position__c != oldPosition?.FS_Position__c ||
                position.FS_Is_Active__c != oldPosition?.FS_Is_Active__c) {

            // Potentially becoming a leader
            if (this.isLeaderPosition(position)) {
                this.changePositionMapByContactId.put(position.FS_Contact__c, position);
            }
            else if (!this.isLeaderPosition(position) && this.isLeaderPosition(oldPosition)) {
                this.changePositionMapByContactId.put(position.FS_Contact__c, position);
            }
        }
    }

    public void updateContactPendingActions(List<FS_Position__c> positions, Boolean isDeleted) {
        Set<Id> contactIds = new Set<Id>();
        for (FS_Position__c pos : positions) {
            if (pos.FS_Position__c == COMMUNICATION_OFFICER && pos.FS_Is_Active__c == true) {
                contactIds.add(pos.FS_Contact__c);
            }
        }
        List<Contact> contacts = [SELECT Id, ISOC_Pending_Actions__c, FS_Suppress_Background_Comms__c FROM Contact WHERE Id IN :contactIds];
        List<Contact> contactsToUpdate = new List<Contact>();
        String pendingAction = isDeleted ? REMOVE_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS : GRANT_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS;

        for (Contact con : contacts) {
                String currentPendingActions = con.ISOC_Pending_Actions__c == null ? '' : con.ISOC_Pending_Actions__c + ';';
                con.ISOC_Pending_Actions__c = currentPendingActions + pendingAction;
                contactsToUpdate.add(con);
        }

        update contactsToUpdate;
    }

    public void updateContactPendingActions(List<FS_Position__c> newPositions, List<FS_Position__c> oldPositions) {
        Set<Id> contactIds = new Set<Id>();
        for (Integer i = 0; i < newPositions.size(); i++) {
            FS_Position__c pos = newPositions.get(i);
            FS_Position__c oldPos = oldPositions.get(i);

            if (pos.FS_Position__c == COMMUNICATION_OFFICER && pos.FS_Is_Active__c != oldPos.FS_Is_Active__c) {
                contactIds.add(pos.FS_Contact__c);
            }
        }
        Map<Id, Contact> contacts = new Map<Id, Contact>([SELECT Id, ISOC_Pending_Actions__c, FS_Suppress_Background_Comms__c FROM Contact WHERE Id IN :contactIds]);
        List<Contact> contactsToUpdate = new List<Contact>();

        for (FS_Position__c pos : newPositions) {
            Contact con = contacts.get(pos.FS_Contact__c);
            if (con != null) {
                String currentPendingActions = con.ISOC_Pending_Actions__c == null ? '' : con.ISOC_Pending_Actions__c + ';';
                con.ISOC_Pending_Actions__c = currentPendingActions +
                        (pos.FS_Is_Active__c == true ? GRANT_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS : REMOVE_CHAPTER_DISTRIBUTED_MARKETING_PERMISSIONS);
                con.FS_Suppress_Background_Comms__c = true;
                contactsToUpdate.add(con);
            }
        }

        update contactsToUpdate;
    }

    private Boolean isLeaderPosition(FS_Position__c position) {
        if (position == null) {
            return false;
        }

        for (FS_Chapter_Leader__mdt chapterLeader : CHAPTER_LEADER_METADATA) {
            if (position.FS_Position__c == chapterLeader.FS_Leader_Role__c && position.FS_Is_Active__c) {
                return true;
            }
        }
        return false;
    }

    private FS_Chapter_Leader__mdt getChapterLeaderMeta(FS_Position__c position) {
        for (FS_Chapter_Leader__mdt chapterLeader : CHAPTER_LEADER_METADATA) {
            if (position.FS_Position__c == chapterLeader.FS_Leader_Role__c && position.FS_Is_Active__c) {
                return chapterLeader;
            }
        }
        return null;
    }

    private void cacheCommunityGroupsAndMembers() {
        Set<Id> communityGroupMemberIdSet = new Set<Id>();

        for (FS_Position__c position : this.changePositionMapByContactId.values()) {
            communityGroupMemberIdSet.add(position.FS_Community_Group_Member__c);
        }

        for (PagesApi__Community_Group_Member__c communityGroupMember : [
                SELECT PagesApi__Contact__c, PagesApi__Is_Active__c,
                        PagesApi__Community_Group__r.PagesApi__Is_Published__c,
                        PagesApi__Community_Group__r.PagesApi__Type__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id IN :communityGroupMemberIdSet
        ]) {
            communityGroupMemberByContactId.put(communityGroupMember.PagesApi__Contact__c, communityGroupMember);
        }
    }

    private void cacheUsers() {
        List<User> userList = [
                SELECT ProfileId, ContactId
                FROM User
                WHERE ContactId IN :this.changePositionMapByContactId.keySet() AND
                IsActive = TRUE
        ];

        for (User u : userList) {
            this.userMapByContactId.put(u.ContactId, u);
        }
    }

    private void filterOutPositions() {
        for (PagesApi__Community_Group_Member__c communityGroupMember : this.communityGroupMemberByContactId.values()) {
            if (!(communityGroupMember.PagesApi__Community_Group__r.PagesApi__Is_Published__c &&
                  communityGroupMember.PagesApi__Community_Group__r.PagesApi__Type__c == COMMUNITY_GROUP_TYPE_CHAPTER)) {
                System.debug('Position filtered out');
                this.changePositionMapByContactId.remove(communityGroupMember.PagesApi__Contact__c);
            }
        }
    }

    private void cacheChangePositions() {
        List<FS_Position__c> changePositionList = [
                SELECT FS_Community_Group__r.ISOC_Account__c, FS_Community_Group__r.ISOC_Public_Group_Sharing_Name__c,
                        FS_Contact__c, FS_Position__c, FS_Contact__r.AccountId, FS_Contact__r.FS_Original_Account__c
                FROM FS_Position__c
                WHERE FS_Community_Group_Member__r.PagesApi__Community_Group__r.ISOC_Status__c = :COMMUNITY_GROUP_STATUS_FULL AND
                      FS_Community_Group_Member__r.PagesApi__Community_Group__r.PagesApi__Type__c = :COMMUNITY_GROUP_TYPE_CHAPTER AND
                      Id IN :this.changePositionMapByContactId.values()
        ];

        this.changePositionMapByContactId.clear();
        for (FS_Position__c position : changePositionList) {
            this.changePositionMapByContactId.put(position.FS_Contact__c, position);
        }
    }

    private void cacheAllPositions() {
        List<FS_Position__c> positionList = [
                SELECT FS_Position__c, FS_Contact__c, FS_Is_Active__c
                FROM FS_Position__c
                WHERE FS_Community_Group_Member__r.PagesApi__Community_Group__r.ISOC_Status__c = :COMMUNITY_GROUP_STATUS_FULL AND
                      FS_Community_Group_Member__r.PagesApi__Community_Group__r.PagesApi__Type__c = :COMMUNITY_GROUP_TYPE_CHAPTER AND
                      FS_Contact__c IN :this.changePositionMapByContactId.keySet()

        ];

        for (FS_Position__c position : positionList) {
            if (!this.allPositionByContactId.containsKey(position.FS_Contact__c)) {
                this.allPositionByContactId.put(position.FS_Contact__c, new List<FS_Position__c>());
            }
            this.allPositionByContactId.get(position.FS_Contact__c).add(position);
        }
    }

    private void determineUpgradeDowngrade() {
        for (Id contactId : this.allPositionByContactId.keySet()) {
            User u = this.userMapByContactId.get(contactId);

            Integer leaderAMSPositionCount = 0;
            Integer leaderPositionCount = 0;
            Integer nonLeaderPositionCount = 0;

            for (FS_Position__c position : this.allPositionByContactId.get(contactId)) {
                FS_Chapter_Leader__mdt chapterLeader = this.getChapterLeaderMeta(position);

                if (chapterLeader == null) {
                    nonLeaderPositionCount += 1;
                }
                else if (chapterLeader.FS_Is_AMS_Admin_Role__c) {
                    leaderAMSPositionCount += 1;
                }
                else {
                    leaderPositionCount += 1;
                }
            }

            if (leaderPositionCount == 0 && leaderAMSPositionCount == 0) {
                if (u.ProfileId == LEADER_PROFILE_ID || u.ProfileId == LEADER_AMS_PROFILE_ID) {
                    this.positionToDowngradeList.add(this.changePositionMapByContactId.get(contactId));
                } else {
                    this.changePositionMapByContactId.remove(contactId);
                }
            }
            else if (leaderAMSPositionCount > 0) {
                if (u.ProfileId != LEADER_AMS_PROFILE_ID) {
                    if (u.ProfileId == LEADER_PROFILE_ID) {
                        this.positionLeaderToAMSAdminList.add(this.changePositionMapByContactId.get(contactId));
                        this.changePositionMapByContactId.remove(contactId);
                    } else {
                        this.positionToUpgradeAMSList.add(this.changePositionMapByContactId.get(contactId));
                    }
                } else {
                    this.changePositionMapByContactId.remove(contactId);
                }
            }
            else if (leaderPositionCount > 0) {
                if (u.ProfileId == LEADER_AMS_PROFILE_ID && leaderAMSPositionCount == 0) {
                    this.positionAMSAdminToLeaderList.add(this.changePositionMapByContactId.get(contactId));
                    this.changePositionMapByContactId.remove(contactId);
                }
                else if (u.ProfileId != LEADER_AMS_PROFILE_ID && u.ProfileId != LEADER_PROFILE_ID) {
                    this.positionToUpgradeList.add(this.changePositionMapByContactId.get(contactId));
                } else {
                    this.changePositionMapByContactId.remove(contactId);
                }
            }
            else {
                this.changePositionMapByContactId.remove(contactId);
            }
        }
    }

    private void cacheCommunityGroupMembers() {
        List<PagesApi__Community_Group_Member__c> communityGroupMemberList = [
                SELECT PagesApi__Contact__c, PagesApi__Contact__r.FS_Original_Account__c,
                        PagesApi__Community_Group__r.ISOC_Account__c
                FROM PagesApi__Community_Group_Member__c
                WHERE PagesApi__Contact__c IN :this.changePositionMapByContactId.keySet()
        ];

        for (PagesApi__Community_Group_Member__c communityGroupMember : communityGroupMemberList) {
            if (!this.communityGroupMemberMapByContactId.containsKey(communityGroupMember.PagesApi__Contact__c)) {
                this.communityGroupMemberMapByContactId.put(communityGroupMember.PagesApi__Contact__c, new List<PagesApi__Community_Group_Member__c>());
            }
            this.communityGroupMemberMapByContactId.get(communityGroupMember.PagesApi__Contact__c).add(communityGroupMember);
        }
    }

    private void changeContactAccounts() {
        List<Contact> contactToUpdateList = new List<Contact>();

        for (FS_Position__c position : this.changePositionMapByContactId.values()) {
            FS_Position__c changePosition = this.changePositionMapByContactId.get(position.FS_Contact__c);
            this.updateContactAccounts(changePositionMapByContactId.values(), changePosition);
            contactToUpdateList.add(position.FS_Contact__r);
        }

        if (!testDoNotUpdateContacts) {
            update contactToUpdateList;
        }
    }

    private void updateContactAccounts(List<FS_Position__c> positionList, FS_Position__c changePosition) {
        for (FS_Position__c position : positionList) {
            if (position.Id == changePosition.Id) {
                if (position.FS_Contact__r.FS_Original_Account__c == null) {
                    position.FS_Contact__r.FS_Original_Account__c = position.FS_Contact__r.AccountId;
                    position.FS_Contact__r.AccountId = changePosition.FS_Community_Group__r.ISOC_Account__c;
                }
                break;
            }
        }
    }

    @TestVisible
    private void markContactsForUpgradeDowngrade() {
        Map<Id, Contact> contactToUpdateMap = new Map<Id, Contact>();
        for (FS_Position__c positionToUpgrade : this.positionToUpgradeList) {
            contactToUpdateMap.put(positionToUpgrade.FS_Contact__c, new Contact(
                    Id = positionToUpgrade.FS_Contact__c,
                    FS_Upgrade_User__c = true,
                    FS_Downgrade_User__c = false,
                    FS_Leader_To_AMS_Admin__c = false,
                    FS_AMS_Admin_To_Leader__c = false,
                    FS_Upgrade_User_AMS__c = false,
                    FS_Suppress_Background_Comms__c = true
            ));
        }
        for (FS_Position__c positionToUpgrade : this.positionToUpgradeAMSList) {
            contactToUpdateMap.put(positionToUpgrade.FS_Contact__c, new Contact(
                    Id = positionToUpgrade.FS_Contact__c,
                    FS_Upgrade_User__c = true,
                    FS_Downgrade_User__c = false,
                    FS_Leader_To_AMS_Admin__c = false,
                    FS_AMS_Admin_To_Leader__c = false,
                    FS_Upgrade_User_AMS__c = true,
                    FS_Suppress_Background_Comms__c = true
            ));
        }
        for (FS_Position__c positionToDowngrade : this.positionToDowngradeList) {
            contactToUpdateMap.put(positionToDowngrade.FS_Contact__c, new Contact(
                    Id = positionToDowngrade.FS_Contact__c,
                    FS_Upgrade_User__c = false,
                    FS_Downgrade_User__c = true,
                    FS_Leader_To_AMS_Admin__c = false,
                    FS_AMS_Admin_To_Leader__c = false,
                    FS_Upgrade_User_AMS__c = false,
                    FS_Suppress_Background_Comms__c = true
            ));
        }
        for (FS_Position__c positionToDowngrade : this.positionLeaderToAMSAdminList) {
            contactToUpdateMap.put(positionToDowngrade.FS_Contact__c, new Contact(
                    Id = positionToDowngrade.FS_Contact__c,
                    FS_Upgrade_User__c = false,
                    FS_Downgrade_User__c = false,
                    FS_Leader_To_AMS_Admin__c = true,
                    FS_AMS_Admin_To_Leader__c = false,
                    FS_Upgrade_User_AMS__c = false,
                    FS_Suppress_Background_Comms__c = true
            ));
        }
        for (FS_Position__c positionToDowngrade : this.positionAMSAdminToLeaderList) {
            contactToUpdateMap.put(positionToDowngrade.FS_Contact__c, new Contact(
                    Id = positionToDowngrade.FS_Contact__c,
                    FS_Upgrade_User__c = false,
                    FS_Downgrade_User__c = false,
                    FS_Leader_To_AMS_Admin__c = false,
                    FS_AMS_Admin_To_Leader__c = true,
                    FS_Upgrade_User_AMS__c = false,
                    FS_Suppress_Background_Comms__c = true
            ));
        }

        update contactToUpdateMap.values();
    }

    public void prepare() {
        this.cacheCommunityGroupsAndMembers();
        this.filterOutPositions();

        this.cacheUsers();
        this.cacheAllPositions();
        this.determineUpgradeDowngrade();
        this.cacheChangePositions();
        this.cacheCommunityGroupMembers();
        this.changeContactAccounts();
        this.markContactsForUpgradeDowngrade();
    }
}