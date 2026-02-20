/**
 * Created by dwu on 2019-02-04.
 */
/**
 * @description Implementation of the FS_PfButton interface. This is a button on the Proforma Invoices (FS_PfInvoices) component.
 * Goes to the FS_View_Pro_Forma_URL__c field on the the Membership Power Pack Custom Metadata setting (Developer Name = Membership_Power_Pack_Settings)
 * when the button is clicked.
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_ViewProFormaButton implements FS_PfButton {
    public Boolean showButton(Object obj) {
        List<FS_Membership_Power_Pack__mdt> metadataPowerPack = [
                SELECT FS_View_Pro_Forma_URL__c
                FROM FS_Membership_Power_Pack__mdt
                WHERE DeveloperName = 'Membership_Power_Pack_Settings' WITH SECURITY_ENFORCED
        ];

        if (metadataPowerPack.size() > 0) {
            return Schema.SObjectType.FS_Membership_Power_Pack__mdt.fields.FS_View_Pro_Forma_URL__c.isAccessible() && metadataPowerPack[0].FS_View_Pro_Forma_URL__c != null;
        }
        return false;
    }

    public String onClick(Object obj) {
        OrderApi__Sales_Order__c salesOrder = (OrderApi__Sales_Order__c)obj;

        List<FS_Membership_Power_Pack__mdt> metadataPowerPack = [
                SELECT FS_View_Pro_Forma_URL__c
                FROM FS_Membership_Power_Pack__mdt
                WHERE DeveloperName = 'Membership_Power_Pack_Settings' WITH SECURITY_ENFORCED
        ];

        if (metadataPowerPack.size() > 0) {
            if (Schema.SObjectType.FS_Membership_Power_Pack__mdt.fields.FS_View_Pro_Forma_URL__c.isAccessible() && metadataPowerPack[0].FS_View_Pro_Forma_URL__c != null) {
                return metadataPowerPack[0].FS_View_Pro_Forma_URL__c + '?soIds=' + salesOrder.Id;
            }
        }
        return null;
    }
}