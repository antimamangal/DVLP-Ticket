/**
 * @description FS_LeaveGroupRoutingRule
 * Routing Rule performing Group Leave and validation whether there is no Active Position
 * tied to th Member wanting to leave
 */
global without sharing class FS_LeaveGroupRoutingRule extends Framework.Domain {

    private final FS_LeaveGroupService leaveGroupService;

    public FS_LeaveGroupRoutingRule(List<Account> sObjectList) {
        super(sObjectList);

        this.leaveGroupService = new FS_LeaveGroupService();
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_LeaveGroupRoutingRule(sObjectList);
        }
    }

    global override void afterUpdate(Map<Id, SObject> existingRecords) {
        for (SObject sObj : this.records) {
            PagesApi__Community_Group_Member__c communityGroupMember = (PagesApi__Community_Group_Member__c) sObj;
            PagesApi__Community_Group_Member__c oldCommunityGroupMember = (PagesApi__Community_Group_Member__c) existingRecords.get(sObj.Id);

            this.leaveGroupService.register(communityGroupMember, oldCommunityGroupMember);
        }

        this.leaveGroupService.process();
    }
}