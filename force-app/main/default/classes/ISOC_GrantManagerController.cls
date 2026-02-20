public with sharing class ISOC_GrantManagerController {

    @AuraEnabled
    public static ISOC_Outgoing_Grants__c createWorkEngagementGrantLink(Id grantId, Id parentWorkEngagementId) {
        if (grantId == null || parentWorkEngagementId == null) {
            throw new AuraHandledException('Grant ID and Parent Work Engagement ID are required.');
        }

        try {
            ISOC_Outgoing_Grants__c grantToUpdate = new ISOC_Outgoing_Grants__c(
                Id = grantId,
                ISOC_Work_Engagement__c = parentWorkEngagementId
            );
            update grantToUpdate;
            return grantToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}