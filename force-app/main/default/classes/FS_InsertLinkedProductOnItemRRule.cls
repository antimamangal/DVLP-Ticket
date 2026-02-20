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
@SuppressWarnings('PMD.ApexDoc,PMD.ApexCRUDViolation,PMD.AvoidGlobalModifier')
global without sharing class FS_InsertLinkedProductOnItemRRule extends Framework.Domain {

    public FS_InsertLinkedProductOnItemRRule(List<OrderApi__Item__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_InsertLinkedProductOnItemRRule(sObjectList);
        }
    }

    public override void beforeInsert() {
        createNewProductIfNeeded(records, null);
    }

    public override void beforeUpdate(Map<Id, SObject> existingRecords) {
        createNewProductIfNeeded(records, (Map<Id, OrderApi__Item__c>)existingRecords);
    }

    public override void afterUpdate(Map<Id, SObject> existingRecords) {
        Framework.Log.push(FS_InsertLinkedProductOnItemRRule.class.getName(), 'afterUpdate');
        updateProductIfNeeded(records, (Map<Id, OrderApi__Item__c>)existingRecords);
        Framework.Log.pop();
    }

    public static void updateProductIfNeeded(List<OrderApi__Item__c> items, Map<Id, OrderApi__Item__c> oldMap) {
        List<Product2> productsToUpsert = new List<Product2>();
        List<PricebookEntry> pricebookEntryForUpdate = new List<PricebookEntry>();
        List<String> prodIdsForQuery = new List<String>();
        Map<String, Decimal> newPriceMap = new Map<String,Decimal>();
        for (OrderApi__Item__c item : items) {
            if (oldMap.get(item.Id) != null && item.FS_Linked_Product__c != null) {
                if (oldMap.get(item.Id).Name != item.Name ||
                    oldMap.get(item.Id).OrderApi__Is_Active__c != item.OrderApi__Is_Active__c
                ) {
                    productsToUpsert.add(
                        new Product2(
                            Id = item.FS_Linked_Product__c,
                            Name = item.Name,
                            IsActive = item.OrderApi__Is_Active__c
                        )
                    );
                }

                if (oldMap.get(item.Id).OrderApi__Price__c != item.OrderApi__Price__c) {
                    prodIdsForQuery.add(item.FS_Linked_Product__c);
                    newPriceMap.put(item.FS_Linked_Product__c, item.OrderApi__Price__c);
                }
            }
        } 
        if (!prodIdsForQuery.isEmpty()) {
            List<PricebookEntry> pbeList = [SELECT Id, Product2Id FROM PricebookEntry WHERE Product2Id IN: prodIdsForQuery];
            for(PricebookEntry pbe : pbeList) {
                pbe.UnitPrice = newPriceMap.get(pbe.Product2Id);
            }
            update pbeList;
        }

        if (!productsToUpsert.isEmpty()) {
            upsert productsToUpsert;   
        }
    }

    public static void createNewProductIfNeeded(List<OrderApi__Item__c> items, Map<Id, OrderApi__Item__c> oldMap) {
        Map<Integer, Product2> insertProdMap = new Map<Integer, Product2>();
        Pricebook2 standardPricebook2 = getStandardPricebook();
        for (Integer i = 0; i < items.size(); i++) {
            if (items[i].FS_Sold_By_Sales_Team__c == true && (oldMap == null || (oldMap != null && oldMap.get(items[i].Id) != null && oldMap.get(items[i].Id).FS_Sold_By_Sales_Team__c == false && items[i].FS_Linked_Product__c == null))) {
                Product2 product2 = new Product2(
                    Name = items[i].Name,
                    Description = items[i].OrderApi__Line_Description__c,
                    IsActive = true
                );
                insertProdMap.put(i, product2);
            }
        }

        if (!insertProdMap.isEmpty()) {
            insert insertProdMap.values();
        }

        List<PricebookEntry> pricebookEntries = new List<PricebookEntry>();
        for (Integer i = 0; i < items.size(); i++) {
            if (insertProdMap.containsKey(i)) {
                items[i].FS_Linked_Product__c = insertProdMap.get(i).Id;
                PricebookEntry pEntry = new PricebookEntry(
                    UnitPrice = items[i].OrderApi__Price__c,
                    Pricebook2Id = standardPricebook2.Id,
                    Product2Id = insertProdMap.get(i).Id,
                    IsActive = true
                );
                pricebookEntries.add(pEntry);
            }
        }

        if (!pricebookEntries.isEmpty()) {
            insert pricebookEntries;
        }
    }

    private static Pricebook2 getStandardPricebook() {
        return Test.isRunningTest() ? new Pricebook2(Id = Test.getStandardPricebookId()) : [SELECT Id,Name FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
    }
}