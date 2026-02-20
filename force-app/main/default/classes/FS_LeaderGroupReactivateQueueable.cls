public without sharing class FS_LeaderGroupReactivateQueueable implements Queueable {

    private final List<String> errorList;

    private static final String LEADER_BADGE_TYPE_NAME = 'Leader';
    private static final Id LEADER_BADGE_TYPE_ID = [SELECT Id FROM OrderApi__Badge_Type__c WHERE Name = :LEADER_BADGE_TYPE_NAME].Id;

    private final List<User> insertedUserList;

    private final Map<Id, User> userMapByContactId;

    private Map<Id, OrderApi__Badge__c> badgeMapByContactId;

    private final Set<Id> contactNotInsertedIdSet;

    public FS_LeaderGroupReactivateQueueable(List<User> insertedUserList, List<String> errorList, Set<Id> contactNotInsertedIdSet) {
        this.errorList = errorList;
        this.insertedUserList = insertedUserList;
        this.contactNotInsertedIdSet =  contactNotInsertedIdSet;

        this.userMapByContactId = new Map<Id, User>();
        for (User u : this.insertedUserList) {
            this.userMapByContactId.put(u.ContactId, u);
        }
    }

    public void execute(QueueableContext context) {
        try {
            Map<Id, User> userMapById = new Map<Id, User>([
                    SELECT Contact.FS_Original_Account__c, Contact.FS_Upgrade_User__c,
                            Contact.FS_Downgrade_User__c, Contact.FS_Upgrade_User_AMS__c,
                            Contact.FS_AMS_Admin_To_Leader__c, Contact.FS_Leader_To_AMS_Admin__c
                    FROM User
                    WHERE ContactId IN :this.userMapByContactId.keySet()
            ]);

            this.createBadgeMap();

            List<PagesApi__Community_Group_Member__c> communityGroupMemberList = [
                    SELECT PagesApi__Contact__c, PagesApi__Status__c, (
                            SELECT FS_Is_Active__c
                            FROM Community_Group_Member_Terms__r
                    )
                    FROM PagesApi__Community_Group_Member__c
                    WHERE PagesApi__Contact__c IN :this.userMapByContactId.keySet()
            ];

            for (PagesApi__Community_Group_Member__c communityGroupMember : communityGroupMemberList) {
                communityGroupMember.PagesApi__User__c = this.userMapByContactId.get(communityGroupMember.PagesApi__Contact__c).Id;
            }

            Framework.Dispatcher.disableTriggerInContext.put('FS_Term__c', true);
            Framework.Dispatcher.disableTriggerInContext.put('PagesApi__Community_Group_Member__c', true);
            update communityGroupMemberList;
            Framework.Dispatcher.disableTriggerInContext.put('FS_Term__c', false);
            Framework.Dispatcher.disableTriggerInContext.put('PagesApi__Community_Group_Member__c', false);

            List<OrderApi__Badge__c> badgeToUpsertList = new List<OrderApi__Badge__c>();
            List<Contact> contactToUpdateList = new List<Contact>();

            for (Id contactId : this.userMapByContactId.keySet()) {
                if (this.contactNotInsertedIdSet.contains(contactId)) {
                    System.debug('Detected failed Contact - skipping');
                    continue;
                }

                Id userId = this.userMapByContactId.get(contactId).Id;
                User u = userMapById.get(userId);

                if (u.Contact.FS_Upgrade_User__c) {
                    badgeToUpsertList.add(new OrderApi__Badge__c(
                            OrderApi__Contact__c = contactId,
                            OrderApi__Badge_Type__c = LEADER_BADGE_TYPE_ID,
                            OrderApi__Is_Active__c = true,
                            OrderApi__Awarded_Date__c = System.today()
                    ));
                } else if (u.Contact.FS_Downgrade_User__c) {
                    OrderApi__Badge__c leaderBadge = this.badgeMapByContactId.get(contactId);
                    if (leaderBadge != null) {
                        leaderBadge.OrderApi__Is_Active__c = false;
                        leaderBadge.OrderApi__Expired_Date__c = System.today().addDays(-1);
                        badgeToUpsertList.add(leaderBadge);
                    }

                    u.Contact.AccountId = u.Contact.FS_Original_Account__c;
                    u.Contact.FS_Original_Account__c = null;
                }

                u.Contact.FS_Downgrade_User__c = false;
                u.Contact.FS_Upgrade_User__c = false;
                u.Contact.FS_Upgrade_User_AMS__c = false;

                contactToUpdateList.add(u.Contact);
            }

            if (!badgeToUpsertList.isEmpty()) {
                upsert badgeToUpsertList;
            }

            if (!contactToUpdateList.isEmpty()) {
                update contactToUpdateList;
            }

            // Deactivating and activating the CGM records to trigger Chatter Group Member ID generation
            this.reActivateCGMRecords(communityGroupMemberList);

            //Schedule Post Contact update batch
            this.schedulePostContactUpdateBatch(this.userMapByContactId.keySet());

        } catch (Exception e) {
            this.errorList.add(e.getStackTraceString());
        }

        if (!this.errorList.isEmpty()) {
            System.debug(LoggingLevel.ERROR, errorList);
            FS_LeaderEmailBuilder.sendErrorEmail(errorList);
        }
    }

    private void schedulePostContactUpdateBatch(Set<Id> contactIdSet) {
        System.debug('schedulePostContactUpdateBatch' + contactIdSet);
        if (contactIdSet.isEmpty()) {
            return;
        }
        List<Id> contactIdList = new List<Id>(contactIdSet);
        FS_Constants__mdt scheduleDelay = FS_Constants__mdt.getInstance('FS_PostContactUpdateBatchDelay');
        Integer delayInMinutes = 1;
        if (scheduleDelay != null) {
            delayInMinutes = (Integer) scheduleDelay.FS_Integer_Value__c;
        }
        Datetime scheduleTime = Datetime.now().addMinutes(delayInMinutes);
        String cronExp = '' + scheduleTime.second() + ' '
                + scheduleTime.minute() + ' '
                + scheduleTime.hour() + ' '
                + scheduleTime.day() + ' '
                + scheduleTime.month() + ' ? '
                + scheduleTime.year();
        String formattedTimestamp = Datetime.now().format('yyyyMMdd_HHmmss');

        // Schedule the job
        FS_PostContactUpdateBatch schedulerBatch = new FS_PostContactUpdateBatch(contactIdList);
        System.scheduleBatch(schedulerBatch, 'FS_PostContactUpdateBatch_' + formattedTimestamp, delayInMinutes);
        //System.schedule('FS PostContactUpdateBatch_' + formattedTimestamp, cronExp, schedulerBatch);
    }

    private void createBadgeMap() {
        this.badgeMapByContactId = new Map<Id, OrderApi__Badge__c>();

        List<OrderApi__Badge__c> badgeList = [
                SELECT OrderApi__Contact__c
                FROM OrderApi__Badge__c
                WHERE OrderApi__Contact__c IN :this.userMapByContactId.keySet() AND
                OrderApi__Badge_Type__c = :LEADER_BADGE_TYPE_ID
        ];
        for (OrderApi__Badge__c badge : badgeList) {
            this.badgeMapByContactId.put(badge.OrderApi__Contact__c, badge);
        }
    }

    private void reActivateCGMRecords(List<PagesApi__Community_Group_Member__c> communityGroupMemberList) {
        List<PagesApi__Community_Group_Member__c> communityGroupMemberToChangeStatusOf = new List<PagesApi__Community_Group_Member__c>();
        for (PagesApi__Community_Group_Member__c communityGroupMember : communityGroupMemberList) {
            if (communityGroupMember.PagesApi__Status__c == 'Active') {
                communityGroupMember.PagesApi__Status__c = 'Deactivated';
                communityGroupMemberToChangeStatusOf.add(communityGroupMember);
            }
        }
        update communityGroupMemberToChangeStatusOf;

        for (PagesApi__Community_Group_Member__c communityGroupMember : communityGroupMemberToChangeStatusOf) {
            communityGroupMember.PagesApi__Status__c = 'Active';
        }
        update communityGroupMemberToChangeStatusOf;
    }
}