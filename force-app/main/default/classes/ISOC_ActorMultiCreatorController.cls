/**
* @File Name : ISOC_ActorMultiCreatorController.cls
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

public with sharing class ISOC_ActorMultiCreatorController {

    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm) {
        String searchKeyword = '%' + searchTerm + '%';
        return [
            SELECT Id, Name FROM Account
            WHERE Name LIKE :searchKeyword ORDER BY Name LIMIT 10
        ];
    }

    // NEW: Searches for Contact records
    @AuraEnabled(cacheable=true)
    public static List<Contact> searchContacts(String searchTerm, Id accountId) {
        String searchKeyword = '%' + searchTerm + '%';
        // If an accountId is provided, only show contacts from that account
        if (String.isNotBlank(accountId)) {
            return [
                SELECT Id, Name FROM Contact
                WHERE Name LIKE :searchKeyword AND AccountId = :accountId
                ORDER BY Name LIMIT 10
            ];
        } else {
            return [
                SELECT Id, Name FROM Contact
                WHERE Name LIKE :searchKeyword ORDER BY Name LIMIT 10
            ];
        }
    }

    // Inserts the list of Actor records
    @AuraEnabled
    public static Integer createActors(List<ISOC_Actors__c> actorsToCreate) {
        if (actorsToCreate == null || actorsToCreate.isEmpty()) {
            throw new AuraHandledException('No actor records to create.');
        }
        try {
            insert actorsToCreate;
            return actorsToCreate.size();
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
	@AuraEnabled(cacheable=true)
	public static List<ISOC_Actors__c> getAccountsByIds(List<Id> accountIds) {
		return [SELECT Id, Name FROM ISOC_Actors__c WHERE Id IN :accountIds];
	}

	@AuraEnabled(cacheable=true)
    public static String getObjectApiName(String recordId) {
        if (String.isBlank(recordId)) {
            return null;
        }

        try {
            // Cast the String to an Id to access Id methods
            Id theId = (Id)recordId;

            // Get the SObjectType token from the Id
            SObjectType objectType = theId.getSObjectType();

            // Get the describe result and then the API name
            return objectType.getDescribe().getName();
        } catch (Exception e) {
            // Handle cases where an invalid ID might be passed
            System.debug('Could not determine object type for ID: ' + recordId);
            return null;
        }
    }
}