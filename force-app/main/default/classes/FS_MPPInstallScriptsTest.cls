/**
 * Created by karan on 6/8/18.
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_MPPInstallScriptsTest {

    @TestSetup
    public static void setUpForTest() {
        Framework.Installer.install();
        OrderApi.PackageScripts.install();

        OrderApi__Business_Group__c busGroup = new OrderApi__Business_Group__c(Name = 'Test Business Group');
        insert busGroup;
        PagesApi__Site__c site = new PagesApi__Site__c(
                Name = 'Test Site', OrderApi__Business_Group__c = busGroup.Id
        );
        insert site;
        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(
                Name = 'Items',
                OrderApi__Business_Group__c = busGroup.Id, OrderApi__Is_Subscription__c = false
        );
        insert itemClass;
        OrderApi__Item__c item = new OrderApi__Item__c(
                Name = 'Test Item', OrderApi__Business_Group__c = busGroup.Id,
                OrderApi__Item_Class__c = itemClass.Id, OrderApi__Is_Subscription__c = false,
                OrderApi__Is_Active__c = false, OrderApi__Price__c = 70);
        insert item;
        Account acc = new Account(Name = 'Test Class abc');
        insert acc;
        Contact con = new Contact(FirstName = 'Test FirstName', LastName = 'Test LastName', AccountId=acc.Id);
        insert con;
        OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = acc.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Is_Closed__c  = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = busGroup.Id
        );
        insert salesOrder;
        OrderApi__Sales_Order_Line__c salesOrderLine = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = itemClass.Id,
                OrderApi__Item__c = item.Id,
                OrderApi__Sales_Order__c = salesOrder.Id,
                OrderApi__Contact__c = con.Id,
                OrderApi__Account__c = acc.Id,
                OrderApi__Sale_Price__c = 0,
                OrderApi__Price_Override__c = true
        );
        insert salesOrderLine;
//        salesOrder.OrderApi__Posting_Status__c = 'Pending';
//        salesOrder.OrderApi__Status__c = 'Closed';
//        update salesOrder;
    }

    @IsTest
    static void testIfRoutingRuleIsRegistered() {
        Test.startTest();
        FS_MPPInstallScripts scripts = new FS_MPPInstallScripts();

        System.Test.testInstall(scripts, null);

        OrderApi__Sales_Order__c salesOrder = [SELECT Id FROM OrderApi__Sales_Order__c LIMIT 1];
        salesOrder.OrderApi__Is_Posted__c  = false;
        salesOrder.OrderApi__Is_Closed__c = true;
        update salesOrder;

        Test.stopTest();

        System.assert(!String.isEmpty([SELECT Id, FS_Simple_Id_External_Id__c
                                    FROM OrderApi__Sales_Order__c LIMIT 1].FS_Simple_Id_External_Id__c));
    }

    @IsTest
    static void testAppIsRegisteredWithFontevaFramework() {
        FS_MPPInstallScripts scripts = new FS_MPPInstallScripts();
        System.Test.testInstall(scripts, null);
        String testConfig = Framework.Config.export();
        System.assert(testConfig.contains('Membership Power Pack'));
    }

}