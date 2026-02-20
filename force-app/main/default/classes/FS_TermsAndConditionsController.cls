/**
 * Created by dwu on 2019-05-02.
 */
/**
 * @description Used in the Lightning community.
 * The controller for the FS_TermsAndConditions aura component that shows terms and conditions
 * on the checkout page.
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_TermsAndConditionsController {
    @AuraEnabled
    public static String getOrders(String salesOrderId) {

        List<OrderApi__Sales_Order_Line__c> openOrders = [
                SELECT Id, FS_Agreement__c, OrderApi__Item__r.Name, OrderApi__Item__r.FS_Terms_and_Conditions__c
                FROM OrderApi__Sales_Order_Line__c
                WHERE OrderApi__Sales_Order__c = :salesOrderId
                    OR OrderApi__Sales_Order__r.OrderApi__Encrypted_Id__c = :salesOrderId WITH SECURITY_ENFORCED

        ];

        String ordersJSON;

        List<OrderApi__Sales_Order_Line__c> ordersNeedingAgreement = new List<OrderApi__Sales_Order_Line__c>();

        for (OrderApi__Sales_Order_Line__c orderLine : openOrders) {
            //TODO move this orderLine.OrderApi__Item__r.Terms_And_Conditions__c to part of the SOQL query
            // Note: if for some reason orderLine.OrderApi__Item__r.FS_Terms_And_Conditions__c is null when it should not be,
            // check sharing settings
            if (orderLine.OrderApi__Item__r.FS_Terms_And_Conditions__c != null && orderLine.FS_Agreement__c == null) {
                ordersNeedingAgreement.add(orderLine);
            }
        }
        if (Schema.SObjectType.OrderApi__Sales_Order_Line__c.isAccessible() && Schema.SObjectType.OrderApi__Item__c.fields.FS_Terms_and_Conditions__c.isAccessible()) {
            // TODO Potential Bug. what happens if the user does not have access to this field? Does the agreement not display for this item?
            ordersJSON = JSON.serialize(ordersNeedingAgreement);
        }

        return ordersJSON;
    }

    @AuraEnabled
    public static Boolean signAgreement(String salesOrderLineId) {
        Boolean returnStatus = false;

        User u = [SELECT Id, ContactId FROM User WHERE Id = :UserInfo.getUserId() WITH SECURITY_ENFORCED LIMIT 1];

        OrderApi__Sales_Order_Line__c signedOrder = [SELECT Id, OrderApi__Sales_Order__r.OrderApi__Contact__c, OrderApi__Sales_Order__r.OrderApi__Account__c FROM OrderApi__Sales_Order_Line__c WHERE Id = :salesOrderLineId WITH SECURITY_ENFORCED ];

        FS_Agreement__c agreement = new FS_Agreement__c();
        agreement.FS_Account__c = signedOrder.OrderApi__Sales_Order__r.OrderApi__Account__c;
        agreement.FS_Contact__c = u.ContactId;

        Database.SaveResult sr;
        if (Schema.SObjectType.FS_Agreement__c.isCreateable() &&
                Schema.SObjectType.FS_Agreement__c.fields.FS_Account__c.isCreateable() &&
                Schema.SObjectType.FS_Agreement__c.fields.FS_Contact__c.isCreateable()) {
            sr = Database.insert(agreement, false);
        }

        if (sr != null && sr.isSuccess()) {
            signedOrder.FS_Agreement__c = agreement.Id;

            Database.SaveResult sr1;
            if (Schema.SObjectType.OrderApi__Sales_Order_Line__c.isUpdateable() &&
                    Schema.SObjectType.OrderApi__Sales_Order_Line__c.fields.FS_Agreement__c.isUpdateable()) {
                sr1 = Database.update(signedOrder, false);
            }

            if (sr1 != null && sr1.isSuccess()) {
                returnStatus = true;
            } else {
                returnStatus = false;
            }
        } else {
            returnStatus = false;
        }
        return returnStatus;
    }
}