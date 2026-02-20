/**
 * Created by karan on 5/2/18.
 */
/**
 * @description Handles the redirection from the Short URL to the Visual force checkout page.
 * (The value in the Long URL field on the matching sales order)
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_ProFormaRedirect {

    public PageReference redirectToActualSalesOrder() {
        String sid = ApexPages.currentPage().getParameters().get('sid');
        if (sid == null || sid.length() == 0) {
            throw new ProformaRedirectException(Label.FS_Proforma_Not_Found);
        }
        List<OrderApi__Sales_Order__c> salesOrders = [
                SELECT Id, OrderApi__Business_Group__r.Name, OrderApi__Contact__c, FS_Long_URL__c
                FROM OrderApi__Sales_Order__c WHERE FS_Simple_Id_External_Id__c = :sid WITH SECURITY_ENFORCED
        ];

        if (salesOrders.size() != 1) {
            throw new ProformaRedirectException(Label.FS_Proforma_Not_Found);
        }

        PageReference proformaPage = new PageReference(salesOrders.get(0).FS_Long_URL__c); //NOPMD
        proformaPage.setRedirect(true);
        return proformaPage;
    }

    class ProformaRedirectException extends Exception {}
}