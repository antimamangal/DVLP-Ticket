/**
* @File Name : ISOC_ConnectivityManagerController.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : December 18, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 18, 2025 |   | Initial Version
**/

public class ISOC_ConnectivityManagerController {
    @AuraEnabled
    public static ISOC_Community_Centered_Connectivity__c createWorkEngagementSolutionLink(Id solutionId, Id parentWorkEngagementId) {
        // Fix: Check for solutionId instead of trainingId
        if (solutionId == null || parentWorkEngagementId == null) {
            throw new AuraHandledException('Solution ID and Parent Work Engagement ID are required.');
        }
        try {
            ISOC_Community_Centered_Connectivity__c solutionToUpdate = new ISOC_Community_Centered_Connectivity__c(
                Id = solutionId,
                ISOC_Work_Engagement__c = parentWorkEngagementId
            );
            update solutionToUpdate;
            return solutionToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}