public inherited sharing class FS_LeaveGroupService {

    @TestVisible
    private final List<PagesApi__Community_Group_Member__c> communityGroupMemberList;
    private final Map<Id, List<FS_Position__c>> positionByCommunityGroupMemberId;

    public FS_LeaveGroupService() {
        this.communityGroupMemberList = new List<PagesApi__Community_Group_Member__c>();
        this.positionByCommunityGroupMemberId = new Map<Id, List<FS_Position__c>>();
    }

    public void register(PagesApi__Community_Group_Member__c communityGroupMember, PagesApi__Community_Group_Member__c oldCommunityGroupMember) {
        if (communityGroupMember.ISOC_Leave_Group__c && communityGroupMember.ISOC_Leave_Group__c != oldCommunityGroupMember.ISOC_Leave_Group__c) {
            this.communityGroupMemberList.add(communityGroupMember);
        }
    }

    public void process() {
        this.cache();

        List<ISOC_MemberController.CommunityGroupMemberWrapper> communityGroupMemberWrapperList = new List<ISOC_MemberController.CommunityGroupMemberWrapper>();
        List<PagesApi__Community_Group_Member__c> communityGroupMemberValidList = this.getValidatedMembers();
        for (PagesApi__Community_Group_Member__c communityGroupMember : communityGroupMemberValidList) {

            ISOC_MemberController.CommunityGroupMemberWrapper communityGroupMemberWrapper = new ISOC_MemberController.CommunityGroupMemberWrapper();
            communityGroupMemberWrapper.Id = communityGroupMember.Id;
            communityGroupMemberWrapperList.add(communityGroupMemberWrapper);
        }

        ISOC_MemberController.performTerminate(communityGroupMemberWrapperList);
    }

    private void cache() {
        List<FS_Position__c> positionList = [
                SELECT FS_Community_Group_Member__c, FS_Position__c, FS_Community_Group__r.Name
                FROM FS_Position__c
                WHERE FS_Community_Group_Member__c IN :this.communityGroupMemberList AND
                (
                        FS_Is_Active__c = TRUE OR
                        FS_Position_Start_Date__c > TODAY
                )
        ];

        for (FS_Position__c position : positionList) {

            if (!this.positionByCommunityGroupMemberId.containsKey(position.FS_Community_Group_Member__c)) {
                this.positionByCommunityGroupMemberId.put(position.FS_Community_Group_Member__c, new List<FS_Position__c>());
            }
            this.positionByCommunityGroupMemberId.get(position.FS_Community_Group_Member__c).add(position);
        }
    }

    private List<PagesApi__Community_Group_Member__c> getValidatedMembers() {
        List<PagesApi__Community_Group_Member__c> communityGroupMemberValidList = new List<PagesApi__Community_Group_Member__c>();
        for (PagesApi__Community_Group_Member__c communityGroupMember : this.communityGroupMemberList) {

            List<FS_Position__c> positionList = this.positionByCommunityGroupMemberId.get(communityGroupMember.Id);
            if (positionList == null || positionList.isEmpty()) {
                communityGroupMemberValidList.add(communityGroupMember);
            }
            else {
                communityGroupMember.addError(String.format(
                        Label.FS_Leave_Group_Position_Validation_Error_Message, new List<String> {
                                positionList.get(0).FS_Community_Group__r.Name,
                                positionList.get(0).FS_Position__c
                        }));
            }
        }
        return communityGroupMemberValidList;
    }
}