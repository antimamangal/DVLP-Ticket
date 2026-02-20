public with sharing class ISOC_IXPController {


    @AuraEnabled
    public static ISOC_IXP__c createWorkEngagementSolutionLink(Id ixpId, Id parentWorkEngagementId) {
        // Fix: Check for solutionId instead of trainingId
        if (ixpId == null || parentWorkEngagementId == null) {
            System.Debug('ixp id'+ ixpId + 'parentWorkEngagementId'+ parentWorkEngagementId);
            throw new AuraHandledException('solutionId ID and Parent Work Engagement ID are required.');
        }
        try {
            ISOC_IXP__c solutionToUpdate = new ISOC_IXP__c(
                Id = ixpId,
                ISOC_Work_Engagement__c = parentWorkEngagementId
            );
            update solutionToUpdate;
            return solutionToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}