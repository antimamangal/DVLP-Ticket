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
@SuppressWarnings('PMD.ApexDoc, PMD.ApexCRUDViolation, PMD.AvoidGlobalModifier')
global without sharing class FS_CommunityMemberTermRoutingRule extends Framework.Domain {

    private static final String COMMUNITY_GROUP_MEMBER_STRING = 'PagesApi__Community_Group_Member__c';
    private static final String ACTIVE_STATUS = 'Active';
    private static final String DEACTIVATED_STATUS = 'Deactivated';


    public FS_CommunityMemberTermRoutingRule(List<FS_Community_Group_Member_Term__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_CommunityMemberTermRoutingRule(sObjectList);
        }
    }
    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        if (FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_CommunityMemberTermRoutingRule.class.getName(), 'beforeUpdate');
            updatingTermBeforeInsertUpdate((List<FS_Community_Group_Member_Term__c>) records, existingRecords);
            Framework.Log.pop();
        }
    }
    public override void beforeInsert() {
        if (FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_CommunityMemberTermRoutingRule.class.getName(), 'beforeInsert');
            updatingTermBeforeInsertUpdate((List<FS_Community_Group_Member_Term__c>) records, null);
            Framework.Log.pop();
        }
    }
    public override void afterInsert() {
        if (FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_CommunityMemberTermRoutingRule.class.getName(), 'afterInsert');
            updateCommunityGroupMemberFromTerm((List<FS_Community_Group_Member_Term__c>) records);
            Framework.Log.pop();
        }
    }

    public override void afterUpdate(Map<Id, SObject> existingRecords) {
        if (FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            Framework.Log.push(FS_CommunityMemberTermRoutingRule.class.getName(), 'afterUpdate');
            updateCommunityGroupMemberFromTerm((List<FS_Community_Group_Member_Term__c>) records);
            Framework.Log.pop();
        }
    }

    //updating the community group member records and Term records after Insertion/update of Community group member Term Record
    private void updateCommunityGroupMemberFromTerm(List<FS_Community_Group_Member_Term__c> termsToProcess) {
        List<PagesApi__Community_Group_Member__c> membersList = getCommGroupMemsFromTerm(termsToProcess);
        Map<Id, Id> groupMemIdsByTermIds = mapGroupMemIdsByTermIds(termsToProcess);
        Map<Id, PagesApi__Community_Group_Member__c> membersById = new Map<Id, PagesApi__Community_Group_Member__c>();
        Map<Id, PagesApi__Community_Group_Member__c> membersToUpdate = new Map<Id, PagesApi__Community_Group_Member__c>();

        if (membersList != null) {
            membersById = mapGroupMembersByIds(membersList);
        }

        for (FS_Community_Group_Member_Term__c term : termsToProcess) {
            PagesApi__Community_Group_Member__c memberToUpdate = membersById.get(groupMemIdsByTermIds.get(term.Id));
            if (memberToUpdate != null && !String.isBlank(memberToUpdate.Id)) {
                updateMemberFields(memberToUpdate, term);
                membersToUpdate.put(memberToUpdate.Id, memberToUpdate);
            }
        }

        FS_CommunityGroupMemberRRule.enableCGMTCreationFromCGM(false);
        List<Database.SaveResult> updateResults = Database.update(new List<PagesApi__Community_Group_Member__c>(membersToUpdate.values()));

        for (Database.SaveResult sr : updateResults) {
            if (sr.getErrors() != null && sr.getErrors().size() > 0) {
                for (Database.Error error : sr.getErrors()) {
                    System.debug(System.LoggingLevel.ERROR, '=====Update error occurred for record w/ ID:' + sr.getId() + ' ===== ' + error.getMessage());
                }
            }
        }

    }

    //Retrieving the  List of Community Group members from Community group member Term records
    private List<PagesApi__Community_Group_Member__c> getCommGroupMemsFromTerm(List<FS_Community_Group_Member_Term__c> termsToProcess) {
        Set<Id> commGroupMemIds = new Set<Id>();
        for (FS_Community_Group_Member_Term__c term : termsToProcess) {
            commGroupMemIds.add(term.FS_Community_Group_Member__c);
        }
        String commGroupMemQuery = getCommGroupMemQuery('commGroupMemIds');
        List<PagesApi__Community_Group_Member__c> membersList = Database.query(String.escapeSingleQuotes(commGroupMemQuery));
        return membersList != null && membersList.size() > 0 ? membersList : null;
    }

    //Retrieving community Group member data by passing community Group member Ids
    private String getCommGroupMemQuery(String setName) {
        SObjectType appType = Schema.getGlobalDescribe().get(COMMUNITY_GROUP_MEMBER_STRING);
        Map<String, Schema.SObjectField> mfields = appType.getDescribe().fields.getMap();
        String commGroupMemQuery = 'SELECT ';
        for (String fieldName : mfields.keySet()) {
            commGroupMemQuery += fieldName + ',';
        }

        commGroupMemQuery += ' (SELECT Id, ' +
                'FS_Community_Group_Name__c, ' +
                'FS_Term__c, ' +
                'FS_CGM_Term_End_Date__c, ' +
                'FS_Is_Active__c, ' +
                'FS_CGM_Term_Start_Date__c, ' +
                'FS_CGM_Term_Grace_Period_End_Date__c ' +
                'FROM Community_Group_Member_Terms__r ' +
                'ORDER BY FS_CGM_Term_Grace_Period_End_Date__c DESC)';

        commGroupMemQuery += ' FROM ' + COMMUNITY_GROUP_MEMBER_STRING + ' WHERE Id IN :' + setName;
        return commGroupMemQuery;
    }

    //Storing the Term Id and Community Group member Id in Map
    private Map<Id, Id> mapGroupMemIdsByTermIds(List<FS_Community_Group_Member_Term__c> termsToProcess) {
        Map<Id, Id> groupMemsByTermId = new Map<Id, Id>();
        for (FS_Community_Group_Member_Term__c term : termsToProcess) {
            if (term.FS_Community_Group_Member__c != null) {
                groupMemsByTermId.put(term.Id, term.FS_Community_Group_Member__c);
            }
        }
        return groupMemsByTermId;
    }
    // Storing the Community group member Id and Community group member Object
    private Map<Id, PagesApi__Community_Group_Member__c> mapGroupMembersByIds(List<PagesApi__Community_Group_Member__c> membersList) {
        Map<Id, PagesApi__Community_Group_Member__c> commGroupMemsByIds = new Map<Id, PagesApi__Community_Group_Member__c>();
        for (PagesApi__Community_Group_Member__c groupMem : membersList) {
            commGroupMemsByIds.put(groupMem.Id, groupMem);
        }
        return commGroupMemsByIds;
    }

    //updating the community Group member record based on Community group member Term record
    private Map<Id, PagesApi__Community_Group_Member__c> updateMemberFields(PagesApi__Community_Group_Member__c member, FS_Community_Group_Member_Term__c term) {

        Map<Id, PagesApi__Community_Group_Member__c> communityGrpMemberMap = new Map<Id, PagesApi__Community_Group_Member__c>();


        FS_Community_Group_Member_Term__c activeTerm = getActiveTermsOnCGM(member);

        if (term.FS_Is_Active__c && activeTerm != null) {
            // I believe this line will always run since we are in after insert or after update
            if (activeTerm.FS_CGM_Term_Grace_Period_End_Date__c <= term.FS_CGM_Term_Grace_Period_End_Date__c) {
                activeTerm = term;
            }
        }
        
        if (activeTerm != null) {
            if (member.FS_Original_Join_Date__c == null) {
                member.FS_Original_Join_Date__c = activeTerm.FS_CGM_Term_Start_Date__c;
            }
            member.FS_Start_Date__c = activeTerm.FS_CGM_Term_Start_Date__c;
            member.FS_End_Date__c = activeTerm.FS_CGM_Term_End_Date__c;
            member.PagesApi__Status__c = ACTIVE_STATUS;
            member.PagesApi__Is_Active__c = true;
            member.FS_Grace_Period_End_Date__c = activeTerm.FS_CGM_Term_Grace_Period_End_Date__c;
            member.FS_Active_CGMT__c = activeTerm.Id;

        } else {
            member.PagesApi__Status__c = DEACTIVATED_STATUS;
            member.PagesApi__Is_Active__c = false;
            member.FS_Active_CGMT__c = null;

            // need to determine which term start date and end date to show here
            FS_Community_Group_Member_Term__c replacementTerm = getMostRecentTermInFuture(member);

            if (replacementTerm == null) {
                replacementTerm = getMostRecentTermFromThePast(member);
            }

            term = replacementTerm != null ? replacementTerm : term;

            member.FS_Start_Date__c = term.FS_CGM_Term_Start_Date__c;
            member.FS_End_Date__c = term.FS_CGM_Term_End_Date__c;
            member.FS_Grace_Period_End_Date__c = term.FS_CGM_Term_Grace_Period_End_Date__c;
        }

        if (member.FS_Paid_Through_Date__c == null || term.FS_CGM_Term_End_Date__c > member.FS_Paid_Through_Date__c) {
            member.FS_Paid_Through_Date__c = term.FS_CGM_Term_End_Date__c;
        }

        communityGrpMemberMap.put(member.Id, member);
        return communityGrpMemberMap;
    }

    private static FS_Community_Group_Member_Term__c getActiveTermsOnCGM(PagesApi__Community_Group_Member__c member) {
        FS_Community_Group_Member_Term__c activeTerm = null;

        // we are assuming that Community_Group_Member_Terms__r is sorted by FS_CGM_Term_Grace_Period_End_Date__c in descending order
        for (FS_Community_Group_Member_Term__c currTerm : member.Community_Group_Member_Terms__r) { 
            if (currTerm.FS_Is_Active__c) {
                activeTerm = currTerm;
                break;
            }
        }
        
        return activeTerm;
    }

    private static FS_Community_Group_Member_Term__c getMostRecentTermInFuture(PagesApi__Community_Group_Member__c member) {
        FS_Community_Group_Member_Term__c futureTerm = null;

        Date today = Date.today();

        for (FS_Community_Group_Member_Term__c currTerm : member.Community_Group_Member_Terms__r) {
            if (currTerm.FS_CGM_Term_Start_Date__c > today && (futureTerm == null || currTerm.FS_CGM_Term_Start_Date__c < futureTerm.FS_CGM_Term_Start_Date__c)) {
                futureTerm = currTerm;
            }
        }

        return futureTerm;
    }

    private static FS_Community_Group_Member_Term__c getMostRecentTermFromThePast(PagesApi__Community_Group_Member__c member) {
        FS_Community_Group_Member_Term__c pastTerm = null;

        Date today = Date.today();

        // we are assuming that Community_Group_Member_Terms__r is sorted by FS_CGM_Term_Grace_Period_End_Date__c in descending order
        for (FS_Community_Group_Member_Term__c currTerm : member.Community_Group_Member_Terms__r) {
            if (currTerm.FS_CGM_Term_Grace_Period_End_Date__c < today && pastTerm == null) {
                pastTerm = currTerm;
                break; // we can do this since we are assuming sorted order
            }
        }

        return pastTerm;
    }

    // updating Community Group member Term record before inserting Term record based on certain conditions for Term Start date, End Date and Grace period End date
    private static void updatingTermBeforeInsertUpdate(List<FS_Community_Group_Member_Term__c> records, Map<Id, SObject> existingRecords) {
        for (FS_Community_Group_Member_Term__c term : records) {
            if (term.FS_CGM_Term_Grace_Period_End_Date__c == null) {
                term.FS_CGM_Term_Grace_Period_End_Date__c = term.FS_CGM_Term_End_Date__c;
            }
            if (term.FS_CGM_Term_Start_Date__c <= System.today() && term.FS_CGM_Term_Grace_Period_End_Date__c > System.today()) {
                term.FS_Is_Active__c = true;
            }
            if ((term.FS_CGM_Term_Start_Date__c < System.today() && term.FS_CGM_Term_Grace_Period_End_Date__c < system.today()) || (term.FS_CGM_Term_Start_Date__c > System.today() && term.FS_CGM_Term_Grace_Period_End_Date__c > system.today())) {
                term.FS_Is_Active__c = false;
            }
        }
    }
}