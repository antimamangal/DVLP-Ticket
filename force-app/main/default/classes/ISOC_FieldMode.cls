public interface ISOC_FieldMode {

    String getCommunityGroupQuery(String query, String base);
    FS_GroupJoinProcessController.CommunityGroupWrapper addFields(FS_GroupJoinProcessController.CommunityGroupWrapper communityGroupWrapper,
            PagesApi__Community_Group__c communityGroup);

}