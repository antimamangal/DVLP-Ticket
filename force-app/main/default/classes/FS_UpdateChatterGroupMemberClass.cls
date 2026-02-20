/**
* /*************************************************************************
*
* fusionSpan CONFIDENTIAL
* __________________
*
*  All Rights Reserved.
*
* NOTICE:  All information contained herein is, and remains
* the property of fusionSpan LLC,
* The intellectual and technical concepts contained
* herein are proprietary to fusionSpan
* and may be covered by U.S. and Foreign Patents,
* patents in process, and are protected by trade secret or copyright law.
* Dissemination of this information or reproduction of this material
* is strictly forbidden unless prior written permission is obtained
* from fusionSpan.
*/

/**
 * @description Helper class to update PagesApi__Chatter_Group_Member_Id__c on PagesApi__Community_Group_Member__c
 */
@SuppressWarnings('PMD.StdCyclomaticComplexity, PMD.CyclomaticComplexity')
public without sharing class FS_UpdateChatterGroupMemberClass {
    /**
     * @description To update PagesApi__Chatter_Group_Member_Id__c on PagesApi__Community_Group_Member__c
     * @param cgmList List of PagesApi__Community_Group_Member__c
     * @return List of PagesApi__Community_Group_Member__c
     */
    public static List<PagesApi__Community_Group_Member__c> updateChatterGroupMember(List<PagesApi__Community_Group_Member__c> cgmList) {
        Set<Id> conId = new Set<Id>();//Contacts Id set
        Set<String> chatterGroupMemberIds = new Set<String>();//chatter group member ids set
        Set<Id> communityGroupsIds = new Set<Id>();//community group ids set
        buildContactIdAndChatterGroupMemberIdAndCommunityGroupIdSet(cgmList, conId, chatterGroupMemberIds, communityGroupsIds);

        Map<Id, Contact> conMap = new Map<Id, Contact>([SELECT Id FROM Contact WHERE Id IN :conId]); // Contacts map
        List<User> usersList = [SELECT Id, IsActive, ContactId FROM User WHERE ContactId IN :conId WITH SECURITY_ENFORCED]; // Users list
        Map<Id, User> usersMap = new Map<Id, User>(); // Users map from above users list

        for (User userInLoop : usersList) {
            usersMap.put(userInLoop.ContactId, userInLoop);
        }
        Map<Id, PagesApi__Community_Group__c> communityGroupsMap = new Map<Id, PagesApi__Community_Group__c>([
                SELECT Id, Name, PagesApi__Chatter_Group_Id__c, PagesApi__Community_Network_ID__c
                FROM PagesApi__Community_Group__c
                WHERE Id IN :communityGroupsIds
        ]);
        Set<Id> chatterGroupIds = new Set<Id>();//chatter group ids set
        for (PagesApi__Community_Group__c cg : communityGroupsMap.values()) {
            chatterGroupIds.add(cg.PagesApi__Chatter_Group_Id__c);
        }

        // Get valid chatter group ids
        Set<Id> validChatterGroupIds = (new Map<Id, CollaborationGroup>([SELECT Id FROM CollaborationGroup WHERE Id IN :chatterGroupIds AND NetworkId != NULL])).keySet();

        Map<Id, CollaborationGroupMember> chatterGroupMembersMap = new Map<Id, CollaborationGroupMember>([
                SELECT Id
                FROM CollaborationGroupMember
                WHERE Id IN :chatterGroupMemberIds
        ]);
        Map<String, Id> userIdToChatterIdMap = getUserIdChatterIdToChatterGroupMemberIdMap(usersList);
        List<CollaborationGroupMember> cgmListToDelete = new List<CollaborationGroupMember>();
        List<PagesApi__Community_Group_Member__c> groupMembersToUpdate = new List<PagesApi__Community_Group_Member__c>();
        Map<Id, CollaborationGroupMember> cgmIdToNewCollaborationGroupMember = new Map<Id, CollaborationGroupMember>();
        for (PagesApi__Community_Group_Member__c cgm : cgmList) {
            try {
                Contact conFromMap = conMap.get(cgm.PagesApi__Contact__c);
                User oneUser = usersMap.get(conFromMap.Id);

                if (oneUser != null) {
                    Id collaborationGroupMemberId = userIdToChatterIdMap.get(getCollabUserKey(oneUser.Id, cgm.PagesApi__Community_Group__r.PagesApi__Chatter_Group_Id__c));
                    addGroupMembersToListForUpdate(conMap, oneUser, cgm, chatterGroupMembersMap, cgmListToDelete, groupMembersToUpdate, collaborationGroupMemberId, cgmIdToNewCollaborationGroupMember, validChatterGroupIds);
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, e);
                System.debug(LoggingLevel.ERROR, 'FS Error: CGM Id - ' + cgm.Id);
            }
        }
        try {
            if (!cgmListToDelete.isEmpty()) {
                delete cgmListToDelete; //NOPMD
            }
            if (!cgmIdToNewCollaborationGroupMember.isEmpty()) {
                insert cgmIdToNewCollaborationGroupMember.values();
                for (Id tempCGMId : cgmIdToNewCollaborationGroupMember.keySet()) {
                    groupMembersToUpdate.add(
                            new PagesApi__Community_Group_Member__c(
                                    Id = tempCGMId,
                                    PagesApi__Chatter_Group_Member_Id__c = cgmIdToNewCollaborationGroupMember.get(tempCGMId).Id
                            )
                    );
                }
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'FS Error: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'FS Error: ' + e.getStackTraceString());
        }
        return groupMembersToUpdate;
    }

    private static Map<String, Id> getUserIdChatterIdToChatterGroupMemberIdMap(List<User> usersList) {
        List<CollaborationGroupMember> collaborationGroupMembers = new List<CollaborationGroupMember>([
                SELECT Id, MemberId, CollaborationGroupId
                FROM CollaborationGroupMember
                WHERE MemberId IN :usersList
        ]);

        Map<String, Id> userIdToChatterIdMap = new Map<String, Id>();
        for (CollaborationGroupMember chatterGroupMember : collaborationGroupMembers) {
            userIdToChatterIdMap.put(getCollabUserKey(chatterGroupMember.MemberId, chatterGroupMember.CollaborationGroupId), chatterGroupMember.Id);
        }
        return userIdToChatterIdMap;
    }

    private static String getCollabUserKey(Id userId, Id collaborationGroupId) {
        return userId + ' ' + collaborationGroupId;
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void buildContactIdAndChatterGroupMemberIdAndCommunityGroupIdSet(List<PagesApi__Community_Group_Member__c> cgmList, Set<Id> conId, Set<String> chatterGroupMemberIds, Set<Id> communityGroupsIds) {
        for (PagesApi__Community_Group_Member__c cgm : cgmList) {
            if (cgm.PagesApi__Contact__c != null) {
                conId.add(cgm.PagesApi__Contact__c);
            }
            if (cgm.PagesApi__Chatter_Group_Member_Id__c != null) {
                chatterGroupMemberIds.add(cgm.PagesApi__Chatter_Group_Member_Id__c);
            }
            if (cgm.PagesApi__Community_Group__c != null) {
                communityGroupsIds.add(cgm.PagesApi__Community_Group__c);
            }
        }
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void addGroupMembersToListForUpdate(Map<Id, Contact> conMap, User oneUser, PagesApi__Community_Group_Member__c cgm, Map<Id, CollaborationGroupMember> chatterGroupMembersMap, List<CollaborationGroupMember> cgmListToDelete, List<PagesApi__Community_Group_Member__c> groupMembersToUpdate, Id collaborationGroupMemberId, Map<Id, CollaborationGroupMember> cgmIdToNewCollaborationGroupMember, Set<Id> validChatterGroupIds) {
        if (conMap != null && oneUser != null && oneUser.IsActive == true && cgm.PagesApi__Status__c != 'Active' &&
                cgm.PagesApi__Contact__c == oneUser.ContactId && chatterGroupMembersMap.get(cgm.PagesApi__Chatter_Group_Member_Id__c) != null) {
            CollaborationGroupMember cgmToDeactivate = chatterGroupMembersMap.get(cgm.PagesApi__Chatter_Group_Member_Id__c);
            cgmListToDelete.add(cgmToDeactivate);
            cgm.PagesApi__Chatter_Group_Member_Id__c = '';
            groupMembersToUpdate.add(cgm);
        } else if (cgm.PagesApi__Chatter_Group_Member_Id__c != '' && cgm.PagesApi__Chatter_Group_Member_Id__c != null && chatterGroupMembersMap.get(cgm.PagesApi__Chatter_Group_Member_Id__c) == null) {
            cgm.PagesApi__Chatter_Group_Member_Id__c = '';
            groupMembersToUpdate.add(cgm);
        } else if (conMap != null && oneUser != null && oneUser.IsActive == true && cgm.PagesApi__Status__c == 'Active' &&
                cgm.PagesApi__Contact__c == oneUser.ContactId && collaborationGroupMemberId != null) {
            cgm.PagesApi__Chatter_Group_Member_Id__c = collaborationGroupMemberId;
            groupMembersToUpdate.add(cgm);
        } else if (conMap != null && oneUser != null && oneUser.IsActive == true && cgm.PagesApi__Status__c == 'Active'
                && cgm.PagesApi__Contact__c == oneUser.ContactId && collaborationGroupMemberId == null
                && cgm.PagesApi__Community_Group__r.PagesApi__Chatter_Group_Id__c != null
                && validChatterGroupIds.contains(cgm.PagesApi__Community_Group__r.PagesApi__Chatter_Group_Id__c)) {
            cgmIdToNewCollaborationGroupMember.put(
                    cgm.Id, new CollaborationGroupMember(
                            CollaborationGroupId = cgm.PagesApi__Community_Group__r.PagesApi__Chatter_Group_Id__c,
                            MemberId = oneUser.Id
                    )
            );
        }
    }
}