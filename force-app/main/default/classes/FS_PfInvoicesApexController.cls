/**
 * Created by karan on 3/1/18.
 */
/**
 * @description Used in the Fonteva Visualforce community.
 * The controller for rendering the Sales Order on the Proforma Invoice component.
 */
@SuppressWarnings('PMD.ApexDoc')
public without sharing class FS_PfInvoicesApexController {
    private static final String METADATA_NAME = 'FS_Membership_Power_Pack_Settings';

    private static Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> pfButtonMap;

    public FS_PfInvoicesApexController() {
        pfButtonMap = new Map<String, List<FS_MPP_Pro_Forma_Button__mdt>>();
    }

    private static User getLoggedInUser() {
        List<User> userList = [
                SELECT Id, ContactId, AccountId, Account.OrderApi__Primary_Contact__c,
                        Account.ParentId
                FROM User
                WHERE Id = :UserInfo.getUserId() WITH SECURITY_ENFORCED
        ];

        if (userList != null && userList.size() > 0) {
            return userList.get(0);
        }
        return null;
    }

    public static Map<String, List<FS_MPP_Pro_Forma_Button__mdt>> getPfButtonMap() {
        return pfButtonMap;
    }

    private static void addPfButtonMap(OrderApi__Sales_Order__c salesOrder) {
        try {
            List<FS_MPP_Pro_Forma_Button__mdt> pfButtons = [
                    SELECT FS_Label__c, FS_URL__c,
                            FS_Controller__c, FS_Order__c, FS_Active__c
                    FROM FS_MPP_Pro_Forma_Button__mdt
                    WHERE (FS_Order__c > 0 AND FS_Active__c = TRUE) WITH SECURITY_ENFORCED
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
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'addPfButtonMap line number ' + ex.getLineNumber() + ' ' + ex));
        }
    }


    private static void addSalesOrdersWithSalesOrderLinesToList(List<OrderApi__Sales_Order__c> targetList, List<OrderApi__Sales_Order__c> listToTest) {
        try {
            for (OrderApi__Sales_Order__c currSalesOrder : listToTest) {
                if (currSalesOrder.OrderApi__Sales_Order_Lines__r.size() > 0) {
                    targetList.add(currSalesOrder);

                    addPfButtonMap(currSalesOrder);
                }
            }

        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'addSalesOrdersWithSalesOrderLinesToList line number ' + ex.getLineNumber() + ' ' + ex));
        }

    }


    public static List<OrderApi__Sales_Order__c> getPfInvoices() {
        try {
            User loggedInUser = getLoggedInUser();

            Id accountId = loggedInUser.AccountId;
            Id contactId = loggedInUser.ContactId;
            Id parentAccountId = loggedInUser.Account.ParentId;

            List<OrderApi__Sales_Order__c> proformaSalesOrders = new List<OrderApi__Sales_Order__c>();
            String salesOrderSelect = 'SELECT Id, Name, CreatedDate, OrderApi__Subtotal__c,' +
                    ' OrderApi__Total__c, OrderApi__Invoice_Date__c, FS_Long_URL__c';

            String salesOrderFrom = ' FROM OrderApi__Sales_Order__c ';

            String salesOrderLineSelect = 'SELECT OrderApi__Item__r.Name, OrderApi__Subtotal__c,' +
                    ' OrderApi__Item__r.OrderApi__Description__c,' +
                    ' OrderApi__Line_Description__c,OrderApi__Subscription__r.Name, ' +
                    'OrderApi__Item_Class__r.Name, OrderApi__End_Date__c, OrderApi__Activation_Date__c,' +
                    'OrderApi__Quantity__c, OrderApi__Sale_Price__c, ' +
                    'OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c FROM OrderApi__Sales_Order_Lines__r ';

            String commonWhere = 'WHERE OrderApi__Is_Posted__c = false' +
                    ' AND OrderApi__Posting_Entity__c = \'Receipt\' ' +
                    'AND OrderApi__Is_Closed__c = true AND OrderApi__Total__c > 0';


            String contactQuery = salesOrderSelect + ', (' + salesOrderLineSelect
                    + ' WHERE OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c = TRUE) ' + salesOrderFrom + commonWhere
                    + ' AND OrderApi__Contact__c = :contactId AND OrderApi__Entity__c = \'Contact\'';

            addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders,
                    (List<OrderApi__Sales_Order__c>) Database.query(contactQuery)); //NOPMD

            String includesQuery = '';
            if (loggedInUser.Account.OrderApi__Primary_Contact__c == loggedInUser.ContactId) {
                includesQuery += '\'Primary Contact\',';
            }

            if (accountId != null) {
                includesQuery += '\'Account Contacts\',';
            }

            includesQuery = includesQuery.removeEnd(',');
            if (includesQuery != '') {
                includesQuery = 'INCLUDES (' + includesQuery + ')';

                String accountQuery = salesOrderSelect + ', (' + salesOrderLineSelect
                        + ' WHERE OrderApi__Item__r.FS_Account_Subscriptions_Renew__c ' + includesQuery +
                        ' AND OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c = TRUE) ' +
                        +salesOrderFrom + commonWhere + ' AND OrderApi__Entity__c = \'Account\' AND  OrderApi__Account__c = :accountId';

                addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders,
                        (List<OrderApi__Sales_Order__c>) Database.query(accountQuery)); //NOPMD
            }

            includesQuery = '';
            if (parentAccountId != null) {
                includesQuery = '\'Child Account Contacts\'';
            }

            if (includesQuery != '') {
                includesQuery = ' INCLUDES (' + includesQuery + ')';

                String childAccountQuery = salesOrderSelect + ', (' + salesOrderLineSelect
                        + ' WHERE OrderApi__Item__r.FS_Account_Subscriptions_Renew__c ' + includesQuery
                        + ' AND OrderApi__Subscription__r.FS_Within_Renewal_Time_Frame__c = TRUE) ' +
                        salesOrderFrom + commonWhere + ' AND OrderApi__Entity__c = \'Account\'' +
                        'AND  OrderApi__Account__c = :parentAccountId';

                addSalesOrdersWithSalesOrderLinesToList(proformaSalesOrders,
                        (List<OrderApi__Sales_Order__c>) Database.query(childAccountQuery)); //NOPMD
            }

            if (Test.isRunningTest() || pfButtonMap.isEmpty()) {
                pfButtonMap = null;
            }
            return proformaSalesOrders;
        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'getpfinvoices line number ' + ex.getLineNumber() + ' ' + ex));
            return null;
        }
    }
}