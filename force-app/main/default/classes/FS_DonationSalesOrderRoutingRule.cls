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

global without sharing class FS_DonationSalesOrderRoutingRule extends Framework.Domain{
    public FS_DonationSalesOrderRoutingRule(List<OrderApi__Sales_Order__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_DonationSalesOrderRoutingRule(sObjectList);
        }
    }

    public override void afterUpdate(Map<Id, SObject> oldMap) {
        Framework.Log.push(FS_DonationSalesOrderRoutingRule.class.getName(), 'afterUpdate');
        processSalesOrders((Map<Id, OrderApi__Sales_Order__c>) oldMap);
        Framework.Log.pop();
    }

    private static Savepoint sp = Database.setSavepoint();

    public static void processSalesOrders(Map<Id, OrderApi__Sales_Order__c> oldMap) {
        System.debug(LoggingLevel.DEBUG, 'oldMap: ' + oldMap);
        List<OrderApi__Sales_Order_Line__c> salesOrderLinesToCheck = [
                SELECT Id, OrderApi__Contact__c, OrderApi__Account__c,
                        OrderApi__Sales_Order__c,
                        OrderApi__Entity__c,
                        OrderApi__Total__c,
                        OrderApi__Item__r.OrderApi__Is_Contribution__c,
                        OrderApi__Sales_Order__r.OrderApi__Is_Posted__c,
                        OrderApi__Sales_Order__r.OrderApi__Posted_Date__c
                FROM OrderApi__Sales_Order_Line__c
                WHERE OrderApi__Sales_Order__c IN :oldMap.keySet()
                AND OrderApi__Sales_Order__r.OrderApi__Is_Closed__c = TRUE
                AND OrderApi__Sales_Order__r.OrderApi__Is_Posted__c = TRUE
        ];

        List<OrderApi__Sales_Order_Line__c> salesOrderLinesForDonation = new List<OrderApi__Sales_Order_Line__c>();


        for (OrderApi__Sales_Order_Line__c currSOL : salesOrderLinesToCheck) {

            if (currSOL.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c
                    && !oldMap.get(currSOL.OrderApi__Sales_Order__c).OrderApi__Is_Posted__c) { // make sure this update is for new postings
                // add to salesOrderLinesForDonation to create donations
                salesOrderLinesForDonation.add(currSOL);
            }
        }

        // create donation
        createDonation(salesOrderLinesForDonation);
    }

    public static void createDonation(List<OrderApi__Sales_Order_Line__c> sols) {
        List<ISOC_Donation__c> donations = new List<ISOC_Donation__c>();
        for (OrderApi__Sales_Order_Line__c sol : sols) {
            if ((sol.OrderApi__Entity__c == 'Account' || sol.OrderApi__Entity__c == 'Contact') &&
                    sol.OrderApi__Item__r.OrderApi__Is_Contribution__c && sol.OrderApi__Total__c > 0 &&
                    sol.OrderApi__Sales_Order__r.OrderApi__Is_Posted__c) {
                donations.add(new ISOC_Donation__c(ISOC_Account__c = sol.OrderApi__Account__c, ISOC_Entity__c = sol.OrderApi__Entity__c,
                        ISOC_Contact__c = sol.OrderApi__Contact__c, ISOC_Sales_Order_Line__c = sol.Id, ISOC_Amount__c = sol.OrderApi__Total__c,
                        ISOC_Date__c = sol.OrderApi__Sales_Order__r.OrderApi__Posted_Date__c));
            }
        }
        if (donations.size() > 0) {
            insert donations;
        }
    }
}