/**
 * @description Used for Terms and Conditions support on the Fonteva Visualforce community
 */
@SuppressWarnings('PMD.ApexDoc')
global with sharing class FS_AgreeToTermsController {
    private static final String SUCCESS = 'success';
    private static final String FAILURE = 'failure';

    webService static String insertAgreement(String order, String contact) {
        String statusString;
        String orderId = order;
        String contactId = contact;

        OrderApi__Sales_Order_Line__c signedOrder = [SELECT Id, OrderApi__Sales_Order__r.OrderApi__Contact__c, OrderApi__Sales_Order__r.OrderApi__Account__c FROM OrderApi__Sales_Order_Line__c WHERE Id = :orderId WITH SECURITY_ENFORCED ];
        
        if(contactId == null || contactId == '') {
            contactId = signedOrder.OrderApi__Sales_Order__r.OrderApi__Contact__c;
        }
        
        FS_Agreement__c agreement = new FS_Agreement__c();
        agreement.FS_Account__c = signedOrder.OrderApi__Sales_Order__r.OrderApi__Account__c;
        agreement.FS_Contact__c = contactId;
        //agreement.FS_Contact__c = signedOrder.OrderApi__Sales_Order__r.OrderApi__Contact__c;

        Database.SaveResult sr;
        if (Schema.SObjectType.FS_Agreement__c.isCreateable() &&
                Schema.SObjectType.FS_Agreement__c.fields.FS_Account__c.isCreateable() &&
                Schema.SObjectType.FS_Agreement__c.fields.FS_Contact__c.isCreateable()) {
            sr = Database.insert(agreement, false);
        }
        
        if (sr != null && sr.isSuccess()) {
            //TODO Jason's Intellij is throwing a syntax error on Agreement__c, I don't think this is an issue, but we should investigate further
            signedOrder.FS_Agreement__c = agreement.Id;

            Database.SaveResult sr1;
            if (Schema.SObjectType.OrderApi__Sales_Order_Line__c.isUpdateable() &&
                    Schema.SObjectType.OrderApi__Sales_Order_Line__c.fields.FS_Agreement__c.isUpdateable()) {
                sr1 = Database.update(signedOrder, false);
            }
            
            if (sr1 != null && sr1.isSuccess()) {
                statusString = SUCCESS;
            } else {
                statusString = FAILURE;
            }
        } else {
            statusString = FAILURE;
        }
        return statusString;
    }
}