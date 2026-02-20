/**
* @File Name : ISOC_TrainingManagerController.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : October 16, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | October 16, 2025 |   | Initial Version
**/

public with sharing class ISOC_TrainingManagerController {

    @AuraEnabled
    public static ISOC_Training__c attachTraining(Id trainingId, Id parentWorkEngagementId) {
        if (trainingId == null || parentWorkEngagementId == null) {
            throw new AuraHandledException('Training ID and Parent ID are required.');
        }
        try {
            ISOC_Training__c trainingToUpdate = new ISOC_Training__c(
                Id = trainingId,
                ISOC_Work_Engagement__c = parentWorkEngagementId
            );
            update trainingToUpdate;
            return trainingToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void createWorkEngagementTrainingLink(Id trainingId, Id parentWorkEngagementId) {
        if (trainingId == null || parentWorkEngagementId == null) {
            throw new AuraHandledException('Training ID and Parent Work Engagement ID are required.');
        }

        List<ISOC_Work_Engagement_Trainings__c> existingLinks = [
            SELECT Id
            FROM ISOC_Work_Engagement_Trainings__c
            WHERE ISOC_Training__c = :trainingId
            AND ISOC_Work_Engagement__c = :parentWorkEngagementId
            LIMIT 1
        ];

        if (!existingLinks.isEmpty()) {
            System.debug('Link between Training ' + trainingId + ' and Work Engagement ' + parentWorkEngagementId + ' already exists.');
            return;
        }

        try {
            ISOC_Work_Engagement_Trainings__c newLink = new ISOC_Work_Engagement_Trainings__c(
                ISOC_Work_Engagement__c = parentWorkEngagementId,
                ISOC_Training__c = trainingId                
            );
            insert newLink;
            System.debug('Created Work_Engagement_Training__c link record: ' + newLink.Id);

        } catch (Exception e) {
            System.debug('Error creating Work_Engagement_Training__c link: ' + e.getMessage());
            throw new AuraHandledException('Failed to link Training: ' + e.getMessage());
        }
    }
}