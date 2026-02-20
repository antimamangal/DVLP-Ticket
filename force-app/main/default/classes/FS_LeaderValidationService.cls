public inherited sharing class FS_LeaderValidationService {
    private static final String TYPE_COMMUNITY_GROUP_CHAPTER = 'Chapter';
    private static final List<FS_Chapter_Leader__mdt> CHAPTER_LEADER_METADATA = FS_Chapter_Leader__mdt.getAll().values();

    private final List<FS_Position__c> positionToProcessList;
    private final Map<Id, FS_Position__c> oldPositionByIdMap;

    private final Set<Id> contactIdSet;

    private final Map<Id, List<FS_Position__c>> cachedPositionListByContactId;

    public FS_LeaderValidationService() {
        this.positionToProcessList = new List<FS_Position__c>();
        this.oldPositionByIdMap = new Map<Id, FS_Position__c>();

        this.contactIdSet = new Set<Id>();

        this.cachedPositionListByContactId = new Map<Id, List<FS_Position__c>>();
    }

    public void registerPosition(FS_Position__c position, FS_Position__c oldPosition) {
        if (this.isUpdatedOrInserted(position, oldPosition) && this.hasValidRole(position)) {
            this.positionToProcessList.add(position);
            this.contactIdSet.add(position.FS_Contact__c);

            if (oldPosition != null) {
                this.oldPositionByIdMap.put(position.Id, oldPosition);
            }
        }
    }

    private Boolean isUpdatedOrInserted(FS_Position__c position, FS_Position__c oldPosition) {
        return position.FS_Position__c != oldPosition?.FS_Position__c || position.FS_Is_Active__c != oldPosition?.FS_Is_Active__c;
    }

    private Boolean hasValidRole(FS_Position__c position) {
        for (FS_Chapter_Leader__mdt chapterLeader : CHAPTER_LEADER_METADATA) {
            if (chapterLeader.FS_Leader_Role__c == position.FS_Position__c) {
                return true;
            }
        }
        return false;
    }

    private void process(FS_Position__c position) {
        List<FS_Position__c> existingLeaderPositionList = this.cachedPositionListByContactId.get(position.FS_Contact__c);
        if (existingLeaderPositionList != null) {
            for (FS_Position__c existingPosition : existingLeaderPositionList) {
                if (existingPosition.Id != position.Id &&
                        existingPosition.FS_Community_Group__c != position.FS_Community_Group__c) {

                    position.addError(String.format(Label.FS_Leader_Validation_Rule_Message, new List<String> {
                            existingPosition.FS_Position__c,
                            existingPosition.FS_Community_Group__r.Name
                    }));
                }
            }
        }
    }

    public void process() {
        this.cache();
        for (FS_Position__c position : this.positionToProcessList) {
            this.process(position);
        }
    }

    private void cache() {
        List<FS_Position__c> positionList = [
                SELECT FS_Contact__c, FS_Position__c,
                        FS_Community_Group__r.Name, FS_Community_Group__c
                FROM FS_Position__c
                WHERE FS_Contact__c IN :this.contactIdSet AND
                (
                        FS_Position_Start_Date__c > TODAY OR
                        FS_Position_End_Date__c > TODAY
                ) AND FS_Community_Group__r.PagesApi__Type__c = :TYPE_COMMUNITY_GROUP_CHAPTER
        ];

        for (FS_Position__c position : positionList) {
            if (!this.cachedPositionListByContactId.containsKey(position.FS_Contact__c)) {
                this.cachedPositionListByContactId.put(position.FS_Contact__c, new List<FS_Position__c>());
            }
            this.cachedPositionListByContactId.get(position.FS_Contact__c).add(position);
        }
    }
}