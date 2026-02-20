/**
 * Created by dwu on 2019-02-04.
 */
/**
 * @description This is an interface that developers can use to implement custom buttons with complex business logic that render on the Proforma Invoices (FS_PfInvoices) component. Has 2 methods:
 * 1.showButton
 * a.If this method returns true. The button will be shown for this sales order
 * 2. onClick
 * a.This method returns a String containing the redirect location when the button is clicked.
 */
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global interface FS_PfButton {
    Boolean showButton(Object obj);
    String onClick(Object obj);
}