/**
 * Created by dwu on 2019-05-30.
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public with sharing class FS_TermsAndConditionsControllerTest {

    @TestSetup
    private static void createData() {

        Account parentAccount = new Account(Name = 'Test Parent Account');
        insert parentAccount;

        Account childAccount = new Account(Name = 'Test Child Account');
        childAccount.ParentId = parentAccount.Id;
        insert childAccount;

        Contact con1 = new Contact();
        con1.FirstName = 'Test';
        con1.LastName = 'Contact1';
        con1.AccountId = childAccount.Id;

        insert con1;

        Contact con2 = new Contact();
        con2.FirstName = 'Test';
        con2.LastName = 'Contact2';
        con2.AccountId = childAccount.Id;

        insert con2;

        childAccount.OrderApi__Primary_Contact__c = con1.Id;
        update childAccount;

        OrderApi__Business_Group__c businessGroup = new OrderApi__Business_Group__c(Name = 'Test Business Group');
        insert businessGroup;

        OrderApi__Payment_Terms__c paymentTerms = new OrderApi__Payment_Terms__c(Name = 'Due on Receipt',
                OrderApi__Display_Name__c = 'Due at the time of Receipt',
                OrderApi__Display_Message__c = 'Please remit payment upon receipt of this invoice.',
                OrderApi__Variable__c = 0);
        insert paymentTerms;


        OrderApi__Subscription_Plan__c subscriptionPlan = new OrderApi__Subscription_Plan__c(Name = 'Test Sub Plan',
                OrderApi__Type__c = 'Calendar', OrderApi__Grace_Period__c = 90, OrderApi__Initial_Term_Months__c = 12,
                OrderApi__Renewal_Term_Months__c = 12, OrderApi__Advanced_Calendar_Days__c = 60,
                OrderApi__Advanced_Calendar_Free_Paid__c = 'Paid', OrderApi__Calendar_End_Day__c = '31',
                OrderApi__Calendar_End_Month__c = '12-Dec', OrderApi__Enable_Proration__c = true,
                OrderApi__Proration_Rule__c = 'Bi-Annuanlly', OrderApi__Invoice_Days_Variable__c = 31,
                OrderApi__Auto_Renew_Option__c = 'Enabled', OrderApi__Payment_Terms__c = paymentTerms.Id,
                OrderApi__Bill_Cycle__c = 'AUTO', OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Is_Active__c = true
        );
        insert subscriptionPlan;


        OrderApi__Item_Class__c itemClass = new OrderApi__Item_Class__c(Name = 'Memberships',
                OrderApi__Business_Group__c = businessGroup.Id, OrderApi__Is_Subscription__c = true);
        insert itemClass;


        List<OrderApi__Item__c> itemList = new List<OrderApi__Item__c>();


        OrderApi__Item__c contactItem = new OrderApi__Item__c(Name = 'Personal Membership', OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Item_Class__c = itemClass.Id, OrderApi__Is_Subscription__c = true, FS_Renew_Anytime__c = true,
                OrderApi__Is_Active__c = false, OrderApi__Price__c = 0, FS_Terms_And_Conditions__c = 'test terms');
        itemList.add(contactItem);

        OrderApi__Item__c companyItem = new OrderApi__Item__c(Name = 'Company Membership', OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Item_Class__c = itemClass.Id, OrderApi__Is_Subscription__c = true, FS_Renew_Anytime__c = true,
                OrderApi__Is_Active__c = false, OrderApi__Price__c = 0,
                FS_Account_Subscriptions_Visible__c = 'Primary Contact;Account Contacts;Child Account Contacts',
                FS_Account_Subscriptions_Renew__c = 'Primary Contact;Account Contacts;Child Account Contacts', FS_Terms_And_Conditions__c = 'test terms');
        itemList.add(companyItem);


        insert itemList;


        List<OrderApi__Item_Subscription_Plan__c> itemLinks = new List<OrderApi__Item_Subscription_Plan__c>();

        OrderApi__Item_Subscription_Plan__c contactSubscriptionPlanLink = new OrderApi__Item_Subscription_Plan__c(
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Item__c = contactItem.Id, OrderApi__Is_Default__c = true
        );
        itemLinks.add(contactSubscriptionPlanLink);

        OrderApi__Item_Subscription_Plan__c companySubscriptionPlanLink = new OrderApi__Item_Subscription_Plan__c(
                OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Item__c = companyItem.Id, OrderApi__Is_Default__c = true
        );
        itemLinks.add(companySubscriptionPlanLink);

        insert itemLinks;

        companyItem.OrderApi__Is_Active__c = true;
        contactItem.OrderApi__Is_Active__c = true;


        update companyItem;
        update contactItem;

        List<OrderApi__Subscription__c> subscriptionList = new List<OrderApi__Subscription__c>();

        OrderApi__Subscription__c parentCompanySubscription = new OrderApi__Subscription__c(OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Account__c = parentAccount.Id, OrderApi__Entity__c = 'Account', OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Activated_Date__c = System.today() - 1, OrderApi__Current_Term_End_Date__c = System.today() + 1,
                OrderApi__Item__c = companyItem.Id, OrderApi__Is_Active__c = true);
        subscriptionList.add(parentCompanySubscription);


        OrderApi__Subscription__c childCompanySubscription = new OrderApi__Subscription__c(OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Account__c = childAccount.Id, OrderApi__Entity__c = 'Account', OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Activated_Date__c = System.today(), OrderApi__Current_Term_End_Date__c = System.today(),
                OrderApi__Item__c = companyItem.Id, OrderApi__Is_Active__c = true);
        subscriptionList.add(childCompanySubscription);

        OrderApi__Subscription__c childContactSubscription = new OrderApi__Subscription__c(OrderApi__Business_Group__c = businessGroup.Id,
                OrderApi__Contact__c = con2.Id, OrderApi__Entity__c = 'Contact', OrderApi__Subscription_Plan__c = subscriptionPlan.Id,
                OrderApi__Activated_Date__c = System.today(), OrderApi__Current_Term_End_Date__c = System.today(),
                OrderApi__Item__c = contactItem.Id, OrderApi__Is_Active__c = true);
        subscriptionList.add(childContactSubscription);

        insert subscriptionList;

        PermissionSet customPermissionSet = [SELECT Id, ProfileId, Profile.Name
        FROM PermissionSet
        WHERE IsOwnedByProfile = TRUE
        AND IsCustom = TRUE
        AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1];

        List<User> userList = new List<User>();

        User primUser = new User(Alias = 'TestCon1', Email = 'standarduser98@testorg.com',
                EmailEncodingKey = 'UTF-8', LastName = 'Contact1', FirstName = 'Test', LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US', ProfileId = customPermissionSet.ProfileId, CommunityNickname = 'Test1',
                TimeZoneSidKey = 'America/Los_Angeles', Username = 'testUser1@testorg.com', ContactId = con1.Id);
        userList.add(primUser);

        User user2 = new User(Alias = 'TestCon2', Email = 'standarduser98@testorg.com',
                EmailEncodingKey = 'UTF-8', LastName = 'Contact2', FirstName = 'Test', LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US', ProfileId = customPermissionSet.ProfileId, CommunityNickname = 'Test2',
                TimeZoneSidKey = 'America/Los_Angeles', Username = 'testUser2@testorg.com', ContactId = con2.Id);
        userList.add(user2);

        insert userList;

        List<OrderApi__Sales_Order__c> salesOrders = new List<OrderApi__Sales_Order__c>();

        OrderApi__Sales_Order__c salesOrder1 = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = parentAccount.Id,
                OrderApi__Contact__c = con1.Id,
                OrderApi__Entity__c = 'Account',
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrders.add(salesOrder1);

        OrderApi__Sales_Order__c salesOrder2 = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = childAccount.Id,
                OrderApi__Contact__c = con1.Id,
                OrderApi__Entity__c = 'Account',
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Encrypted_Id__c= 'abc123456efg879jklmno535',
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrders.add(salesOrder2);

        OrderApi__Sales_Order__c salesOrder3 = new OrderApi__Sales_Order__c(
                OrderApi__Account__c = childAccount.Id,
                OrderApi__Contact__c = con2.Id,
                OrderApi__Entity__c = 'Contact',
                OrderApi__Is_Closed__c = false,
                OrderApi__Is_Posted__c = false,
                OrderApi__Posting_Entity__c = 'Receipt',
                OrderApi__Business_Group__c = businessGroup.Id);
        salesOrders.add(salesOrder3);

        insert salesOrders;

        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();

        OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = companyItem.OrderApi__Item_Class__c,
                OrderApi__Item__c = companyItem.Id, OrderApi__Subscription__c = ParentCompanySubscription.Id,
                OrderApi__Sales_Order__c = salesOrder1.Id,
                OrderApi__Sale_Price__c = 1, OrderApi__Is_Subscription__c = true, OrderApi__Account__c = parentAccount.Id);
        salesOrderLines.add(salesOrderLine1);

        OrderApi__Sales_Order_Line__c salesOrderLine2 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = companyItem.OrderApi__Item_Class__c,
                OrderApi__Item__c = companyItem.Id, OrderApi__Subscription__c = ChildCompanySubscription.Id,
                OrderApi__Sales_Order__c = salesOrder2.Id,
                OrderApi__Sale_Price__c = 1, OrderApi__Account__c = childAccount.Id);
        salesOrderLines.add(salesOrderLine2);

        OrderApi__Sales_Order_Line__c salesOrderLine3 = new OrderApi__Sales_Order_Line__c(
                OrderApi__Item_Class__c = contactItem.OrderApi__Item_Class__c,
                OrderApi__Item__c = contactItem.Id, OrderApi__Subscription__c = ChildContactSubscription.Id,
                OrderApi__Sales_Order__c = salesOrder3.Id,
                OrderApi__Sale_Price__c = 1, OrderApi__Account__c = childAccount.Id);
        salesOrderLines.add(salesOrderLine3);
        insert salesOrderLines;


        salesOrder1.OrderApi__Is_Closed__c = true;
        salesOrder1.OrderApi__Is_Posted__c = false;

        salesOrder2.OrderApi__Is_Closed__c = true;
        salesOrder2.OrderApi__Is_Posted__c = false;

        salesOrder3.OrderApi__Is_Closed__c = true;
        salesOrder3.OrderApi__Is_Posted__c = false;
        update salesOrders;

    }



    @IsTest
    private static void testTermsAndConditionsNonEncryptedId() {

        OrderApi__Sales_Order__c salesOrder = [SELECT Id FROM OrderApi__Sales_Order__c WHERE OrderApi__Encrypted_Id__c = NULL LIMIT 1];
        String serializedSalesOrder = FS_TermsAndConditionsController.getOrders(salesOrder.Id);

        System.assert(serializedSalesOrder.contains(salesOrder.Id));

        List<OrderApi__Sales_Order_Line__c> salesOrderLines= [SELECT Id,OrderApi__Item__c,OrderApi__Sales_Order__c,
                OrderApi__Item__r.Name,OrderApi__Item__r.FS_Terms_and_Conditions__c
        FROM OrderApi__Sales_Order_Line__c
        WHERE OrderApi__Sales_Order__c= :salesOrder.Id LIMIT 1];
        System.assertEquals(FS_TermsAndConditionsController.signAgreement(salesOrderLines[0].Id), true);
    }

    @IsTest
    private static void testTermsAndConditionsEncryptedId() {

        OrderApi__Sales_Order__c salesOrder = [SELECT Id FROM OrderApi__Sales_Order__c WHERE OrderApi__Encrypted_Id__c != NULL LIMIT 1];
        String serializedSalesOrder = FS_TermsAndConditionsController.getOrders(salesOrder.Id);

        System.assert(serializedSalesOrder.contains(salesOrder.Id));

        List<OrderApi__Sales_Order_Line__c> salesOrderLines= [SELECT Id,OrderApi__Item__c,OrderApi__Sales_Order__c,
                OrderApi__Item__r.Name,OrderApi__Item__r.FS_Terms_and_Conditions__c
        FROM OrderApi__Sales_Order_Line__c
        WHERE OrderApi__Sales_Order__c= :salesOrder.Id LIMIT 1];
        System.assertEquals(FS_TermsAndConditionsController.signAgreement(salesOrderLines[0].Id), true);
    }



}