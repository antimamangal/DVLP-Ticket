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
global without sharing class FS_DonationReceiptRoutingRule extends Framework.Domain {

    public FS_DonationReceiptRoutingRule(List<OrderApi__Transaction_Line__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_DonationReceiptRoutingRule(sObjectList);
        }
    }

    global override void afterInsert() {
        Framework.Log.push(FS_DonationReceiptRoutingRule.class.getName(), 'afterInsert');
        try {
            processTransactions(records);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, String.format('{0} at line {1}', new List<String>{
                    e.getMessage(), String.valueOf(e.getLineNumber())
            }));
        }
        Framework.Log.pop();
    }

    private static void processTransactions(List<OrderApi__Transaction_Line__c> transactionLineList) {
        System.debug(transactionLineList);
        List<OrderApi__Transaction_Line__c> receiptLineList = [
                SELECT OrderApi__Sales_Order__r.OrderApi__Contact__c,
                        OrderApi__Sales_Order__r.OrderApi__Account__c,
                        OrderApi__Sales_Order__r.OrderApi__Entity__c,
                        OrderApi__Sales_Order__c,
                        OrderApi__Sales_Order_Line__c,
                        OrderApi__Item__r.OrderApi__Is_Contribution__c,
                        OrderApi__Sales_Order__r.OrderApi__Posted_Date__c,
                        OrderApi__Receipt_Line_R__r.OrderApi__Total__c,
                        OrderApi__Receipt_Line_R__c,
                        OrderApi__Receipt_Line__c,
                        //Below Lines are for ISOC_Donation_Records
                        OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Contact__c,
                        OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Account__c,
                        OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Entity__c,
                        OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Posted_Date__c,
                        OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__c,
                        OrderApi__Receipt_Line__r.OrderApi__Total__c
                FROM OrderApi__Transaction_Line__c
                WHERE Id IN :transactionLineList AND
                OrderApi__Credit__c > 0
        ];

        List<TransactionLineDetail> transactionLineDetails = prepareTransactionLineDetails(receiptLineList);
        createDonation(transactionLineDetails);
    }

    private static void createDonation(List<TransactionLineDetail> transactionLineDetails) {
        Map<Id, List<ISOC_Donation__c>> donationListByContactId = getDonationListByContactId(transactionLineDetails);

        List<ISOC_Donation__c> donations = new List<ISOC_Donation__c>();
        for (TransactionLineDetail transactionLineDetail : transactionLineDetails) {

            if (transactionLineDetail.isContribution && transactionLineDetail.totalAmount > 0) {

                if (!donationExists(transactionLineDetail, donationListByContactId)) {
                    donations.add(
                            new ISOC_Donation__c(
                                    ISOC_Account__c = transactionLineDetail.accountId,
                                    ISOC_Entity__c = transactionLineDetail.entity,
                                    ISOC_Contact__c = transactionLineDetail.contactId,
                                    ISOC_Sales_Order_Line__c = transactionLineDetail.salesOrderLineId,
                                    ISOC_Amount__c = transactionLineDetail.totalAmount,
                                    ISOC_Date__c = transactionLineDetail.postedDate,
                                    ISOC_Receipt_Line__c = transactionLineDetail.receiptLineId,
                                    ISOC_Receipt_Line_R__c = transactionLineDetail.receiptLine_R_Id,
                                    ISOC_Transaction_Line__c = transactionLineDetail.recordId
                            )
                    );
                }
            }
        }

        if (!donations.isEmpty()) {
            insert donations;
        }
    }

    private static Map<Id, List<ISOC_Donation__c>> getDonationListByContactId(List<TransactionLineDetail> transactionLineDetails) {
        Map<Id, List<ISOC_Donation__c>> donationListByContactId = new Map<Id, List<ISOC_Donation__c>>();

        Set<Id> contactIdSet = new Set<Id>();
        for (TransactionLineDetail transactionLineDetail : transactionLineDetails) {
            contactIdSet.add(transactionLineDetail.contactId);
        }

        List<ISOC_Donation__c> donationList = [
                SELECT ISOC_Sales_Order_Line__c, ISOC_Contact__c
                FROM ISOC_Donation__c
                WHERE ISOC_Contact__c IN :contactIdSet
        ];

        for (ISOC_Donation__c donation : donationList) {
            if (!donationListByContactId.containsKey(donation.ISOC_Contact__c)) {
                donationListByContactId.put(donation.ISOC_Contact__c, new List<ISOC_Donation__c>());
            }
            donationListByContactId.get(donation.ISOC_Contact__c).add(donation);
        }
        return donationListByContactId;
    }

    private static Boolean donationExists(TransactionLineDetail transactionLineDetail, Map<Id, List<ISOC_Donation__c>> donationListByContactId) {
        List<ISOC_Donation__c> donationList = donationListByContactId.get(transactionLineDetail.contactId);
        if (donationList != null) {
            for (ISOC_Donation__c donation : donationList) {
                if (donation.ISOC_Sales_Order_Line__c == transactionLineDetail.SalesOrderLineId) {
                    return true;
                }
            }
        }
        return false;
    }

    private static List<TransactionLineDetail> prepareTransactionLineDetails(List<OrderApi__Transaction_Line__c> transactionLineList) {
        List<TransactionLineDetail> transactionLineDetails = new List<TransactionLineDetail>();
        for (OrderApi__Transaction_Line__c transactionLine : transactionLineList) {
            transactionLineDetails.add(new TransactionLineDetail(transactionLine));
        }
        return transactionLineDetails;
    }

    public class TransactionLineDetail {
        public Id recordId { get; set; }
        public Id contactId { get; set; }
        public Id accountId { get; set; }
        public String entity { get; set; }
        public Id salesOrderId { get; set; }
        public Id salesOrderLineId { get; set; }
        public Boolean isContribution { get; set; }
        public Date postedDate { get; set; }
        public Decimal totalAmount { get; set; }
        public Id receiptLine_R_Id { get; set; }
        public Id receiptLineId { get; set; }

        public TransactionLineDetail(OrderApi__Transaction_Line__c transactionLine) {
            if (transactionLine.OrderApi__Sales_Order__c != null) {
                this.contactId = transactionLine.OrderApi__Sales_Order__r.OrderApi__Contact__c;
                this.accountId = transactionLine.OrderApi__Sales_Order__r.OrderApi__Account__c;
                this.entity = transactionLine.OrderApi__Sales_Order__r.OrderApi__Entity__c;
                this.salesOrderId = transactionLine.OrderApi__Sales_Order__c;
                this.postedDate = transactionLine.OrderApi__Sales_Order__r.OrderApi__Posted_Date__c;
            } else if (transactionLine.OrderApi__Sales_Order__c == null && transactionLine.OrderApi__Sales_Order_Line__c != null) {
                this.contactId = transactionLine.OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Contact__c;
                this.accountId = transactionLine.OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Account__c;
                this.entity = transactionLine.OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Entity__c;
                this.salesOrderId = transactionLine.OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__c;
                this.postedDate = transactionLine.OrderApi__Sales_Order_Line__r.OrderApi__Sales_Order__r.OrderApi__Posted_Date__c;
            }

            if (transactionLine.OrderApi__Receipt_Line_R__c != null) {
                this.receiptLine_R_Id = transactionLine.OrderApi__Receipt_Line_R__c;
                this.totalAmount = transactionLine.OrderApi__Receipt_Line_R__r.OrderApi__Total__c;
            } else if (transactionLine.OrderApi__Receipt_Line_R__c == null && transactionLine.OrderApi__Receipt_Line__c != null) {
                this.receiptLine_R_Id = null;
                this.totalAmount = transactionLine.OrderApi__Receipt_Line__r.OrderApi__Total__c;
            }

            this.recordId = transactionLine.Id;
            this.salesOrderLineId = transactionLine.OrderApi__Sales_Order_Line__c;
            this.isContribution = transactionLine.OrderApi__Item__r.OrderApi__Is_Contribution__c;
            this.receiptLineId = transactionLine.OrderApi__Receipt_Line__c;
        }
    }
}