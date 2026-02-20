global without sharing class FS_TerminatePositionValidationRR extends Framework.Domain {

    private static final String COMMUNITY_GROUP_TYPE_CHAPTER = 'Chapter';

    public FS_TerminatePositionValidationRR(List<FS_Community_Group_Member_Term__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_TerminatePositionValidationRR(sObjectList);
        }
    }

    global override void afterUpdate(Map<Id, SObject> existingRecords) {
        List<FS_Community_Group_Member_Term__c> termToCacheList = new List<FS_Community_Group_Member_Term__c>();
        for (SObject sObj : this.records) {
            termToCacheList.add( (FS_Community_Group_Member_Term__c) sObj );
        }

        Map<Id, FS_Community_Group_Member_Term__c> termMap = this.getTermMap(termToCacheList);

        List<FS_Community_Group_Member_Term__c> termListToValidate = new List<FS_Community_Group_Member_Term__c>();
        for (SObject sObj : this.records) {
            FS_Community_Group_Member_Term__c cacheTerm = termMap.get(sObj.Id);

            FS_Community_Group_Member_Term__c term = (FS_Community_Group_Member_Term__c) sObj;
            FS_Community_Group_Member_Term__c oldTerm = (FS_Community_Group_Member_Term__c) existingRecords.get(sObj.Id);

            if (cacheTerm.FS_Community_Group_Member__r.PagesApi__Community_Group__r.PagesApi__Type__c == COMMUNITY_GROUP_TYPE_CHAPTER &&
                    !term.FS_Is_Active__c &&
                    term.FS_Is_Active__c != oldTerm.FS_Is_Active__c) {

                termListToValidate.add(term);
            }
        }

        Map<Id, List<FS_Position__c>> positionByContactId = this.getActivePositionsByContactId(termListToValidate);

        for (FS_Community_Group_Member_Term__c term : termListToValidate) {
            List<FS_Position__c> positionList = positionByContactId.get(term.FS_Community_Group_Member__c);
            if (positionList != null && !positionList.isEmpty()) {
                term.addError(this.getErrorMessage(termMap.get(term.Id)));
            }
        }
    }

    private Map<Id, FS_Community_Group_Member_Term__c> getTermMap(List<FS_Community_Group_Member_Term__c> termList) {
        termList = [
                SELECT FS_Community_Group_Member__r.PagesApi__Community_Group__r.Name,
                        FS_Community_Group_Member__r.PagesApi__Contact__r.Name,
                        FS_Community_Group_Member__r.PagesApi__Community_Group__r.PagesApi__Type__c
                FROM FS_Community_Group_Member_Term__c
                WHERE Id IN :termList
        ];

        Map<Id, FS_Community_Group_Member_Term__c> termMap = new Map<Id, FS_Community_Group_Member_Term__c>();
        for (FS_Community_Group_Member_Term__c term : termList) {
            termMap.put(term.Id, term);
        }

        return termMap;
    }

    private Map<Id, List<FS_Position__c>> getActivePositionsByContactId(List<FS_Community_Group_Member_Term__c> termList) {
        Set<Id> communityGroupMemberIdSet = new Set<Id>();
        for (FS_Community_Group_Member_Term__c term : termList) {
            communityGroupMemberIdSet.add(term.FS_Community_Group_Member__c);
        }

        Map<Id, List<FS_Position__c>> positionListByContactIdMap = new Map<Id, List<FS_Position__c>>();
        List<FS_Position__c> positionList = [
                SELECT FS_Contact__c,
                        FS_Community_Group_Member__r.PagesApi__Community_Group__r.Name
                FROM FS_Position__c
                WHERE FS_Community_Group_Member__c IN :communityGroupMemberIdSet AND
                FS_Is_Active__c = TRUE
        ];

        for (FS_Position__c position : positionList) {
            if (!positionListByContactIdMap.containsKey(position.FS_Community_Group_Member__c)) {
                positionListByContactIdMap.put(position.FS_Community_Group_Member__c, new List<FS_Position__c>());
            }
            positionListByContactIdMap.get(position.FS_Community_Group_Member__c).add(position);
        }

        return positionListByContactIdMap;
    }

    private String getErrorMessage(FS_Community_Group_Member_Term__c term) {
        String termName = term.FS_Community_Group_Member__r.PagesApi__Community_Group__r.Name;
        String contactName = term.FS_Community_Group_Member__r.PagesApi__Contact__r.Name;
        return String.format(Label.FS_Term_Position_Validation_Error, new List<String> {
                contactName,
                termName
        });
    }
}