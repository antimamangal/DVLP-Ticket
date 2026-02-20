@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_UserAgreementControllerTest {
    @IsTest
  	private static void validateClass() {
      	Contact c = new Contact(LastName = 'testContact');
        insert c;
        
        Account a = new Account(Name = 'testAccount');
        insert a;
        
        OrderApi__Item__c i = new OrderApi__Item__c(FS_Terms_And_Conditions__c = 'test terms');
        insert i;
        
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c();
        insert salesOrder;
        
        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = salesOrder.Id, OrderApi__Item__c = i.Id);
        insert salesOrderLine;
        
        Test.startTest();
    	PageReference pageRef = Page.FS_UserAgreement;
        Test.setCurrentPage(pageRef);
        pageRef.getParameters().put('orderId', salesOrder.Id);
        
        FS_UserAgreementController testController = new FS_UserAgreementController();

        System.assertNotEquals(testController.ordersJSON, null);
        
    	Test.stopTest();
    }
}