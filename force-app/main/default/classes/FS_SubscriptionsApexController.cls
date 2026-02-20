/**
 * Created by karan on 3/2/18.
 */
/**
 * @description Used in the Fonteva Visualforce community.
 * The controller for the FS_Subscriptions Visualforce component that is used to render subscriptions
 * on the Fonteva Visualforce community.
 */
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global without sharing class FS_SubscriptionsApexController {
    /**
     * Wrapper Object for Subscriptions
     */
    public without sharing class SubscriptionWrapper {
        private OrderApi__Subscription__c subscription;
        private Boolean renew;
        private Boolean accountSubPrimary;
        private String status;
        private String endDate;
        private Boolean proformaExists;

        public SubscriptionWrapper(OrderApi__Subscription__c sub, Boolean ren, Boolean accSubPrimary, Datetime termEnd, Boolean pExists) {
            this.subscription = sub;
            this.renew = ren;
            this.accountSubPrimary = accSubPrimary;
            this.proformaExists = pExists;

            this.status = (sub.OrderApi__Status__c == 'Active' ? 'success' : 'warning');

            if (Schema.SObjectType.OrderApi__Subscription__c.fields.OrderApi__Current_Term_End_Date__c.isEncrypted() &&
                    FS_SubscriptionsApexController.isNotVAD(UserInfo.getUserId())){
                this.endDate = null;
            } else {
                this.endDate = (termEnd != null) ? termEnd.dateGmt().format() : null;
            }

        }

        public OrderApi__Subscription__c getSubscription() {
            return this.subscription;
        }

        public Boolean getRenew() {
            return this.renew;
        }

        public Boolean getProformaExists() {
            return this.proformaExists;
        }

        public Boolean getAccountSubPrimary() {
            return this.accountSubPrimary;
        }

        public String getEndDate() {
            return this.endDate;
        }

        public String getStatus() {
            return this.status;
        }
    }

    //TODO can we add a comment that better describes what this method does
    private static Boolean isNotVAD(Id userid){
        // check The profile
        Id pID = UserInfo.getProfileId();
        Boolean isVAD = [SELECT PermissionsViewEncryptedData FROM Profile WHERE Id =: pID].PermissionsViewEncryptedData;
        if (isVAD) {
            return false;
        }
        // check all Permission Sets
        List<Id> psIDs= new List<Id>();
        for (PermissionSetAssignment psa : [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId =:userid]){
            psIDs.add(psa.PermissionSetId);
        }
        for (PermissionSet ps : [SELECT PermissionsViewEncryptedData FROM PermissionSet WHERE Id IN :psIDs]){
            if (ps.PermissionsViewEncryptedData) {
                return false;
            }
        }
        return true;
    }


    /**
     * Pulls all Subscriptions associated with the Account that the logged in User is the Primary Contact of. The
     * subscriptions must be visible to Primary contact for them to appear in portal.
     *
     * @param currentUser
     *
     * @return
     */
    public static List<SubscriptionWrapper> getPrimaryContactSubscriptions(User currentUser) {

        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Current_Term_End_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c,
                                OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c, OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Account__r.OrderApi__Primary_Contact__c = :currentUser.ContactId
                AND OrderApi__Entity__c = 'Account'
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Primary Contact')
                AND CPBase__Hide_In_Portal__c != TRUE WITH SECURITY_ENFORCED
        ];

        List<SubscriptionWrapper> subscriptionWrappers = createAccountSubscriptionWrappers(subscriptions,'Primary Contact');
        return subscriptionWrappers;

    }


    /**
     * Pulls all Subscriptions associated with the Account that the logged in User is a part of. The subscriptions
     * must be visible to Account Contacts for them to appear in portal.
     *
     * @param currentUser
     *
     * @return
     */
    public static List<SubscriptionWrapper> getAccountSubscriptions(User currentUser) {
        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Current_Term_End_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Account'
                AND OrderApi__Account__c = :currentUser.Contact.AccountId
                AND OrderApi__Account__r.OrderApi__Primary_Contact__c != :currentUser.ContactId
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Account Contacts')
                AND CPBase__Hide_In_Portal__c != TRUE WITH SECURITY_ENFORCED
        ];

        List<SubscriptionWrapper> subscriptionWrappers = createAccountSubscriptionWrappers(subscriptions, 'Account Contacts');
        return subscriptionWrappers;
    }

    /**
     * Pulls all Subscriptions associated with Parent Accounts of the logged in User. The subscriptions
     * must be visible to Child Account Contacts for them to appear in portal.
     *
     *
     * @param currentUser
     *
     * @return
     */
    private static List<SubscriptionWrapper> getParentAccountSubscriptions(User currentUser) {
        List<Id> accountIds = new List<Id>();
        accountIds.add(currentUser.Contact.AccountId);

        List<Account> accounts = [SELECT Id, ParentId FROM Account WHERE Id = :currentUser.Contact.AccountId WITH SECURITY_ENFORCED ];
        Account currAccount = accounts[0];

        while (currAccount.ParentId != null) {
            accountIds.add(currAccount.ParentId);
            accounts = [SELECT Id, ParentId FROM Account WHERE Id = :currAccount.ParentId WITH SECURITY_ENFORCED ]; //NOPMD
            currAccount = accounts[0];
        }


        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Current_Term_End_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Account'
                AND OrderApi__Account__c != :currentUser.Contact.AccountId
                AND OrderApi__Account__c IN :AccountIds
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Child Account Contacts')
                AND CPBase__Hide_In_Portal__c != TRUE WITH SECURITY_ENFORCED
        ];

        List<SubscriptionWrapper> subscriptionWrappers = createAccountSubscriptionWrappers(subscriptions,'Child Account Contacts');
        return subscriptionWrappers;
    }

    // TODO design note: how do we handle Cancelled memberships? These will appear, when in theory they shouldnt
    private static List<SubscriptionWrapper> createAccountSubscriptionWrappers(List<OrderApi__Subscription__c> subscriptions, String contactFilter) {
        List<SubscriptionWrapper> subscriptionWrappers = new List<SubscriptionWrapper>();
        for (OrderApi__Subscription__c currSub : subscriptions) {
            Boolean pExists = false;
            if (currSub.OrderApi__Sales_Orders__r != null) {
                for (OrderApi__Sales_Order_Line__c salesOrderLine : currSub.OrderApi__Sales_Orders__r) {
                    if (salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c == 'Receipt' &&
                            salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c == false &&
                            salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Closed__c == true) {
                        pExists = true;
                        break;
                    }
                }
            }

            if (!currSub.OrderApi__Item__r.FS_Hide_Expired_Subscription__c || currSub.OrderApi__Status__c != 'Expired') {
                if (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c != null) {
                    SubscriptionWrapper temp = new SubscriptionWrapper(currSub,
                            (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains(contactFilter) && currSub.FS_Within_Renewal_Time_Frame__c), true,
                            currSub.OrderApi__Current_Term_End_Date__c, pExists);
                    subscriptionWrappers.add(temp);
                } else {
                    SubscriptionWrapper temp = new SubscriptionWrapper(currSub, false, true, currSub.OrderApi__Current_Term_End_Date__c, pExists);
                    subscriptionWrappers.add(temp);
                }
            } else if (currSub.FS_Within_Renewal_Time_Frame__c && currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c != null){
                if (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains(contactFilter)) {
                    SubscriptionWrapper temp = new SubscriptionWrapper(currSub, true, true, currSub.OrderApi__Current_Term_End_Date__c, pExists);
                    subscriptionWrappers.add(temp);
                }
            }
        }
        return subscriptionWrappers;
    }
    
    /**
     * Pulls all Contact Subscriptions for the associated logged in User.
     *
     *
     * @param currentUser
     *
     * @return
     */
    public static List<SubscriptionWrapper> getContactSubscriptions(User currentUser) {
        List<OrderApi__Subscription__c> contactSubscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Item__r.OrderApi__Display_Name__c, OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Entity__c, FS_Within_Renewal_Time_Frame__c,
                        FS_Customer_Name__c, OrderApi__Activated_Date__c, OrderApi__Current_Term_End_Date__c, OrderApi__Days_To_Lapse__c,
                        OrderApi__Status__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Contact'
                AND OrderApi__Contact__c = :currentUser.ContactId
                AND CPBase__Hide_In_Portal__c != TRUE WITH SECURITY_ENFORCED
        ];

        List<SubscriptionWrapper> subscriptionWrappers = new List<SubscriptionWrapper>();
        for (OrderApi__Subscription__c currSub : contactSubscriptions) {
            Boolean pExists = false;
            if (currSub.OrderApi__Sales_Orders__r != null) {
                for (OrderApi__Sales_Order_Line__c salesOrderLine : currSub.OrderApi__Sales_Orders__r) {
                    if (salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c == 'Receipt' &&
                            salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c == false &&
                            salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Closed__c == true) {
                        pExists = true;
                        break;
                    }
                }
            }

            if (!currSub.OrderApi__Item__r.FS_Hide_Expired_Subscription__c || currSub.OrderApi__Status__c != 'Expired') {
                SubscriptionWrapper temp = new SubscriptionWrapper(currSub, currSub.FS_Within_Renewal_Time_Frame__c, false,
                        currSub.OrderApi__Current_Term_End_Date__c, pExists);
                subscriptionWrappers.add(temp);

            } else if (currSub.FS_Within_Renewal_Time_Frame__c){
                SubscriptionWrapper temp = new SubscriptionWrapper(currSub, currSub.FS_Within_Renewal_Time_Frame__c, false,
                        currSub.OrderApi__Current_Term_End_Date__c, pExists);
                subscriptionWrappers.add(temp);
            }
        }
        return subscriptionWrappers;
    }


    /**
     * Compiles a list of all visible subscriptions associated with the logged in user
     *
     *
     * @return
     */

    public static List<SubscriptionWrapper> getAllSubscriptions() {

        List<User> loggedInUser = [SELECT ContactId, Contact.AccountId, Contact.Account.ParentId FROM User WHERE Id = :UserInfo.getUserId() WITH SECURITY_ENFORCED ];
        if (loggedInUser.size() > 0 && loggedInUser.get(0).ContactId != null) {
            User currentUser = loggedInUser.get(0);
            List<SubscriptionWrapper> allSubscriptions = new List<SubscriptionWrapper>();
            allSubscriptions.addAll(getContactSubscriptions(currentUser));
            allSubscriptions.addAll(getPrimaryContactSubscriptions(currentUser));
            allSubscriptions.addAll(getAccountSubscriptions(currentUser));
            allSubscriptions.addAll(getParentAccountSubscriptions(currentUser));
            return allSubscriptions;
        }
        return null;
    }
}