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
global without sharing class FS_CommunityGroupMemberRRule extends Framework.Domain {
    private static final Date DATE_TODAY = Date.today();

    private static Boolean isAllowCreatingCGMT = true;
    global static void enableCGMTCreationFromCGM(Boolean alowPermission) {
        isAllowCreatingCGMT = alowPermission;
    }
    
    public FS_CommunityGroupMemberRRule(List<PagesApi__Community_Group_Member__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_CommunityGroupMemberRRule(sObjectList);
        }
    }

    public override void beforeInsert() {
        Framework.Log.push(FS_CommunityGroupMemberRRule.class.getName(), 'beforeInsert');
        if (isAllowCreatingCGMT && FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            populateFieldsOnBeforeInsert((List<PagesApi__Community_Group_Member__c>) records);
        }
        Framework.Log.pop();

    }


   
    public override void afterInsert() {
        Framework.Log.push(FS_CommunityGroupMemberRRule.class.getName(), 'afterInsert');
        if (isAllowCreatingCGMT && FS_CGM_Term_InstallationScripts.areRoutingRulesEnabled()) {
            createCommunityGroupMemberTermRecord((List<PagesApi__Community_Group_Member__c>) records);
        }
        Framework.Log.pop();
    }

    public static void populateFieldsOnBeforeInsert(List<PagesApi__Community_Group_Member__c> records) {
        for (PagesApi__Community_Group_Member__c cgm : records) {
            if (cgm.FS_Start_Date__c == null && cgm.FS_End_Date__c != null) {
                cgm.FS_Start_Date__c = cgm.FS_End_Date__c < DATE_TODAY ? cgm.FS_End_Date__c : DATE_TODAY;
            }
            if (cgm.PagesApi__Activated_Date__c == null) {
                cgm.PagesApi__Activated_Date__c = cgm.FS_Start_Date__c;
            }
            if (cgm.FS_Original_Join_Date__c == null) {
                cgm.FS_Original_Join_Date__c = cgm.FS_Start_Date__c;
            }
            if (cgm.FS_Grace_Period_End_Date__c == null) {
                cgm.FS_Grace_Period_End_Date__c = cgm.FS_End_Date__c;
            }

            if (cgm.FS_Start_Date__c <= DATE_TODAY && cgm.FS_Grace_Period_End_Date__c >= DATE_TODAY) {
                cgm.PagesApi__Status__c = 'Active';
            }

            if (cgm.FS_Start_Date__c > DATE_TODAY && cgm.FS_Grace_Period_End_Date__c < DATE_TODAY) {
                cgm.PagesApi__Status__c = 'Deactivated';
            }
        }
    }

    public static void populateFieldsOnBeforeUpdate(List<PagesApi__Community_Group_Member__c> comGroupMembersRecords) {
        Map<Id, PagesApi__Community_Group_Member__c> cGMsWithCGMTsMap = new Map<Id, PagesApi__Community_Group_Member__c>([
            SELECT Id, FS_Start_Date__c, FS_End_Date__c, PagesApi__Status__c,
            (
                SELECT Id, FS_Community_Group_Name__c, FS_Term__c, FS_CGM_Term_End_Date__c, FS_CGM_Term_Start_Date__c, FS_CGM_Term_Grace_Period_End_Date__c
                FROM Community_Group_Member_Terms__r
            )
            FROM PagesApi__Community_Group_Member__c 
            WHERE Id IN: comGroupMembersRecords
        ]);

        for (PagesApi__Community_Group_Member__c cgm : comGroupMembersRecords) {
            PagesApi__Community_Group_Member__c cgmWithCgmts = cGMsWithCGMTsMap.get(cgm.Id);
            if (cgm.PagesApi__Status__c == 'Deactivated') {
                FS_Community_Group_Member_Term__c latestTerm;
                for (FS_Community_Group_Member_Term__c cgmt : cgmWithCgmts.Community_Group_Member_Terms__r) {
                    if(latestTerm == null || (latestTerm != null && latestTerm.FS_CGM_Term_Grace_Period_End_Date__c < cgmt.FS_CGM_Term_Grace_Period_End_Date__c)) {
                        latestTerm = cgmt;
                    }
                }
                if (latestTerm != null) {
                    cgm.FS_Start_Date__c = latestTerm.FS_CGM_Term_Start_Date__c;
                    cgm.FS_End_Date__c = latestTerm.FS_CGM_Term_End_Date__c;
                    cgm.FS_Grace_Period_End_Date__c = latestTerm.FS_CGM_Term_Grace_Period_End_Date__c;
                }
            }
        }
        
    }

    public static void createCommunityGroupMemberTermRecord(List<PagesApi__Community_Group_Member__c> comGroupMembersRecords) {

        List<FS_Community_Group_Member_Term__c> cgmtsForInsert = new List<FS_Community_Group_Member_Term__c>();
        for (PagesApi__Community_Group_Member__c cgm : comGroupMembersRecords) {
            if (cgm.FS_Start_Date__c != null && cgm.FS_End_Date__c != null) {
                cgmtsForInsert.add(communityGroupMemberTermCreator(cgm));
            }
        }
        
        insert cgmtsForInsert;
    }

    private static FS_Community_Group_Member_Term__c communityGroupMemberTermCreator(PagesApi__Community_Group_Member__c cgm) {
        FS_Community_Group_Member_Term__c cgmtRecord = new FS_Community_Group_Member_Term__c();
        cgmtRecord.FS_Community_Group_Member__c = cgm.Id;
        cgmtRecord.FS_CGM_Term_Start_Date__c = cgm.FS_Start_Date__c;
        cgmtRecord.FS_CGM_Term_End_Date__c = cgm.FS_End_Date__c;
        cgmtRecord.FS_CGM_Term_Grace_Period_End_Date__c = cgm.FS_Grace_Period_End_Date__c;

        if (cgmtRecord.FS_CGM_Term_Start_Date__c <= DATE_TODAY && cgmtRecord.FS_CGM_Term_Grace_Period_End_Date__c >= DATE_TODAY) {
            cgmtRecord.FS_Is_Active__c = true;
        } else {
            cgmtRecord.FS_Is_Active__c = false;
        }
        return cgmtRecord;
    }


}