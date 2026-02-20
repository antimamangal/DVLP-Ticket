/**
 * Created by bdogan on 10/21/24.
 */

public with sharing class ISOC_DonationProcessRecordBatch implements Database.Batchable<SObject>, Schedulable, Database.Stateful {
    private List<String> failedDonations = new List<String>();
    private Integer totalDonations = 0;
    private ISOC_Donation_Batch__mdt batchConfiguration;
    private static final String CREDIT_CARD = 'Credit Card';
    private static final String CASH_RECEIPT = 'Cash Receipt';
    private static final String STATUS_FAILED = 'Failed';
    private static final String STATUS_PROCESSED = 'Processed';
    private static final String FAILURE_CONTACT = '1- Contact Creation';
    private static final String FAILURE_SALES_ORDER = '2- Sales Order Creation';
    private static final String FAILURE_SALES_ORDER_LINE = '3- Sales Order Line Creation';
    private static final String FAILURE_RECEIPT = '4- Receipt Creation';
    private static final String FAILURE_RECEIPT_LINE = '5- Receipt Line Creation';

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([
                SELECT Id, id__c, supporter_first_name__c, supporter_last_name__c, supporter_email__c,
                        supporter_address_line1__c, supporter_address_line2__c, supporter_address_city__c,
                        supporter_address_region__c, supporter_address_postal_code__c, supporter_address_country__c,
                        amount__c,
                        currency__c,
                        payout_amount_in_default_currency__c,
                        amount_in_default_currency__c,
                        credit_card_last4__c,
                        campaign_name__c,
                        Process_Status__c,
                        Process_Contact__c,
                        Process_Error_Message__c,
                        Process_Sales_Order__c
                FROM ISOC_Donation_Record__c
                WHERE Process_Status__c = 'Pending'
                AND supporter_email__c != NULL
                AND amount_in_default_currency__c != 0
                ORDER BY created_at__c ASC
        ]);
    }

    public void execute(Database.BatchableContext context, List<ISOC_Donation_Record__c> donations) {
        Set<String> donationEmailSet = new Set<String>();
        Set<String> campaignNameSet = new Set<String>();

        Map<Id, String> donationIdErrorMessageMap = new Map<Id, String>();
        Map<Id, String> donationIdFailedStepMap = new Map<Id, String>();
        Map<Id, Contact> donationIdContactMap = new Map<Id, Contact>();
        Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap = new Map<Id, OrderApi__Sales_Order__c>();
        Map<Id, OrderApi__Sales_Order_Line__c> donationIdSalesOrderLineMap = new Map<Id, OrderApi__Sales_Order_Line__c>();
        Map<Id, OrderApi__Receipt__c> donationIdReceiptMap = new Map<Id, OrderApi__Receipt__c>();

        for (ISOC_Donation_Record__c donation : donations) {
            donationEmailSet.add(donation.supporter_email__c);
            campaignNameSet.add(donation.campaign_name__c);
        }

        // Get  matching contacts
        List<Contact> contacts = getContactWithMatchingEmail(donationEmailSet);

        // Generate contact records for unmatched donations
        List<Contact> contactsNewCreated = createContactForUnmatchedEmailAddress(contacts, donations, donationIdFailedStepMap, donationIdErrorMessageMap);
        contacts.addAll(contactsNewCreated);
        populateDonationIdContactMap(donations, contacts, donationIdContactMap, donationIdFailedStepMap, donationIdErrorMessageMap);

        // Create Sales Order and Sales Order Line
        Map<String, Id> campaignNameItemIdMap = getCampaignNameItemIdMap(campaignNameSet);
        generateSalesOrder(donations, donationIdContactMap, donationIdSalesOrderMap, donationIdFailedStepMap, donationIdErrorMessageMap);
        generateSalesOrderLines(donations, donationIdContactMap, donationIdSalesOrderMap, donationIdSalesOrderLineMap, campaignNameItemIdMap, donationIdFailedStepMap, donationIdErrorMessageMap);

        // Create Sales Receipt and Receipt Line
        generateReceipt(donations, donationIdSalesOrderMap, donationIdReceiptMap, donationIdFailedStepMap, donationIdErrorMessageMap);
        generateReceiptLines(donationIdReceiptMap, donationIdSalesOrderMap, donationIdSalesOrderLineMap, donationIdFailedStepMap, donationIdErrorMessageMap);

        updateSalesOrderPostedDateAndPostReceipt(donationIdReceiptMap, donationIdSalesOrderMap, donationIdErrorMessageMap);

        updateDonationRecord(donations, donationIdContactMap, donationIdFailedStepMap, donationIdErrorMessageMap, donationIdSalesOrderMap, donationIdReceiptMap);
    }

    private List<Contact> getContactWithMatchingEmail(Set<String> donationIdEmailSet) {
        return [
                SELECT Id,
                        FirstName,
                        LastName,
                        AccountId,
                        Email
                FROM Contact
                WHERE Email IN :donationIdEmailSet
        ];
    }

    private void populateDonationIdContactMap(List<ISOC_Donation_Record__c> donations, List<Contact> contacts, Map<Id, Contact> donationIdContactMap, Map<Id, String> donationIdFailedStepMap, Map<Id, String> donationIdErrorMessageMap) {
        Map<String, Contact> emailAddressContactMap = new Map<String, Contact>();
        for (Contact contact : contacts) {
            if (contact.Id != null) {
                emailAddressContactMap.put(contact.Email, contact);
            }
        }

        // Store all email vs error messages
        // This is needed because there may be donors having multiple donations
        Map<String, String> emailAddressFailedStepMap = new Map<String, String>();
        Map<String, String> emailAddressErrorMessageMap = new Map<String, String>();

        for (ISOC_Donation_Record__c donation : donations) {
            if (donationIdFailedStepMap.containsKey(donation.Id)) {
                emailAddressFailedStepMap.put(donation.supporter_email__c, donationIdFailedStepMap.get(donation.Id));
            }

            if (donationIdErrorMessageMap.containsKey(donation.Id)) {
                emailAddressErrorMessageMap.put(donation.supporter_email__c, donationIdErrorMessageMap.get(donation.Id));
            }
        }

        for (ISOC_Donation_Record__c donation : donations) {

            if (emailAddressContactMap.containsKey(donation.supporter_email__c)) {
                Contact contact = emailAddressContactMap.get(donation.supporter_email__c);
                donationIdContactMap.put(donation.Id, contact);
            } else {
                // Add same failed step for donor having Multiple donations
                if (!donationIdFailedStepMap.containsKey(donation.Id) && emailAddressFailedStepMap.containsKey(donation.supporter_email__c)) {
                    donationIdFailedStepMap.put(donation.Id, emailAddressFailedStepMap.get(donation.supporter_email__c));
                }

                // Add same error message for donor having Multiple donations
                if (!donationIdErrorMessageMap.containsKey(donation.Id) && emailAddressErrorMessageMap.containsKey(donation.supporter_email__c)) {
                    donationIdErrorMessageMap.put(donation.Id, emailAddressErrorMessageMap.get(donation.supporter_email__c));
                }
            }
        }
    }

    private List<Contact> createContactForUnmatchedEmailAddress(
            List<Contact> existingContacts,
            List<ISOC_Donation_Record__c> donations,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap) {

        Set<String> existingContactEmailSet = new Set<String>();
        List<Contact> contactsToInsert = new List<Contact>();
        Map<Integer, Id> indexNumberDonationIdMap = new Map<Integer, Id>();

        for (Contact contact : existingContacts) {
            existingContactEmailSet.add(contact.Email);
        }

        Integer index = 0;
        for (ISOC_Donation_Record__c donation : donations) {
            if (!existingContactEmailSet.contains(donation.supporter_email__c)) {
                try {
                    Contact contact = new Contact();
                    contact.FirstName = donation.supporter_first_name__c;
                    contact.LastName = donation.supporter_last_name__c;
                    contact.Email = donation.supporter_email__c;
                    contact.MailingCity = donation.supporter_address_city__c;
                    contact.MailingCountryCode = donation.supporter_address_country__c;
                    contact.MailingPostalCode = donation.supporter_address_postal_code__c;

                    if (donation.supporter_address_country__c == 'us' || donation.supporter_address_country__c == 'ca') {
                        contact.MailingStreet = donation.supporter_address_line1__c + ' ' + donation.supporter_address_line2__c;
                        contact.MailingStateCode = donation.supporter_address_region__c;
                    } else {
                        contact.MailingStreet = donation.supporter_address_line1__c + ' ' +
                                donation.supporter_address_line2__c + ' ' +
                                donation.supporter_address_region__c;
                    }
                    contactsToInsert.add(contact);

                    // Same user may donate multiple times, we cannot create multiple contacts
                    existingContactEmailSet.add(donation.supporter_email__c);
                    indexNumberDonationIdMap.put(index, donation.Id);
                    index++;
                } catch (Exception ex) {
                    donationIdErrorMessageMap.put(donation.Id, ex.getMessage());
                    donationIdFailedStepMap.put(donation.Id, FAILURE_CONTACT);
                }
            }
        }

        Database.SaveResult[] saveResultList = Database.insert(contactsToInsert, false);
        checkSaveResult(saveResultList, indexNumberDonationIdMap, FAILURE_CONTACT, donationIdFailedStepMap, donationIdErrorMessageMap, null, null);
        return contactsToInsert;
    }

    private static Map<String, Id> getCampaignNameItemIdMap(Set<String> campaignNameSet) {
        List<OrderApi__Item__c> items = [SELECT Id, Name FROM OrderApi__Item__c WHERE Name IN :campaignNameSet];

        Map<String, Id> campaignNameItemIdMap = new Map<String, Id>();
        for (OrderApi__Item__c item : items) {
            campaignNameItemIdMap.put(item.Name, item.Id);
        }
        return campaignNameItemIdMap;
    }

    private void generateSalesOrder(
            List<ISOC_Donation_Record__c> donations,
            Map<Id, Contact> donationIdContactMap,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap) {

        List<OrderApi__Sales_Order__c> salesOrders = new List<OrderApi__Sales_Order__c>();
        Map<Integer, Id> indexNumberDonationIdMap = new Map<Integer, Id>();

        Integer index = 0;
        for (ISOC_Donation_Record__c donation : donations) {
            try {
                if (donationIdErrorMessageMap.containsKey(donation.Id)) {
                    continue;
                }

                if (donationIdContactMap.containsKey(donation.Id)) {
                    Contact contact = donationIdContactMap.get(donation.Id);

                    OrderApi__Sales_Order__c salesOrder = new OrderApi__Sales_Order__c(
                            OrderApi__Contact__c = contact.Id,
                            OrderApi__Posting_Entity__c = 'Receipt',
                            OrderApi__Schedule_Type__c = 'Simple Receipt',
                            OrderApi__Entity__c = 'Contact',
                            OrderApi__Is_Closed__c = false,
                            OrderApi__Account__c = contact.AccountId
                    );
                    salesOrders.add(salesOrder);
                    indexNumberDonationIdMap.put(index, donation.Id);
                    index++;
                }
            } catch (Exception ex) {
                donationIdErrorMessageMap.put(donation.Id, ex.getMessage());
            }
        }

        Database.SaveResult[] saveResultList = Database.insert(salesOrders, false);
        checkSaveResult(saveResultList, indexNumberDonationIdMap, FAILURE_SALES_ORDER, donationIdFailedStepMap, donationIdErrorMessageMap, salesOrders, donationIdSalesOrderMap);
    }

    private void generateSalesOrderLines(
            List<ISOC_Donation_Record__c> donations,
            Map<Id, Contact> donationIdContactMap,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, OrderApi__Sales_Order_Line__c> donationIdSalesOrderLineMap,
            Map<String, Id> campaignNameItemIdMap,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap) {

        getBatchConfiguration();
        String defaultItemId = String.valueOf(batchConfiguration.Item_Id__c);

        Map<Integer, Id> indexNumberDonationIdMap = new Map<Integer, Id>();
        List<OrderApi__Sales_Order_Line__c> salesOrderLines = new List<OrderApi__Sales_Order_Line__c>();
        List<OrderApi__Sales_Order__c> salesOrdersToClose = new List<OrderApi__Sales_Order__c>();

        Integer index = 0;
        for (ISOC_Donation_Record__c donation : donations) {
            if (donationIdErrorMessageMap.containsKey(donation.Id)) {
                continue;
            }

            if (donationIdContactMap.containsKey(donation.Id) && donationIdSalesOrderMap.containsKey(donation.Id)) {
                Contact contact = donationIdContactMap.get(donation.Id);
                Id salesOrderId = donationIdSalesOrderMap.get(donation.Id).Id;

                String salesOrderLineItemId = defaultItemId;
                if (campaignNameItemIdMap.containsKey(donation.campaign_name__c)) {
                    salesOrderLineItemId = campaignNameItemIdMap.get(donation.campaign_name__c);
                }

                OrderApi__Sales_Order_Line__c salesOrderLine1 = new OrderApi__Sales_Order_Line__c(
                        OrderApi__Sales_Order__c = salesOrderId,
                        //OrderApi__Sales_Order__c = 'a1RU8000000XXXXMAI',
                        OrderApi__Contact__c = contact.Id,
                        OrderApi__Item__c = salesOrderLineItemId,
                        OrderApi__Account__c = contact.AccountId,
                        OrderApi__Quantity__c = 1,
                        OrderApi__Price_Override__c = true,
                        OrderApi__Total__c = donation.amount_in_default_currency__c,
                        OrderApi__Sale_Price__c = donation.amount_in_default_currency__c,
                        OrderApi__Amount_Paid__c = donation.amount_in_default_currency__c,
                        OrderApi__Balance_Due__c = 0
                );
                salesOrderLines.add(salesOrderLine1);
                indexNumberDonationIdMap.put(index, donation.Id);
                donationIdSalesOrderLineMap.put(donation.Id, salesOrderLine1);
                index++;
            }
        }

        Database.SaveResult[] saveResultList = Database.insert(salesOrderLines, false);
        checkSaveResult(saveResultList, indexNumberDonationIdMap, FAILURE_SALES_ORDER_LINE, donationIdFailedStepMap, donationIdErrorMessageMap, null, null);

        Database.SaveResult[] updateResultList = Database.update(salesOrderLines, false);
        checkSaveResult(updateResultList, indexNumberDonationIdMap, FAILURE_SALES_ORDER_LINE, donationIdFailedStepMap, donationIdErrorMessageMap, null, null);
    }

    private static void generateReceipt(List<ISOC_Donation_Record__c> donations,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, OrderApi__Receipt__c> donationIdReceiptMap,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap) {
        Map<Integer, Id> indexNumberDonationIdMap = new Map<Integer, Id>();

        Integer index = 0;
        for (ISOC_Donation_Record__c donation : donations) {
            if (donationIdErrorMessageMap.containsKey(donation.Id) || !donationIdSalesOrderMap.containsKey(donation.Id)) {
                continue;
            }

            OrderApi__Sales_Order__c salesOrder = donationIdSalesOrderMap.get(donation.Id);

            // Create receipt from sales order first
            OrderApi__Receipt__c receiptToInsert = new OrderApi__Receipt__c();
            receiptToInsert.OrderApi__Sales_Order__c = salesOrder.Id;
            //receiptToInsert.OrderApi__Sales_Order__c = 'a1RU8000000XXXXMAI';
            receiptToInsert.OrderApi__Contact__c = salesOrder.OrderApi__Contact__c;
            receiptToInsert.OrderApi__Account__c = salesOrder.OrderApi__Account__c;
            if (salesOrder.OrderApi__Balance_Due__c != null) {
                receiptToInsert.OrderApi__Total__c = salesOrder.OrderApi__Balance_Due__c;
            } else {
                receiptToInsert.OrderApi__Total__c = salesOrder.OrderApi__Total__c;
            }
            receiptToInsert.OrderApi__Entity__c = salesOrder.OrderApi__Entity__c;
            receiptToInsert.OrderApi__Billing_Street__c = salesOrder.OrderApi__Billing_Street__c;
            receiptToInsert.OrderApi__Billing_City__c = salesOrder.OrderApi__Billing_City__c;
            receiptToInsert.OrderApi__Billing_State__c = salesOrder.OrderApi__Billing_State__c;
            receiptToInsert.OrderApi__Billing_Country__c = salesOrder.OrderApi__Billing_Country__c;
            receiptToInsert.OrderApi__Billing_Postal_Code__c = salesOrder.OrderApi__Billing_Postal_Code__c;
            receiptToInsert.OrderApi__Shipping_Street__c = salesOrder.OrderApi__Shipping_Street__c;
            receiptToInsert.OrderApi__Shipping_City__c = salesOrder.OrderApi__Shipping_City__c;
            receiptToInsert.OrderApi__Shipping_State__c = salesOrder.OrderApi__Shipping_State__c;
            receiptToInsert.OrderApi__Shipping_Country__c = salesOrder.OrderApi__Shipping_Country__c;
            receiptToInsert.OrderApi__Shipping_Postal_Code__c = salesOrder.OrderApi__Shipping_Postal_Code__c;
            receiptToInsert.OrderApi__Business_Group__c = salesOrder.OrderApi__Business_Group__c;
            receiptToInsert.OrderApi__Type__c = CASH_RECEIPT;

            if (!String.isBlank(donation.credit_card_last4__c)) {
                receiptToInsert.OrderApi__Reference_Number__c =
                        CREDIT_CARD + ' '
                                + donation.credit_card_last4__c + ' '
                                + donation.supporter_first_name__c + ' '
                                + donation.supporter_last_name__c;
                receiptToInsert.OrderApi__Payment_Type__c = CREDIT_CARD;
            }

            donationIdReceiptMap.put(donation.Id, receiptToInsert);
            indexNumberDonationIdMap.put(index, donation.Id);
            index++;
        }

        List<OrderApi__Receipt__c> receiptsToCreate = donationIdReceiptMap.values();
        List<Database.SaveResult> saveResultList = Database.insert(receiptsToCreate, false);
        checkSaveResult(saveResultList, indexNumberDonationIdMap, FAILURE_RECEIPT, donationIdFailedStepMap, donationIdErrorMessageMap, null, null);
    }
    private static void generateReceiptLines(
            Map<Id, OrderApi__Receipt__c> donationIdReceiptMap,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, OrderApi__Sales_Order_Line__c> donationIdSalesOrderLineMap,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap) {

        List<OrderApi__Receipt_Line__c> receiptLines = new List<OrderApi__Receipt_Line__c>();
        Map<Integer, Id> indexNumberDonationIdMap = new Map<Integer, Id>();

        Integer index = 0;
        for (Id donationId : donationIdReceiptMap.keySet()) {
            if (donationIdErrorMessageMap.containsKey(donationId)) {
                continue;
            }
            // now create a receipt line for each sales order line
            OrderApi__Sales_Order__c salesOrder = donationIdSalesOrderMap.get(donationId);
            OrderApi__Receipt__c receipt = donationIdReceiptMap.get(donationId);
            OrderApi__Sales_Order_Line__c salesOrderLine = donationIdSalesOrderLineMap.get(donationId);
            Decimal totalPrice = 0;

            // Create RL with SOL
            OrderApi__Receipt_Line__c receiptLineToInsert = new OrderApi__Receipt_Line__c();
            receiptLineToInsert.OrderApi__Sales_Order_Line__c = salesOrderLine.Id;
            receiptLineToInsert.OrderApi__Sales_Order__c = salesOrderLine.OrderApi__Sales_Order__r.Id;
            receiptLineToInsert.OrderApi__GL_Account__c = salesOrderLine.OrderApi__GL_Account__c;

            // In a case of invoice type sales order created after Spring2020 release (Support of leftover partial payment on invoice/salesorder)
            if (salesOrder.OrderApi__Posting_Entity__c == 'Invoice') {
                receiptLineToInsert.OrderApi__GL_Account__c = salesOrderLine.OrderApi__AR_Account__c;

                if (salesOrderLine.OrderApi__Balance_Due__c < salesOrderLine.OrderApi__Sale_Price__c) {
                    receiptLineToInsert.OrderApi__Price_Override__c = true;
                } else {
                    receiptLineToInsert.OrderApi__Price_Override__c = salesOrderLine.OrderApi__Price_Override__c;
                }
                if (salesOrderLine.OrderApi__Balance_Due__c != null) {
                    receiptLineToInsert.OrderApi__Sale_Price__c = salesOrderLine.OrderApi__Balance_Due__c;
                }
            } else {
                // For receipt type sales order payment would be one time only.
                receiptLineToInsert.OrderApi__Sale_Price__c = salesOrderLine.OrderApi__Sale_Price__c;
                receiptLineToInsert.OrderApi__Price_Override__c = salesOrderLine.OrderApi__Price_Override__c;
            }
            receiptLineToInsert.OrderApi__Quantity__c = salesOrderLine.OrderApi__Quantity__c;
            receiptLineToInsert.OrderApi__Item__c = salesOrderLine.OrderApi__Item__c;
            receiptLineToInsert.OrderApi__Price_Rule__c = salesOrderLine.OrderApi__Price_Rule__c;
            receiptLineToInsert.OrderApi__Subscription_Plan__c = salesOrderLine.OrderApi__Subscription_Plan__c;
            receiptLineToInsert.OrderApi__Activation_Date__c = salesOrderLine.OrderApi__Activation_Date__c;
            receiptLineToInsert.OrderApi__End_Date__c = salesOrderLine.OrderApi__End_Date__c;
            receiptLineToInsert.OrderApi__Subscription__c = salesOrderLine.OrderApi__Subscription__c;
            receiptLineToInsert.OrderApi__Is_Renewal__c = salesOrderLine.OrderApi__Is_Renewal__c;
            receiptLineToInsert.OrderApi__Business_Group__c = salesOrderLine.OrderApi__Business_Group__c;
            receiptLineToInsert.OrderApi__Is_Tax__c = salesOrderLine.OrderApi__Is_Tax__c;
            receiptLineToInsert.OrderApi__Tax_Override__c = salesOrderLine.OrderApi__Tax_Override__c;
            receiptLineToInsert.OrderApi__Tax_Percent__c = salesOrderLine.OrderApi__Tax_Percent__c;
            receiptLineToInsert.OrderApi__Receipt__c = receipt.Id;
            totalPrice += receiptLineToInsert.OrderApi__Sale_Price__c;

            receiptLines.add(receiptLineToInsert);
            indexNumberDonationIdMap.put(index, donationId);
            index++;
        }
        Database.SaveResult[] saveResultList = Database.insert(receiptLines, false);
        checkSaveResult(saveResultList, indexNumberDonationIdMap, FAILURE_RECEIPT_LINE, donationIdFailedStepMap, donationIdErrorMessageMap, null, null);
    }

    private static void updateSalesOrderPostedDateAndPostReceipt(
            Map<Id, OrderApi__Receipt__c> donationIdReceiptMap,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, String> donationIdErrorMessageMap) {

        List<OrderApi__Sales_Order__c> salesOrdersToUpdate = new List<OrderApi__Sales_Order__c>();
        List<OrderApi__Receipt__c> receiptsToUpdate = new List<OrderApi__Receipt__c>();

        for (Id donationId : donationIdReceiptMap.keySet()) {
            OrderApi__Receipt__c receipt = donationIdReceiptMap.get(donationId);
            OrderApi__Sales_Order__c salesOrder = donationIdSalesOrderMap.get(donationId);

            receipt.OrderApi__Is_Posted__c = true;
            //only change to posted date for Receipt type sales orders

            /*salesOrder.OrderApi__Posting_Status__c = 'Posted';
            salesOrder.OrderApi__Is_Closed__c = true;
            salesOrder.OrderApi__Status__c = 'Closed';
            salesOrder.OrderApi__Posted_Date__c = System.today();
            salesOrder.OrderApi__Paid_Date__c = System.today();
            if (salesOrder.OrderApi__Posting_Entity__c == 'Receipt') {
                salesOrder.OrderApi__Posted_Date__c = System.today();
            }
            salesOrdersToUpdate.add(salesOrder);*/

            receipt.OrderApi__Posted_Date__c = System.today();
            receipt.OrderApi__Date__c = System.today();
            receiptsToUpdate.add(receipt);
        }
        List<Database.SaveResult> results2 = Database.update(receiptsToUpdate, false);
    }

    private static void checkSaveResult(
            Database.SaveResult[] saveResultList,
            Map<Integer, Id> indexNumberDonationIdMap,
            String failureReason,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap,
            List<OrderApi__Sales_Order__c> salesOrderDML,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap) {

        // Iterate through each returned result
        Integer index = 0;
        for (Database.SaveResult sr : saveResultList) {
            Id donationId = indexNumberDonationIdMap.get(index);

            if (sr.isSuccess()) {
                if (salesOrderDML != null && salesOrderDML.size() > 0) {
                    donationIdSalesOrderMap.put(donationId, salesOrderDML.get(index));
                }
            } else {
                for (Database.Error err : sr.getErrors()) {
                    donationIdErrorMessageMap.put(donationId, err.getStatusCode() + ': ' + err.getMessage());
                    donationIdFailedStepMap.put(donationId, failureReason);
                }
            }
            index++;
        }
    }

    private void updateDonationRecord(
            List<ISOC_Donation_Record__c> donations,
            Map<Id, Contact> donationIdContactMap,
            Map<Id, String> donationIdFailedStepMap,
            Map<Id, String> donationIdErrorMessageMap,
            Map<Id, OrderApi__Sales_Order__c> donationIdSalesOrderMap,
            Map<Id, OrderApi__Receipt__c> donationIdReceiptMap) {

        List<Id> salesOrdersToDeleteSet = new List<Id>();
        List<Id> receiptsToDeleteSet = new List<Id>();
        for (ISOC_Donation_Record__c donation : donations) {
            Id contactId;
            Id salesOrderId;
            Id receiptId;
            String errorMessage = '';
            String status = STATUS_PROCESSED;
            String failedStep = '';

            if (donationIdContactMap.containsKey(donation.Id)) {
                contactId = donationIdContactMap.get(donation.Id).Id;
            }

            if (donationIdSalesOrderMap.containsKey(donation.Id)) {
                salesOrderId = donationIdSalesOrderMap.get(donation.Id).Id;
            }

            if (donationIdReceiptMap.containsKey(donation.Id)) {
                receiptId = donationIdReceiptMap.get(donation.Id).Id;
            }

            if (donationIdErrorMessageMap.containsKey(donation.Id)) {
                errorMessage = donationIdErrorMessageMap.get(donation.Id);
                status = STATUS_FAILED;
                failedStep = donationIdFailedStepMap.containsKey(donation.Id) ? donationIdFailedStepMap.get(donation.Id) : '';

                failedDonations.add('Id: ' + donation.Id +
                        ' Amount: ' + donation.amount_in_default_currency__c +
                        ' Currency: ' + donation.currency__c);

                if (!String.isEmpty(salesOrderId)) {
                    salesOrdersToDeleteSet.add(salesOrderId);
                    salesOrderId = null;
                }

                if (!String.isEmpty(receiptId)) {
                    receiptsToDeleteSet.add(receiptId);
                    receiptId = null;
                }
            }

            totalDonations++;

            donation.Process_Status__c = status;
            donation.Process_Failed_Step__c = failedStep;
            donation.Process_Error_Message__c = errorMessage;
            donation.Process_Contact__c = contactId;
            donation.Process_Sales_Order__c = salesOrderId;
            donation.Process_Receipt__c = receiptId;
        }
        update donations;

        Database.delete(receiptsToDeleteSet, true);
        Database.delete(salesOrdersToDeleteSet, true);
    }

    public void finish(Database.BatchableContext context) {
        postBatchProcessSendEmail();
    }

    public void execute(SchedulableContext context) {
        getBatchConfiguration();
        Integer batchSize = Integer.valueOf(batchConfiguration.Batch_Process_Size__c);
        if (batchSize <= 0 || batchSize > 100) {
            batchSize = 20;
        }
        Database.executeBatch(new ISOC_DonationProcessRecordBatch(), batchSize);
    }

    private void getBatchConfiguration() {
        if (batchConfiguration == null) {
            batchConfiguration = ISOC_Donation_Batch__mdt.getInstance('Default');
        }
    }

    public void postBatchProcessSendEmail() {
        getBatchConfiguration();
        String emails = batchConfiguration.Email_To_Addresses__c;
        List<String> emailToList = emails.split(',');

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

        String subject = 'Donation process completed';
        String messageBody = 'Donation process completed.\n\r' +
                'Total Donations: ' + totalDonations + '\n\r' +
                'Completed Donations: ' + (totalDonations - failedDonations.size()) + '\n\r' +
                'Failed Donations: ' + failedDonations.size() + '\n\r';

        for (String failedDonation : failedDonations) {
            messageBody += failedDonation + '\n\r';
        }

        email.setToAddresses(emailToList);
        email.setSubject(subject);
        email.setPlainTextBody(messageBody);

        Messaging.SendEmailResult[] results = Messaging.sendEmail(
                new Messaging.SingleEmailMessage[]{
                        email
                });
    }
}