/**
 * Created by bdogan on 5/1/24.
 */

global without sharing class ISOC_LimitChapterLeaderPositionRR extends Framework.Domain {
    private final static String CHAPTER = 'Chapter';
    private final static String SEPARATOR = '~';
    private static Date DATE_RANGE_START;
    private static Date DATE_RANGE_END;
    private static Map<String, String> exceedingPositionKeyAgainstCommunityGroupMap = new Map<String, String>();
    private static Map<String, String> exceedingPositionKeyAgainstCommunityGroupMemberMap = new Map<String, String>();
    private static Map<String, Integer> positionNameLimitMap;

    public ISOC_LimitChapterLeaderPositionRR(List<FS_Position__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new ISOC_LimitChapterLeaderPositionRR(sObjectList);
        }
    }

    public override void beforeInsert() {
        Framework.Log.push(ISOC_LimitChapterLeaderPositionRR.class.getName(), 'beforeInsert');
        processPositions(records);
        Framework.Log.pop();
    }

    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(ISOC_LimitChapterLeaderPositionRR.class.getName(), 'beforeUpdate');
        processPositions(records);
        Framework.Log.pop();
    }

    private static void processPositions(List<FS_Position__c> positions) {
        if (!System.isBatch()) {
            List<FS_Position__c> positionList = new List<FS_Position__c>();
            Set<Id> communityGroupIdSet = new Set<Id>();
            Set<Id> positionIdSet = new Set<Id>();
            Set<String> positionNameSet = new Set<String>();
            for (FS_Position__c position : positions) {
                if (position.FS_Community_Group_Type__c == CHAPTER) {
                    positionList.add(position);
                    communityGroupIdSet.add(position.FS_Community_Group__c);
                    positionNameSet.add(position.FS_Position__c);
                    positionIdSet.add(position.Id);
                }
            }
    
            if (positionList.size() == 0) {
                return;
            }
    
            calculateDateRange(positionList);
    
            List<FS_Position__c> associatedPositionList = getAssociatedPositionsFallInDateRange(communityGroupIdSet, positionNameSet, positionIdSet);
    
            associatedPositionList.addAll(positions);
    
            List<Date> startDatesAsOrderedList = getAllStartDatesAsOrderedList(associatedPositionList);
    
            Map<String, Integer> positionNamePositionLimitMap = getPositionNamePositionLimitMap();
            for (Date startDate : startDatesAsOrderedList) {
                calculatePositionCountForEachStartDate(startDate, associatedPositionList, positionNamePositionLimitMap);
            }
    
            checkPositionCountAndAddErrorMessage(positions);
        }
    }

    private static void calculateDateRange(List<FS_Position__c> positionList) {
        DATE_RANGE_START = positionList[0].FS_Position_Start_Date__c;
        DATE_RANGE_END = positionList[0].FS_Position_End_Date__c;

        for (FS_Position__c position : positionList) {
            if (position.FS_Position_Start_Date__c < DATE_RANGE_START) {
                DATE_RANGE_START = position.FS_Position_Start_Date__c;
            }
            if (position.FS_Position_End_Date__c > DATE_RANGE_END) {
                DATE_RANGE_END = position.FS_Position_End_Date__c;
            }
        }
    }

    private static List<FS_Position__c> getAssociatedPositionsFallInDateRange(Set<Id> communityGroupIdSet, Set<String> positionNameSet, Set<Id> positionIdSet) {
        return [
                SELECT Id,
                        FS_Community_Group_Type__c,
                        FS_Community_Group__c,
                        FS_Community_Group_Member__c,
                        FS_Position_Start_Date__c,
                        FS_Position_End_Date__c,
                        FS_Position__c,
                        FS_Is_Active__c
                FROM FS_Position__c
                WHERE FS_Position_Start_Date__c <= :DATE_RANGE_END
                AND FS_Position_End_Date__c >= :DATE_RANGE_START
                AND FS_Community_Group__c IN :communityGroupIdSet
                AND FS_Position__c IN :positionNameSet
                AND Id NOT IN :positionIdSet
                AND FS_Community_Group__r.PagesApi__Type__c = :CHAPTER
        ];
    }

    private static List<Date> getAllStartDatesAsOrderedList(List<FS_Position__c> positionList) {
        Set<Date> dateSet = new Set<Date>();

        for (FS_Position__c position : positionList) {
            // We need to check only for Start Date as it increases # of Positions
            // No need to check for End Date, nothing happens if it is added into the list.
            dateSet.add(position.FS_Position_Start_Date__c);
        }

        List<Date> allStartDateEndDateOrderedList = new List<Date>(dateSet);
        allStartDateEndDateOrderedList.sort();
        return allStartDateEndDateOrderedList;
    }
    private static void calculatePositionCountForEachStartDate(Date controlDate, List<FS_Position__c> positions, Map<String, Integer> positionNamePositionLimitMap) {
        Map<String, Integer> positionKeyCommunityGroupCountMap = new Map<String, Integer>();
        Map<String, Integer> positionKeyCommunityGroupMemberCountMap = new Map<String, Integer>();

        for (FS_Position__c position : positions) {
            if (position.FS_Position_Start_Date__c <= controlDate && position.FS_Position_End_Date__c >= controlDate) {
                // We don't need to differentiate by CGM, thus we set CGId on purpose
                String positionKeyCommunityGroup = generateKey(position.FS_Community_Group__c, position.FS_Community_Group__c, position.FS_Position__c);
                // We need to differentiate by CGM
                String positionKeyCommunityGroupMember = generateKey(position.FS_Community_Group__c, position.FS_Community_Group_Member__c, position.FS_Position__c);

                addPositionCount(positionKeyCommunityGroup, positionKeyCommunityGroupCountMap);
                addPositionCount(positionKeyCommunityGroupMember, positionKeyCommunityGroupMemberCountMap);
            }
        }

        checkPositionCountAgainstAllowedLimit(positionKeyCommunityGroupCountMap, exceedingPositionKeyAgainstCommunityGroupMap, positionNamePositionLimitMap);

        checkPositionCountAgainstAllowedLimit(positionKeyCommunityGroupMemberCountMap, exceedingPositionKeyAgainstCommunityGroupMemberMap, null);
    }

    private static String generateKey(Id communityGroupId, Id communityGroupMemberId, String positionName) {
        return communityGroupId + SEPARATOR + communityGroupMemberId + SEPARATOR + positionName;
    }

    public static void addPositionCount(String positionKey, Map<String, Integer> positionKeyPositionCountMap) {
        Integer positionCount = 1;
        if (positionKeyPositionCountMap.containsKey(positionKey)) {
            positionCount += positionKeyPositionCountMap.get(positionKey);
        }
        positionKeyPositionCountMap.put(positionKey, positionCount);
    }

    private static void checkPositionCountAgainstAllowedLimit(
            Map<String, Integer> positionKeyPositionCountMap,
            Map<String, String> exceedingPositionMap,
            Map<String, Integer> positionNamePositionLimitMap) {
        for (String key : positionKeyPositionCountMap.keySet()) {
            List<String> keyElements = key.split(SEPARATOR);
            String positionName = keyElements[2]; // Key : CommunityGroupId + CommunityGroupMemberId + PositionName
            Integer positionCount = positionKeyPositionCountMap.get(key);

            if (positionCount > 1 && (positionNamePositionLimitMap == null || positionNamePositionLimitMap.containsKey(positionName))) {
                Integer positionLimit = 1;
                if (positionNamePositionLimitMap != null) {
                    positionLimit = positionNamePositionLimitMap.get(positionName);
                }

                // If any position count is greater than allowed limit then mark it
                if (positionCount > positionLimit) {
                    exceedingPositionMap.put(key, positionName);
                }
            }
        }
    }

    private static void checkPositionCountAndAddErrorMessage(List<FS_Position__c> positions) {
        for (FS_Position__c position : positions) {
            String positionKeyCG = generateKey(position.FS_Community_Group__c, position.FS_Community_Group__c, position.FS_Position__c);
            String positionKeyCGM = generateKey(position.FS_Community_Group__c, position.FS_Community_Group_Member__c, position.FS_Position__c);

            if (exceedingPositionKeyAgainstCommunityGroupMap.containsKey(positionKeyCG)) {
   position.addError(System.Label.ISOC_Limit_Leadership_Position_Error);
}
			// Modified by Corinne Ogu 26 Nov 2024
			// Changed from position.addError(System.Label.ISOC_Limit_Leadership_Position_Error + ' ' + exceedingPositionKeyAgainstCommunityGroupMap.get(positionKeyCG));
            if (exceedingPositionKeyAgainstCommunityGroupMemberMap.containsKey(positionKeyCGM)) {
                position.addError(System.Label.ISOC_Limit_Leadership_Overlap_Error);
            }
        }
    }

    @TestVisible
    private static void setPositionNameLimitMap(Map<String, Integer> positionNameLimitMapIn) {
        positionNameLimitMap = positionNameLimitMapIn;
    }

    private static Map<String, Integer> getPositionNamePositionLimitMap() {
        if (positionNameLimitMap == null) {
            Map<String, ISOC_Limit_Chapter_Leader_Position__mdt> chapterLeaderPositionMap = ISOC_Limit_Chapter_Leader_Position__mdt.getAll();
            positionNameLimitMap = new Map<String, Integer>();
            for (ISOC_Limit_Chapter_Leader_Position__mdt chapterLeaderPosition : chapterLeaderPositionMap.values()) {
                if (chapterLeaderPosition.ISOC_Is_Active__c) {
                    positionNameLimitMap.put(chapterLeaderPosition.Label, (Integer) chapterLeaderPosition.ISOC_Max_Position_Count__c);
                }
            }
        }
        return positionNameLimitMap;
    }
}