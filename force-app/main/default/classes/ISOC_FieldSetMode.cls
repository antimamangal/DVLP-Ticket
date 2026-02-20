public with sharing class ISOC_FieldSetMode implements ISOC_FieldMode {

    private static final String COMMUNITY_GROUP_OBJECT_API_NAME = 'PagesApi__Community_Group__c';

    private FieldSet fieldSet;

    public String getCommunityGroupQuery(String query, String fieldSetName) {
        Map<String, SObjectType> GlobalDescribeMap = Schema.getGlobalDescribe();
        SObjectType SObjectTypeObj = GlobalDescribeMap.get(COMMUNITY_GROUP_OBJECT_API_NAME);
        DescribeSObjectResult DescribeSObjectResultObj = SObjectTypeObj.getDescribe();

        this.fieldSet = DescribeSObjectResultObj.fieldSets.getMap().get(fieldSetName);

        List<String> fieldApiNameList = new List<String>();
        for (FieldSetMember member : this.fieldSet.getFields()) {
            fieldApiNameList.add(member.getFieldPath());
        }

        return query.replaceAll('ADDITIONAL_FIELDS', String.join(fieldApiNameList, ','));
    }

    public FS_GroupJoinProcessController.CommunityGroupWrapper addFields(FS_GroupJoinProcessController.CommunityGroupWrapper communityGroupWrapper,
            PagesApi__Community_Group__c communityGroup) {

        communityGroupWrapper.FieldSetFields = new Map<String, String>();
        for (FieldSetMember member : this.fieldSet.getFields()) {
            communityGroupWrapper.FieldSetFields.put(member.getLabel(), String.valueOf(communityGroup.get(member.getFieldPath())));
        }

        return communityGroupWrapper;
    }
}