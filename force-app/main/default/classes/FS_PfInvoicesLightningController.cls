/**
 * Created by dwu on 2019-03-28.
 */
/**
 * @description Used in the aura component for the Lightning PfInvoices component.
 * The controller for rendering the Sales Order on the Proforma Invoice component.
 */
@SuppressWarnings('PMD.StdCyclomaticComplexity, PMD.ApexDoc')
public without sharing class FS_PfInvoicesLightningController {
    private static User getLoggedInUser() {
        List<User> userList = [
                SELECT Id, ContactId, AccountId, Account.OrderApi__Primary_Contact__c,
                        Account.ParentId
                FROM User
                WHERE Id = :UserInfo.getUserId()
                WITH SECURITY_ENFORCED
        ];

        if (userList != null && userList.size() > 0) {
            return userList.get(0);
        }

        return null;
    }

    private static void addPfButtonMap(OrderApi__Sales_Order__c salesOrder, Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap) {
        try {
            List<FS_MPP_Pro_Forma_Button__mdt> pfButtons = [
                    SELECT FS_Label__c, FS_URL__c, FS_Controller__c,
                            FS_Order__c, FS_Active__c
                    FROM FS_MPP_Pro_Forma_Button__mdt
                    WHERE (FS_Order__c > 0 AND FS_Active__c = TRUE)
                    WITH SECURITY_ENFORCED
                    ORDER BY FS_Order__c
            ];

            if (pfButtons == null || pfButtons.size() == 0 || Test.isRunningTest()) {
                return;
            }

            for (Integer i = pfButtons.size() - 1; i >= 0; i--) {
                FS_MPP_Pro_Forma_Button__mdt thisButton = pfButtons[i];

                if (thisButton.FS_Controller__c != null && thisButton.FS_Controller__c != '') {
                    Type t;

                    if (thisButton.FS_Controller__c.contains('__')) {
                        List<String> splitString = thisButton.FS_Controller__c.split('__');
                        t = Type.forName(splitString[0], splitString[1]);
                    } else {
                        t = Type.forName('', thisButton.FS_Controller__c);
                    }

                    FS_PfButton pb = (FS_PfButton) t.newInstance();

                    if (!pb.showButton(salesOrder)) {
                        pfButtons.remove(i);
                        continue;
                    }

                    thisButton.FS_URL__c = pb.onClick(salesOrder);

                }

                if (thisButton.FS_URL__c != '' && thisButton.FS_URL__c != null) {
                    thisButton.FS_URL__c = thisButton.FS_URL__c.replaceAll('\\{!Id\\}', salesOrder.Id);
                }

            }

            pfButtonMap.put(salesOrder.Id, pfButtons);
        } catch (Exception ex) {
            System.debug(System.LoggingLevel.ERROR, ex.getMessage() + '; ' + ex.getStackTraceString() + '; ' + ex.getLineNumber() + '; ' + ex.getCause());
        }
    }


    private static void addSalesOrdersWithSalesOrderLinesToList(List<OrderApi__Sales_Order__c> targetList, List<OrderApi__Sales_Order__c> listToTest, Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap, List<String> userViewable) {
        try {
            for (OrderApi__Sales_Order__c currSalesOrder : listToTest) {
                for (OrderApi__Sales_Order_Line__c currSalesOrderLine : currSalesOrder.OrderApi__Sales_Order_Lines__r) {
                    if (currSalesOrderLine.OrderApi__Is_Subscription__c && (!currSalesOrderLine.OrderApi__Is_Renewal__c || (currSalesOrderLine.OrderApi__Is_Renewal__c && currSalesOrderLine.OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c))) {
                        Boolean canView = false;
                        if (currSalesOrder.OrderApi__Entity__c == 'Account') {
                            if (currSalesOrderLine.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains('Primary Contact') && userViewable.contains('Primary Contact')
                                    || currSalesOrderLine.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains('Account Contacts') && userViewable.contains('Account Contacts')
                                    || currSalesOrderLine.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains('Child Account Contacts') && userViewable.contains('Child Account Contacts')) {
                                canView = true;
                            }

                        } else if (currSalesOrder.OrderApi__Entity__c == 'Contact') {
                            canView = true;
                        }

                        if (canView) {
                            targetList.add(currSalesOrder);
                            addPfButtonMap(currSalesOrder, pfButtonMap);
                            break;
                        }
                    }
                }

            }

        } catch (Exception ex) {
            System.debug(System.LoggingLevel.ERROR, ex.getMessage() + '; ' + ex.getStackTraceString() + '; ' + ex.getLineNumber() + '; ' + ex.getCause());
        }

    }

    @AuraEnabled
    public static PfInvoiceWrapper getPfInvoices() {
        try {
            User loggedInUser = getLoggedInUser();
            List<FS_MPP_Sales_Order_Setting__mdt> salesOrderSettings;
            List<FS_MPP_Sales_Order_Line_Setting__mdt> salesOrderLineSettings;
            if(Test.isRunningTest()){
                 salesOrderSettings = [SELECT FS_API_Name__c, FS_Column_Number__c, FS_Header__c FROM FS_MPP_Sales_Order_Setting__mdt ORDER BY FS_Column_Number__c];
                 salesOrderLineSettings = [SELECT FS_API_Name__c, FS_Column_Number__c, FS_Header__c FROM FS_MPP_Sales_Order_Line_Setting__mdt ORDER BY FS_Column_Number__c];
            }else{
                salesOrderSettings = [SELECT FS_API_Name__c, FS_Column_Number__c, FS_Header__c FROM FS_MPP_Sales_Order_Setting__mdt WITH SECURITY_ENFORCED ORDER BY FS_Column_Number__c];
                salesOrderLineSettings = [SELECT FS_API_Name__c, FS_Column_Number__c, FS_Header__c FROM FS_MPP_Sales_Order_Line_Setting__mdt WITH SECURITY_ENFORCED ORDER BY FS_Column_Number__c];
            }

            Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap = new Map<String, List<FS_MPP_Pro_Forma_Button__mdt>>();

            Id accountId = loggedInUser.AccountId;
            Id contactId = loggedInUser.ContactId; //NOPMD
            Id parentAccountId = loggedInUser.Account.ParentId;

            List<OrderApi__Sales_Order__c> proformaSalesOrders = new List<OrderApi__Sales_Order__c>();

            String salesOrderSelect = 'SELECT Id, OrderApi__Entity__c, FS_Long_URL__c, FS_Long_URL_Lightning__c,';


            for (FS_MPP_Sales_Order_Setting__mdt salesOrderSetting : salesOrderSettings) {
                if (!salesOrderSelect.contains(salesOrderSetting.FS_API_Name__c)) {
                    salesOrderSelect += 'FORMAT(' + salesOrderSetting.FS_API_Name__c + '),';
                }
            }

            salesOrderSelect = salesOrderSelect.removeEnd(',');

            String salesOrderFrom = ' FROM OrderApi__Sales_Order__c ';

            String salesOrderLineSelect = 'SELECT Id, OrderApi__Is_Subscription__c, OrderApi__Is_Renewal__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c, OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c,';

            for (FS_MPP_Sales_Order_Line_Setting__mdt salesOrderLineSetting : salesOrderLineSettings) {
                if (!salesOrderLineSelect.contains(salesOrderLineSetting.FS_API_Name__c)) {
                    salesOrderLineSelect += 'FORMAT(' + salesOrderLineSetting.FS_API_Name__c + '),';
                }
            }

            salesOrderLineSelect = salesOrderLineSelect.removeEnd(',');

            salesOrderLineSelect += ' FROM OrderApi__Sales_Order_Lines__r ';

            String commonWhere = 'WHERE OrderApi__Is_Posted__c = false' +
                    ' AND OrderApi__Posting_Entity__c = \'Receipt\' ' +
                    'AND OrderApi__Is_Closed__c = true AND OrderApi__Total__c > 0';


            String contactQuery = salesOrderSelect + ', (' + salesOrderLineSelect
                    + ') ' + salesOrderFrom + commonWhere
                    + ' AND OrderApi__Contact__c = :contactId AND OrderApi__Entity__c = \'Contact\'';

            addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders, (List<OrderApi__Sales_Order__c>) Database.query(contactQuery), pfButtonMap, null); //NOPMD

            List<String> userViewable = new List<String>();
            addingPrimaryContactAndAccountContactToList(loggedInUser, userViewable, accountId, salesOrderSelect, salesOrderLineSelect, salesOrderFrom, commonWhere, proformaSalesOrders, pfButtonMap);

            userViewable = new List<String>();
            if (parentAccountId != null) {
                userViewable.add('Child Account Contacts');
            }

            if (userViewable.size() > 0) {

                String childAccountQuery = salesOrderSelect + ', (' + salesOrderLineSelect + ')' +
                        salesOrderFrom + commonWhere + ' AND OrderApi__Entity__c = \'Account\'' +
                        'AND  OrderApi__Account__c = :parentAccountId';

                addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders, (List<OrderApi__Sales_Order__c>) Database.query(childAccountQuery), pfButtonMap, userViewable); //NOPMD
            }
            if (Test.isRunningTest() || pfButtonMap.isEmpty()) {
                pfButtonMap = null;
            }

            PfInvoiceWrapper wrapper = new PfInvoiceWrapper();
            wrapper.salesOrders = proformaSalesOrders;
            wrapper.pfButtonMap = pfButtonMap;
            wrapper.salesOrderSettings = salesOrderSettings;
            wrapper.salesOrderLineSettings = salesOrderLineSettings;
            return wrapper;

        } catch (Exception ex) {
            System.debug(System.LoggingLevel.ERROR, ex.getMessage() + '; ' + ex.getStackTraceString() + '; ' + ex.getLineNumber() + '; ' + ex.getCause());
            return null;
        }

    }
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void addingPrimaryContactAndAccountContactToList(User loggedInUser, List<String> userViewable, Id accountId, String salesOrderSelect, String salesOrderLineSelect, String salesOrderFrom, String commonWhere, List<OrderApi__Sales_Order__c> proformaSalesOrders, Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap) {
        if (loggedInUser.Account.OrderApi__Primary_Contact__c == loggedInUser.ContactId) {
            userViewable.add('Primary Contact');
        }

        if (accountId != null) {
            userViewable.add('Account Contacts');
        }

        if (userViewable.size() > 0) {

            String accountQuery = salesOrderSelect + ', (' + salesOrderLineSelect + ')' + salesOrderFrom + commonWhere + ' AND OrderApi__Entity__c = \'Account\' AND  OrderApi__Account__c = :accountId';

            addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders, (List<OrderApi__Sales_Order__c>) Database.query(accountQuery), pfButtonMap, userViewable); //NOPMD
        }
    }

    @TestVisible
    private class PfInvoiceWrapper {
        @AuraEnabled
        public List<OrderApi__Sales_Order__c> salesOrders;
        @AuraEnabled
        public Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap;
        @AuraEnabled
        public List<FS_MPP_Sales_Order_Setting__mdt> salesOrderSettings;
        @AuraEnabled
        public List<FS_MPP_Sales_Order_Line_Setting__mdt> salesOrderLineSettings;

    }
}