public without sharing class FS_GroupJoinProcessController {

    @TestVisible
    private static Id contactId;

    private static final String MAX_ALLOWED_COMMUNITY_GROUP_META = 'FS_Max_Allowed_Community_Group_Count';
    private static final String COMMUNITY_GROUP_QUERY = 'SELECT Name, PagesApi__Type__c, PagesApi__Group_Image_URL__c, ISOC_Requires_Residency_in_Country__c, ISOC_Billing_Country__c, ISOC_Requires_Global_Member__c, FS_Auto_Approved__c, PagesApi__Chatter_Group_Id__c, PagesApi__Is_Published__c, ADDITIONAL_FIELDS, (SELECT Id FROM PagesApi__Community_Group_Members__r WHERE PagesApi__Contact__c = :contactId AND PagesApi__Is_Active__c = TRUE) FROM PagesApi__Community_Group__c WHERE Id = :communityGroupId';

    private static final Map<String, ISOC_FieldMode> FIELD_MODE_MAP = new Map<String, ISOC_FieldMode> {
        'Field Set' => new ISOC_FieldSetMode(),
        'Rich Text Field' => new ISOC_RichTextFieldMode()
    };

    @AuraEnabled(Cacheable = true)
    public static JoinProcessResult getCommunityGroup(String communityGroupId, String fieldsMode, String fieldSetOrRichTextField) {
        ISOC_FieldMode fieldMode = FIELD_MODE_MAP.get(fieldsMode);
        String query = fieldMode.getCommunityGroupQuery(COMMUNITY_GROUP_QUERY, fieldSetOrRichTextField);

        Id contactId = Test.isRunningTest() ?
                FS_GroupJoinProcessController.contactId :
                [ SELECT ContactId FROM User WHERE Id = :UserInfo.getUserId() ].ContactId;

        List<PagesApi__Community_Group__c> communityGroup = Database.queryWithBinds(query, new Map<String, String> {
                'contactId' => contactId,
                'communityGroupId' => communityGroupId
        }, AccessLevel.SYSTEM_MODE);

        Contact contact = [
                SELECT MailingCountry, ISOC_Global_Member__c, FS_Community_Member_Count__c
                FROM Contact
                WHERE Id = :contactId
        ];

        if (communityGroup != null && !communityGroup.isEmpty()) {
            List<ISOC_Group_Application__c> existingApplication = [
                    SELECT Id
                    FROM ISOC_Group_Application__c
                    WHERE ISOC_Community_Group__c = :communityGroup.get(0).Id AND
                    ISOC_Contact__c = :contactId AND
                    ISOC_Status__c = 'Pending'
            ];

            JoinProcessResult joinProcessResult = new JoinProcessResult(communityGroup.get(0), contact, !existingApplication.isEmpty() ? existingApplication.get(0) : null);
            joinProcessResult.CommunityGroup = fieldMode.addFields(joinProcessResult.CommunityGroup, communityGroup.get(0));
            return joinProcessResult;
        }

        throw new AuraHandledException('There is no Community Group under such Group ID');
    }

    @AuraEnabled
    public static void submitApplication(String communityGroupId) {
        Id contactId = Test.isRunningTest() ?
                FS_GroupJoinProcessController.contactId :
                [ SELECT ContactId FROM User WHERE Id = :UserInfo.getUserId() ].ContactId;

        List<PagesApi__Community_Group__c> communityGroup = [
                SELECT Id, FS_Auto_Approved__c
                FROM PagesApi__Community_Group__c
                WHERE Id = :communityGroupId
        ];

        if (communityGroup != null && !communityGroup.isEmpty()) {
            Contact contact = [
                    SELECT ISOC_Global_Member__c
                    FROM Contact
                    WHERE Id = :contactId
            ];

            if (!contact.ISOC_Global_Member__c) {
                contact.ISOC_Global_Member__c = true;
                update contact;
            }

            insert new ISOC_Group_Application__c(
                    ISOC_Community_Group__c = communityGroup.get(0).Id,
                    ISOC_Contact__c = contactId,
                    ISOC_Submitted_Date__c = System.today(),
                    ISOC_Term_Start_Date__c = System.today(),
                    ISOC_Status__c = 'Pending'
            );
        }
        else {
            throw new AuraHandledException('There is no Community Group under such Group ID');
        }
    }

    public class JoinProcessResult {
        @AuraEnabled
        public CommunityGroupWrapper CommunityGroup { get; set; }
        @AuraEnabled
        public String ContactCountry { get; set; }
        @AuraEnabled
        public Boolean IsGlobalMember { get; set; }
        @AuraEnabled
        public Integer CommunityGroupCount { get; set; }
        @AuraEnabled
        public Integer MaxAllowedCommunityGroupCount { get; set; }

        public JoinProcessResult(PagesApi__Community_Group__c communityGroup, Contact contact, ISOC_Group_Application__c groupApplication) {
            this.CommunityGroup = new CommunityGroupWrapper(communityGroup, contact.MailingCountry, groupApplication);
            this.ContactCountry = contact.MailingCountry;
            this.IsGlobalMember = contact.ISOC_Global_Member__c;
            this.CommunityGroupCount = Integer.valueOf(contact.FS_Community_Member_Count__c);
            this.MaxAllowedCommunityGroupCount = Integer.valueOf(FS_Constants__mdt.getInstance(MAX_ALLOWED_COMMUNITY_GROUP_META).FS_Integer_Value__c);
        }
    }

    public class CommunityGroupWrapper {
        @AuraEnabled
        public String Id { get; set; }
        @AuraEnabled
        public String Type { get; set; }
        @AuraEnabled
        public Boolean IsMember { get; set; }
        @AuraEnabled
        public Boolean HasPendingApplication { get; set; }
        @AuraEnabled
        public String ImageUrl { get; set; }
        @AuraEnabled
        public Boolean AutoApproved { get; set; }
        @AuraEnabled
        public Boolean HasChatterGroup { get; set; }
        @AuraEnabled
        public String ChatterGroupId { get; set; }
        @AuraEnabled
        public Boolean GlobalMemberRequiredForJoining { get; set; }
        @AuraEnabled
        public Boolean ResidentRequiredForJoining { get; set; }
        @AuraEnabled
        public Boolean ResidencyMatches { get; set; }

        @AuraEnabled
        public String GroupInformation { get; set; }
        @AuraEnabled
        public Map<String, String> FieldSetFields { get; set; }
        @AuraEnabled
        public String Name { get; set; }

        public CommunityGroupWrapper(PagesApi__Community_Group__c communityGroup, String country, ISOC_Group_Application__c groupApplication) {
            this.Id = communityGroup.Id;
            this.IsMember = !communityGroup.PagesApi__Community_Group_Members__r.isEmpty();
            this.HasPendingApplication = groupApplication != null;
            this.Type = communityGroup.PagesApi__Type__c;
            this.ImageUrl = communityGroup.PagesApi__Group_Image_URL__c;
            this.AutoApproved = communityGroup.FS_Auto_Approved__c;
            this.HasChatterGroup = communityGroup.PagesApi__Is_Published__c && communityGroup.PagesApi__Chatter_Group_Id__c != null;
            this.ChatterGroupId = communityGroup.PagesApi__Chatter_Group_Id__c;

            this.Name = communityGroup.Name;

            this.GlobalMemberRequiredForJoining = communityGroup.ISOC_Requires_Global_Member__c;
            this.ResidentRequiredForJoining = communityGroup.ISOC_Requires_Residency_in_Country__c;
            this.ResidencyMatches = country == communityGroup.ISOC_Billing_Country__c;
        }
    }
}