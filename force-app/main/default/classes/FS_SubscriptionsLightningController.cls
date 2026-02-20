/**
* /*************************************************************************
*
* fusionSpan CONFIDENTIAL
* __________________
*
*  All Rights Reserved.
*
* NOTICE:  All information contained herein is, and remains
* the property of fusionSpan LLC,
* The intellectual and technical concepts contained
* herein are proprietary to fusionSpan
* and may be covered by U.S. and Foreign Patents,
* patents in process, and are protected by trade secret or copyright law.
* Dissemination of this information or reproduction of this material
* is strictly forbidden unless prior written permission is obtained
* from fusionSpan.
*/

/**
 * @description Used in the Lightning community.
 * The controller for the FS_Subscriptions aura component that shows subscriptions
 * on the community.
 */
@SuppressWarnings('PMD.ApexDoc')
public without sharing class FS_SubscriptionsLightningController {
    /**
     * @description To pull all Contact Subscriptions for the associated logged in User.
     * @param currentUser Current User Record
     * @param allSubscriptions Existing Subscriptions records
     */
    @SuppressWarnings('PMD.CyclomaticComplexity')
    private static void getContactSubscriptions(User currentUser, Map<Id, SubscriptionWrapper> allSubscriptions) {
        List<OrderApi__Subscription__c> contactSubscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Paid_Through_Date__c, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Item__r.OrderApi__Image_Path__c, OrderApi__Account__r.Name, OrderApi__Term_Start_Date__c, OrderApi__Entity__c, FS_Within_Renewal_Time_Frame__c,
                        FS_Customer_Name__c, OrderApi__Activated_Date__c, OrderApi__Term_End_Date__c, OrderApi__Days_To_Lapse__c,
                        OrderApi__Status__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Contact'
                AND OrderApi__Contact__c = :currentUser.ContactId
                AND OrderApi__Hide_In_Portal__c != TRUE
                WITH SECURITY_ENFORCED
        ];

        for (OrderApi__Subscription__c currSub : contactSubscriptions) {
            Boolean pExists = false;
            if (currSub.OrderApi__Sales_Orders__r != null) {
                for (OrderApi__Sales_Order_Line__c salesOrderLine : currSub.OrderApi__Sales_Orders__r) {
                    if (salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c == 'Receipt' && salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c == false && salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Closed__c == true) {
                        pExists = true;
                        break;
                    }
                }
            }

            if (!currSub.OrderApi__Item__r.FS_Hide_Expired_Subscription__c || currSub.OrderApi__Status__c != 'Expired') {
                allSubscriptions.put(currSub.Id, new SubscriptionWrapper(currSub, currSub.FS_Within_Renewal_Time_Frame__c, false,
                        currSub.OrderApi__Term_End_Date__c, currSub.OrderApi__Term_Start_Date__c, currSub.OrderApi__Paid_Through_Date__c, pExists));
            } else if (currSub.FS_Within_Renewal_Time_Frame__c) {
                allSubscriptions.put(currSub.Id, new SubscriptionWrapper(currSub, currSub.FS_Within_Renewal_Time_Frame__c, false,
                        currSub.OrderApi__Term_End_Date__c, currSub.OrderApi__Term_Start_Date__c, currSub.OrderApi__Paid_Through_Date__c, pExists));
            }
        }
    }

    /**
     * @description To pull all Subscriptions associated with the Account that the logged in User is the Primary Contact of. The
     * subscriptions must be visible to Primary contact for them to appear in portal.
     * @param currentUser Current User Record
     * @param allSubscriptions Existing Subscriptions records
     */
    public static void getPrimaryContactSubscriptions(User currentUser, Map<Id, SubscriptionWrapper> allSubscriptions) {
        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Paid_Through_Date__c, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Item__r.OrderApi__Image_Path__c, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Term_End_Date__c, OrderApi__Term_Start_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c,
                                OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c, OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Account__r.OrderApi__Primary_Contact__c = :currentUser.ContactId
                AND OrderApi__Entity__c = 'Account'
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Primary Contact')
                AND OrderApi__Hide_In_Portal__c != TRUE
                WITH SECURITY_ENFORCED
        ];

        createAccountSubscriptionWrappers(subscriptions, 'Primary Contact', allSubscriptions);
    }

    /**
     * @description To pull all Subscriptions associated with the Account that the logged in User is a part of. The subscriptions
     * must be visible to Account Contacts for them to appear in portal.
     * @param currentUser Current User Record
     * @param allSubscriptions Existing Subscriptions records
     */
    public static void getAccountContactsSubscriptions(User currentUser, Map<Id, SubscriptionWrapper> allSubscriptions) {
        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Paid_Through_Date__c, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Item__r.OrderApi__Image_Path__c, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Term_End_Date__c, OrderApi__Term_Start_Date__c,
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
                AND OrderApi__Hide_In_Portal__c != TRUE
                WITH SECURITY_ENFORCED
        ];

        createAccountSubscriptionWrappers(subscriptions, 'Account Contacts', allSubscriptions);
    }

    /**
     * @description To pull all Subscriptions associated with Parent Accounts of the logged in User. The subscriptions
     * must be visible to Child Account Contacts for them to appear in portal.
     * @param currentUser Current User Record
     * @param allSubscriptions Existing Subscriptions records
     */
    private static void getParentAccountSubscriptions(User currentUser, Map<Id, SubscriptionWrapper> allSubscriptions) {
        List<Id> accountIds = new List<Id>();
        accountIds.add(currentUser.Contact.AccountId);

        List<Account> accounts = [SELECT Id, ParentId FROM Account WHERE Id = :currentUser.Contact.AccountId WITH SECURITY_ENFORCED];
        Account currAccount = accounts[0];
        while (currAccount.ParentId != null) {
            accountIds.add(currAccount.ParentId);
            accounts = [SELECT Id, ParentId FROM Account WHERE Id = :currAccount.ParentId WITH SECURITY_ENFORCED]; //NOPMD
            currAccount = accounts[0];
        }

        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Paid_Through_Date__c, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Item__r.OrderApi__Image_Path__c, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Term_End_Date__c, OrderApi__Term_Start_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Account'
                AND OrderApi__Account__c != :currentUser.Contact.AccountId
                AND OrderApi__Account__c IN :accountIds
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Child Account Contacts')
                AND OrderApi__Hide_In_Portal__c != TRUE
                WITH SECURITY_ENFORCED
        ];

        createAccountSubscriptionWrappers(subscriptions, 'Child Account Contacts', allSubscriptions);
    }

    /**
     * @description To pull all Subscriptions associated with the Account that the logged in User is a part of. The subscriptions
     * must be visible to Subscription Contact for them to appear in portal.
     * @param currentUser Current User Record
     * @param allSubscriptions Existing Subscriptions records
     */
    public static void getSubscriptionContactSubscriptions(User currentUser, Map<Id, SubscriptionWrapper> allSubscriptions) {
        List<OrderApi__Subscription__c> subscriptions = [
                SELECT Id, OrderApi__Item__r.Name, OrderApi__Paid_Through_Date__c, OrderApi__Item__r.OrderApi__Display_Name__c,OrderApi__Item__r.FS_Hide_Expired_Subscription__c,
                        OrderApi__Account__r.Name, OrderApi__Item__r.OrderApi__Image_Path__c, OrderApi__Entity__c, OrderApi__Item__r.FS_Account_Subscriptions_Renew__c,
                        FS_Within_Renewal_Time_Frame__c, OrderApi__Activated_Date__c, OrderApi__Term_End_Date__c, OrderApi__Term_Start_Date__c,
                        OrderApi__Days_To_Lapse__c, OrderApi__Status__c, FS_Customer_Name__c, (
                        SELECT OrderApi__Sales_Order__r.OrderApi__Is_Posted__c, OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c,
                                OrderApi__Sales_Order__r.OrderApi__Is_Closed__c
                        FROM OrderApi__Sales_Orders__r
                )
                FROM OrderApi__Subscription__c
                WHERE OrderApi__Entity__c = 'Account'
                AND OrderApi__Contact__c = :currentUser.ContactId
                AND OrderApi__Account__r.OrderApi__Primary_Contact__c != :currentUser.ContactId
                AND OrderApi__Item__r.FS_Account_Subscriptions_Visible__c INCLUDES ('Subscription Contact')
                AND OrderApi__Hide_In_Portal__c != TRUE
                WITH SECURITY_ENFORCED
        ];

        createAccountSubscriptionWrappers(subscriptions, 'Subscription Contact', allSubscriptions);
    }

    // TODO design note: how do we handle Cancelled memberships? These will appear, when in theory they shouldn't
    @SuppressWarnings('PMD.CyclomaticComplexity')
    private static void createAccountSubscriptionWrappers(List<OrderApi__Subscription__c> subscriptions, String contactFilter, Map<Id, SubscriptionWrapper> allSubscriptions) {
        for (OrderApi__Subscription__c currSub : subscriptions) {
            Boolean pExists = false;
            if (currSub.OrderApi__Sales_Orders__r != null) {
                for (OrderApi__Sales_Order_Line__c salesOrderLine : currSub.OrderApi__Sales_Orders__r) {
                    if (salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Posting_Entity__c == 'Receipt' && salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c == false && salesOrderLine.OrderApi__Sales_Order__r.OrderApi__Is_Closed__c == true) {
                        pExists = true;
                        break;
                    }
                }
            }

            if (!currSub.OrderApi__Item__r.FS_Hide_Expired_Subscription__c || currSub.OrderApi__Status__c != 'Expired') {
                if (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c != null) {
                    if (!allSubscriptions.containsKey(currSub.Id)
                            || (allSubscriptions.containsKey(currSub.Id) && !allSubscriptions.get(currSub.Id).renew && currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains(contactFilter) && currSub.FS_Within_Renewal_Time_Frame__c)) {
                        allSubscriptions.put(currSub.Id, new SubscriptionWrapper(currSub,
                                (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains(contactFilter) && currSub.FS_Within_Renewal_Time_Frame__c), true,
                                currSub.OrderApi__Term_End_Date__c, currSub.OrderApi__Term_Start_Date__c, currSub.OrderApi__Paid_Through_Date__c, pExists));
                    }
                } else {
                    if (!allSubscriptions.containsKey(currSub.Id)) {
                        allSubscriptions.put(currSub.Id, new SubscriptionWrapper(currSub, false, true, currSub.OrderApi__Term_End_Date__c, currSub.OrderApi__Term_Start_Date__c, currSub.OrderApi__Paid_Through_Date__c, pExists));
                    }
                }
            } else if (currSub.FS_Within_Renewal_Time_Frame__c && currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c != null) {
                if (currSub.OrderApi__Item__r.FS_Account_Subscriptions_Renew__c.contains(contactFilter)) {
                    if (!allSubscriptions.containsKey(currSub.Id) && !allSubscriptions.get(currSub.Id).renew) {
                        allSubscriptions.put(currSub.Id, new SubscriptionWrapper(currSub, true, true, currSub.OrderApi__Term_End_Date__c, currSub.OrderApi__Term_Start_Date__c, currSub.OrderApi__Paid_Through_Date__c, pExists));
                    }
                }
            }
        }
    }

    @AuraEnabled
    public static List<SubscriptionWrapper> getAllSubscriptions() {
        List<User> loggedInUser = [SELECT ContactId, Contact.AccountId, Contact.Account.ParentId FROM User WHERE Id = :UserInfo.getUserId() WITH SECURITY_ENFORCED];
        if (loggedInUser.size() > 0 && loggedInUser.get(0).ContactId != null) {
            User currentUser = loggedInUser.get(0);
            Map<Id, SubscriptionWrapper> allSubscriptions = new Map<Id, SubscriptionWrapper>();

            getContactSubscriptions(currentUser, allSubscriptions);
            getPrimaryContactSubscriptions(currentUser, allSubscriptions);
            getAccountContactsSubscriptions(currentUser, allSubscriptions);
            getParentAccountSubscriptions(currentUser, allSubscriptions);
            getSubscriptionContactSubscriptions(currentUser, allSubscriptions);

            return allSubscriptions.values();
        }
        return null;
    }

    @AuraEnabled
    public static String getProformaURL(String siteURL) {
        List<LTE__Menu_Item__c> menuItem = [SELECT Id, LTE__URL__c FROM LTE__Menu_Item__c WHERE LTE__Profile_Menu_Item_Component__c LIKE '%PfInvoices%' AND LTE__URL__c LIKE :siteURL WITH SECURITY_ENFORCED LIMIT 1];
        if (menuItem.size() != 0 && menuItem[0].LTE__URL__c != null) {
            return menuItem[0].LTE__URL__c;
        }
        return '';
    }

    @AuraEnabled
    public static String getSubInstruction(String siteURL) {
        List<LTE__Site__c> sites = [SELECT Id, LTE__Manage_Subscription_Instructions__c, LTE__Site_URL__c FROM LTE__Site__c WITH SECURITY_ENFORCED];

        for (LTE__Site__c s : sites) {
            if (siteURL.contains(s.LTE__Site_URL__c)) {
                return s.LTE__Manage_Subscription_Instructions__c;
            }
        }
        return '';
    }

    @TestVisible
    private class SubscriptionWrapper {
        @AuraEnabled
        public OrderApi__Subscription__c subscription;
        @AuraEnabled
        public Boolean renew;
        @AuraEnabled
        public Boolean accountSubPrimary;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String endDate;
        @AuraEnabled
        public String startDate;
        @AuraEnabled
        public String paidThroughDate;
        @AuraEnabled
        public Boolean proformaExists;

        @SuppressWarnings('PMD.ExcessiveParameterList')
        public SubscriptionWrapper(OrderApi__Subscription__c sub, Boolean ren, Boolean accSubPrimary, Datetime termEnd, Datetime termStart, Datetime paidThroughDate, Boolean pExists) {
            this.subscription = sub;
            this.renew = ren;
            this.accountSubPrimary = accSubPrimary;
            this.proformaExists = pExists;

            if (sub.OrderApi__Status__c == 'Active') {
                this.status = 'activeSub';
            } else if (sub.OrderApi__Status__c == 'Expired' && sub.FS_Within_Renewal_Time_Frame__c == true) {
                this.status = 'graceSub';
            } else {
                this.status = 'expiredSub';
            }

            this.endDate = (termEnd != null) ? termEnd.dateGmt().format() : null;
            this.startDate = (termStart != null) ? termStart.dateGmt().format() : null;
            this.paidThroughDate = (paidThroughDate != null) ? paidThroughDate.dateGmt().format() : null;
        }
    }
}