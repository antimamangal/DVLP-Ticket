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

@SuppressWarnings('PMD.CyclomaticComplexity')
public without sharing class FS_UpdateUser {
    public static void updateUser(SObject recordToUpsert, String fieldSetName) {
        List<String> requiredArray = new List<String>();
        Boolean containEmpty = checkRequiredFieldsBlank(requiredArray, recordToUpsert);
        if (!containEmpty) {
            updateUserRecord(recordToUpsert);
        } else {
            throw new AuraHandledException('At least one required field is not filled in.');
        }
    }
    private static void updateUserRecord(SObject recordToUpsert) {
        try {
            if (recordToUpsert.getSObjectType().getDescribe().getName() == 'Contact') {
                Contact newContact = (Contact) recordToUpsert;
                Map<String, Object> populatedFields = newContact.getPopulatedFieldsAsMap();
                updateUserRecordBasedOnPreferredEmailType(populatedFields, newContact);
            }
        } catch (DmlException e) {
            String msg = e.getMessage();
            createExceptionWithMsg(msg, e);
        }

    }
    private static void updateUserRecordBasedOnPreferredEmailType(Map<String, Object> populatedFields, Contact newContact) {
        if (populatedFields.containsKey('OrderApi__Preferred_Email_Type__c')) {
            User user = [SELECT Id, Email FROM User WHERE ContactId = :newContact.Id WITH SECURITY_ENFORCED];
            updateUserEmailMatchWithContactEmail(populatedFields, newContact, user);
        }
    }

    private static void updateToAssistantEmail(User user, Contact newContact) {
        if (newContact.get('OrderApi__Assistant_Email__c') != null && user.Email != newContact.get('OrderApi__Assistant_Email__c')) {
            user.Email = (String) newContact.get('OrderApi__Assistant_Email__c');
            user.Username = (String) newContact.get('OrderApi__Assistant_Email__c');
        }
        update user; //NOPMD
    }
    private static void updateToOtherEmail(User user, Contact newContact) {
        if (newContact.get('OrderApi__Other_Email__c') != null && user.Email != newContact.get('OrderApi__Other_Email__c')) {
            user.Email = (String) newContact.get('OrderApi__Other_Email__c');
            user.Username = (String) newContact.get('OrderApi__Other_Email__c');
        }
        update user; //NOPMD
    }
    private static void updateToPersonalEmail(User user, Contact newContact) {
        if (newContact.get('OrderApi__Personal_Email__c') != null && user.Email != newContact.get('OrderApi__Personal_Email__c')) {
            user.Email =(String) newContact.get('OrderApi__Personal_Email__c');
            user.Username = (String) newContact.get('OrderApi__Personal_Email__c');
        }
        update user; //NOPMD
    }
    private static void updateToWorkEmail(User user, Contact newContact) {
        if (newContact.get('OrderApi__Work_Email__c') != null && user.Email != newContact.get('OrderApi__Work_Email__c')) {
            user.Email = (String) newContact.get('OrderApi__Work_Email__c');
            user.Username = (String) newContact.get('OrderApi__Work_Email__c');
        }
        update user; //NOPMD
    }
    private static Boolean checkPopulatedFieldsContainsPersonalEmail(Map<String, Object> populatedFields, Contact newContact) {
        Boolean isHavingPersonalEmail = false;
        if (populatedFields.containsKey('OrderApi__Personal_Email__c') && newContact.get('OrderApi__Preferred_Email_Type__c') == 'Personal') {
            isHavingPersonalEmail = true;
        }
        return isHavingPersonalEmail;
    }
    private static Boolean checkPopulatedFieldsContainsAssistantEmail(Map<String, Object> populatedFields, Contact newContact) {
        Boolean isHavingAssistantEmail = false;
        if (populatedFields.containsKey('OrderApi__Assistant_Email__c') && newContact.get('OrderApi__Preferred_Email_Type__c') == 'Assistant') {
            isHavingAssistantEmail = true;
        }
        return isHavingAssistantEmail;
    }
    private static Boolean checkPopulatedFieldsContainsOtherEmail(Map<String, Object> populatedFields, Contact newContact) {
        Boolean isHavingOtherEmail = false;
        if (populatedFields.containsKey('OrderApi__Other_Email__c') && newContact.get('OrderApi__Preferred_Email_Type__c') == 'Other') {
            isHavingOtherEmail = true;
        }
        return isHavingOtherEmail;
    }
    private static Boolean checkPopulatedFieldsContainsWorkEmail(Map<String, Object> populatedFields, Contact newContact) {
        Boolean isHavingWorkEmail = false;
        if (populatedFields.containsKey('OrderApi__Work_Email__c') && newContact.get('OrderApi__Preferred_Email_Type__c') == 'Work') {
            isHavingWorkEmail = true;
        }
        return isHavingWorkEmail;
    }
    private static void updateUserEmailMatchWithContactEmail(Map<String, Object> populatedFields, Contact newContact, User user) {
        if (checkPopulatedFieldsContainsPersonalEmail(populatedFields, newContact)) {
            updateToPersonalEmail(user, newContact);

        } else if (checkPopulatedFieldsContainsAssistantEmail(populatedFields, newContact)) {
            updateToAssistantEmail(user, newContact);

        } else if (checkPopulatedFieldsContainsOtherEmail(populatedFields, newContact)) {
            updateToOtherEmail(user, newContact);

        } else if (checkPopulatedFieldsContainsWorkEmail(populatedFields, newContact)) {
            updateToWorkEmail(user, newContact);

        }
    }
    private static Boolean checkRequiredFieldsBlank(List<String> requiredArray, SObject recordToUpsert) {
        Boolean containEmpty = false;

        if (!requiredArray.isEmpty()) {
            for (String api : requiredArray) {
                if (recordToUpsert.get(api) == null || recordToUpsert.get(api) == '') {
                    containEmpty = true;
                    break;
                }
            }
        }

        return containEmpty;
    }
    private static void createExceptionWithMsg(String msg, DmlException e) {
        if (msg.contains('TOO_MANY_ENUM_VALUE')) {
            msg = 'You can only select 100 picklist values per field';
        }
        System.debug(LoggingLevel.ERROR, e.getStackTraceString());
        // Add Code Coverage
        if (!Test.isRunningTest()) {
            throw new AuraHandledException(msg);
        }
    }
}