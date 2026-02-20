@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_AgreeToTermsControllerTest {
    @IsTest
  	private static void validateClass() {
      	Contact c = new Contact(LastName = 'testContact');
        insert c;
        
        Account a = new Account(Name = 'testAccount');
        insert a;
        
        OrderApi__Item__c i = new OrderApi__Item__c(FS_Terms_And_Conditions__c = 'test terms');
        insert i;
        
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(OrderApi__Contact__c = c.Id, OrderApi__Account__c = a.Id);
        insert salesOrder;
        
        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c(OrderApi__Sales_Order__c = salesOrder.Id, OrderApi__Item__c = i.Id);
        insert salesOrderLine;
        
        Test.startTest();

        String result = FS_AgreeToTermsController.insertAgreement(salesOrderLine.Id, null);

        Test.stopTest();
            System.assert(result.equals('success'),'Insert returned with: ' + result);
        }
}