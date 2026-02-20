/**
 *@description Routing rule for deleting Agreement objects when a sales order line is deleted
 */
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global with sharing class FS_MPPSalesOrderLineRoutingRule extends Framework.Domain {
    public FS_MPPSalesOrderLineRoutingRule(List<OrderApi__Sales_Order_Line__c> sObjectList) {
        super(sObjectList);
    }

    global with sharing class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_MPPSalesOrderLineRoutingRule(sObjectList);
        }
    }

    public override void afterDelete() {
        Framework.Log.push(FS_MPPSalesOrderLineRoutingRule.class.getName(), 'After delete');
        if (Schema.SObjectType.FS_Agreement__c.isDeletable()) {
            deleteAgreements(records);
        }
        Framework.Log.pop();
    }

    public void deleteAgreements(List<OrderApi__Sales_Order_Line__c> records) {
        Set<Id> agreementIds = new Set<Id>();

        for (OrderApi__Sales_Order_Line__c orderLine : records) {
            if (orderLine.FS_Agreement__c != null) {
                agreementIds.add(orderLine.FS_Agreement__c);
            }
        }
        List<FS_Agreement__c> agreementsToDelete = [SELECT Id FROM FS_Agreement__c WHERE Id IN :agreementIds WITH SECURITY_ENFORCED ];
        delete agreementsToDelete; //NOPMD
    }
}