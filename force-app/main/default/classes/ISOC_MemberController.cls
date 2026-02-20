public without sharing class ISOC_MemberController {

    private static final String MISSING_EDIT_CG_ACCESS_MESSAGE = 'Missing EDIT Access to FS_Community_Group_Member_Term__c object';

    private static final Map<String, String> QUERY_MAP_BY_OBJECT_NAME = new Map<String, String> {
            'PagesApi__Community_Group__c' => 'SELECT PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Community_Group__r.ISOC_Group_Term__c, (SELECT FS_Community_Group_Member__c, FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c, FS_CGM_Term_Start_Date__c FROM Community_Group_Member_Terms__r WHERE FS_Is_Active__c = TRUE ORDER BY CreatedDate ASC) FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Is_Active__c = TRUE AND PagesApi__Community_Group__c = :communityGroupId',
            'PagesApi__Community_Group_Member__c' => 'SELECT PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Community_Group__r.ISOC_Group_Term__c, (SELECT FS_Community_Group_Member__c, FS_CGM_Term_End_Date__c, FS_CGM_Term_Grace_Period_End_Date__c, FS_CGM_Term_Start_Date__c FROM Community_Group_Member_Terms__r WHERE FS_Is_Active__c = TRUE ORDER BY CreatedDate ASC) FROM PagesApi__Community_Group_Member__c WHERE Id = :communityGroupId'
    };

    private static final Map<String, ISOC_Group_Term_Renewal__mdt> RENEWAL_MAP_BY_GROUP_TERM = new Map<String, ISOC_Group_Term_Renewal__mdt>();

    static {
        for (ISOC_Group_Term_Renewal__mdt renewal : ISOC_Group_Term_Renewal__mdt.getAll().values()) {
            RENEWAL_MAP_BY_GROUP_TERM.put(renewal.ISOC_Group_Term__c, renewal);
        }
    }

    @AuraEnabled (Cacheable = true)
    public static List<CommunityGroupMemberWrapper> getCommunityGroupMembers(Id communityGroupId, String objectApiName) {
        System.debug(QUERY_MAP_BY_OBJECT_NAME.get(objectApiName));
        System.debug(communityGroupId);
        List<PagesApi__Community_Group_Member__c> activeCommunityGroupMemberList = Database.queryWithBinds(
                QUERY_MAP_BY_OBJECT_NAME.get(objectApiName),
                new Map<String, Object> {
                        'communityGroupId' => communityGroupId
                },
                AccessLevel.USER_MODE
        );

        List<CommunityGroupMemberWrapper> communityGroupMemberWrapperList = new List<CommunityGroupMemberWrapper>();
        for (PagesApi__Community_Group_Member__c communityGroupMember : activeCommunityGroupMemberList) {
            if (!communityGroupMember.Community_Group_Member_Terms__r.isEmpty()) {
                communityGroupMemberWrapperList.add(new CommunityGroupMemberWrapper(communityGroupMember));
            }
        }

        return communityGroupMemberWrapperList;
    }

    @AuraEnabled
    public static void performRenew(List<CommunityGroupMemberWrapper> communityGroupMemberWrapperList) {
        List<FS_Community_Group_Member_Term__c> termToUpdateList = new List<FS_Community_Group_Member_Term__c>();

        for (CommunityGroupMemberWrapper wrapper : communityGroupMemberWrapperList) {
            ISOC_Group_Term_Renewal__mdt renewal = RENEWAL_MAP_BY_GROUP_TERM.get(wrapper.GroupTerm);

            Date endDate = wrapper.TermEndDate.addMonths(Integer.valueOf(renewal.ISOC_End_Date_Months_to_Add__c));
            Date graceEndDate = wrapper.TermEndDate.addMonths(Integer.valueOf(renewal.ISOC_Grace_End_Date_Months_to_Add__c));

            wrapper.TermEndDate = endDate;
            wrapper.TermGraceEndDate = graceEndDate;
            wrapper.Active = true;

            termToUpdateList.add(wrapper.getTerm());
        }

        if (FS_Community_Group_Member_Term__c.getSObjectType().getDescribe().isUpdateable()) {
            try {
                update termToUpdateList;
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, e.getMessage());
                System.debug(LoggingLevel.ERROR, e.getLineNumber());
                throw new AuraHandledException(e.getMessage());
            }
        } else {
            throw new AuraHandledException(MISSING_EDIT_CG_ACCESS_MESSAGE);
        }
    }

    @AuraEnabled
    public static void performTerminate(List<CommunityGroupMemberWrapper> communityGroupMemberWrapperList) {
        Set<Id> communityGroupMemberIdSet = new Set<Id>();
        for (CommunityGroupMemberWrapper communityGroupMemberWrapper : communityGroupMemberWrapperList) {
            communityGroupMemberIdSet.add(communityGroupMemberWrapper.Id);
        }
		System.debug(communityGroupMemberIdSet);
        List<PagesApi__Community_Group_Member__c> communityGroupMemberToUpdateList = new List<PagesApi__Community_Group_Member__c>();
        List<FS_Community_Group_Member_Term__c> communityGroupMemberTermList = [
                SELECT FS_Community_Group_Member__r.FS_Paid_Through_Date__c,
                        FS_Community_Group_Member__r.ISOC_Leave_Group__c,
                        FS_Community_Group_Member__r.PagesApi__Contact__c
                FROM FS_Community_Group_Member_Term__c
                WHERE FS_Community_Group_Member__c IN :communityGroupMemberIdSet and 
                FS_Is_Active__c = true
        ];

		System.debug(communityGroupMemberTermList);
        if (FS_Community_Group_Member_Term__c.getSObjectType().getDescribe().isUpdateable()) {
            Date endDate = System.today();

            for (FS_Community_Group_Member_Term__c term : communityGroupMemberTermList) {
                term.FS_CGM_Term_End_Date__c = endDate;
                term.FS_CGM_Term_Grace_Period_End_Date__c = endDate;
                term.FS_Is_Active__c = false;

                term.FS_Community_Group_Member__r.FS_Paid_Through_Date__c = endDate;
                term.FS_Community_Group_Member__r.ISOC_Leave_Group__c = false;

                communityGroupMemberToUpdateList.add(term.FS_Community_Group_Member__r);
            }

            try {
                System.debug(communityGroupMemberToUpdateList);
                for(PagesApi__Community_Group_Member__c cgm : communityGroupMemberToUpdateList ) {
                    System.debug(cgm);
                }
                System.debug('******************************************');
                for(FS_Community_Group_Member_Term__c term : communityGroupMemberTermList ) {
                    System.debug(term);
                }
                update communityGroupMemberTermList;
                update communityGroupMemberToUpdateList;
                System.debug('After update');
            } catch (DmlException e) {
                System.debug(e.getMessage());
                System.debug(e.getLineNumber());
                throw new AuraHandledException(e.getDmlMessage(0));
            }
        } else {
            throw new AuraHandledException(MISSING_EDIT_CG_ACCESS_MESSAGE);
        }
    }

    public class CommunityGroupMemberWrapper {
        @AuraEnabled
        public String Id { get; set; }
        @AuraEnabled
        public String FullName { get; set; }
        @AuraEnabled
        public String GroupTerm { get; set; }
        @AuraEnabled
        public String TermId { get; set; }
        @AuraEnabled
        public Date TermStartDate { get; set; }
        @AuraEnabled
        public Date TermEndDate { get; set; }
        @AuraEnabled
        public Date TermGraceEndDate { get; set; }
        @AuraEnabled
        public Boolean Active { get; set; }

        public CommunityGroupMemberWrapper(PagesApi__Community_Group_Member__c communityGroupMember) {
            this.Id = communityGroupMember.Id;
            this.FullName = String.format('{0} {1}', new List<String> {
                    communityGroupMember.PagesApi__Contact__r.FirstName,
                    communityGroupMember.PagesApi__Contact__r.LastName
            });
            this.GroupTerm = communityGroupMember.PagesApi__Community_Group__r.ISOC_Group_Term__c;

            if (!communityGroupMember.Community_Group_Member_Terms__r.isEmpty()) {
                this.TermId = communityGroupMember.Community_Group_Member_Terms__r.get(0)?.Id;
                this.TermStartDate = communityGroupMember.Community_Group_Member_Terms__r.get(0)?.FS_CGM_Term_Start_Date__c;
                this.TermEndDate = communityGroupMember.Community_Group_Member_Terms__r.get(0)?.FS_CGM_Term_End_Date__c;
                this.TermGraceEndDate = communityGroupMember.Community_Group_Member_Terms__r.get(0)?.FS_CGM_Term_Grace_Period_End_Date__c;
            }
        }

        public CommunityGroupMemberWrapper(){}

        public FS_Community_Group_Member_Term__c getTerm() {
            return new FS_Community_Group_Member_Term__c(
                    Id = this.TermId,
                    FS_CGM_Term_End_Date__c = this.TermEndDate,
                    FS_CGM_Term_Grace_Period_End_Date__c = this.TermGraceEndDate,
                    FS_Is_Active__c = this.Active
            );
        }
    }
}