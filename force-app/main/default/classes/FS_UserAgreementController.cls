/**
 * @description Used in the Fonteva Visualforce community.
 * The controller for the used to render terms and conditions on the checkout page
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_UserAgreementController {
    private static final String ORDER_ID = 'orderId';
    public String salesOrderId { get; set; }
    public String ordersJSON { get; set; }

    public FS_UserAgreementController() {
        String orderId = System.currentPageReference().getParameters().get(ORDER_ID);

        salesOrderId = orderId;

        List<OrderApi__Sales_Order_Line__c> openOrders = [
                SELECT Id, FS_Agreement__c, OrderApi__Item__r.Name, OrderApi__Item__r.FS_Terms_and_Conditions__c
                FROM OrderApi__Sales_Order_Line__c
                WHERE OrderApi__Sales_Order__c = :salesOrderId WITH SECURITY_ENFORCED
        ];

        List<OrderApi__Sales_Order_Line__c> ordersNeedingAgreement = new List<OrderApi__Sales_Order_Line__c>();

        for (OrderApi__Sales_Order_Line__c orderLine : openOrders) {
            //System.debug(orderLine.OrderApi__Item__r.FS_Terms_And_Conditions__c);
            //TODO move this orderLine.OrderApi__Item__r.Terms_And_Conditions__c to part of the SOQL query
            if (orderLine.OrderApi__Item__r.FS_Terms_And_Conditions__c != null && orderLine.FS_Agreement__c == null) {
                ordersNeedingAgreement.add(orderLine);
            }
        }

        if (Schema.SObjectType.OrderApi__Sales_Order_Line__c.isAccessible()
                && Schema.SObjectType.OrderApi__Item__c.fields.FS_Terms_and_Conditions__c.isAccessible()) {
            // TODO Potential Bug. what happens if the user does not have access to this field? Does the agreement not display for this item?
            ordersJSON = JSON.serialize(ordersNeedingAgreement);
        }

    }
}