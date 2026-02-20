public with sharing class ISOC_RichTextFieldMode implements ISOC_FieldMode {
    private String fieldName;

    public String getCommunityGroupQuery(String query, String base) {
        this.fieldName = base;
        return query.replaceAll('ADDITIONAL_FIELDS', this.fieldName);
    }

    public FS_GroupJoinProcessController.CommunityGroupWrapper addFields(FS_GroupJoinProcessController.CommunityGroupWrapper communityGroupWrapper,
            PagesApi__Community_Group__c communityGroup) {
        communityGroupWrapper.GroupInformation = String.valueOf(communityGroup.get(this.fieldName));
        return communityGroupWrapper;
    }
}