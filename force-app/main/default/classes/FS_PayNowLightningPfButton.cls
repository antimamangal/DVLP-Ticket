/**
 * Created by dwu on 2019-05-17.
 */
/**
 * @description Implementation of the FS_PfButton interface.
 * This is a button on the Proforma Invoices (FS_PfInvoices) component.
 * Goes to the FS_Long_URL_Lightning__c field on the sales order when clicked.
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_PayNowLightningPfButton implements FS_PfButton {

    public Boolean showButton(Object obj) {
        return true;
    }

    public String onClick(Object obj) {
        OrderApi__Sales_Order__c salesOrder = (OrderApi__Sales_Order__c)obj;
        return salesOrder.FS_Long_URL_Lightning__c;
    }
}