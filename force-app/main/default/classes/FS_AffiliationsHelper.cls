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
 * @description This is the helper class for FS_AffiliationsContactRoutingRule, FS_AffiliationsAccountRoutingRule and FS_AffiliationsBatch batch job to have the common and reusable code
 */
@SuppressWarnings('PMD')
public without sharing class FS_AffiliationsHelper {
    public static final String ACTIVE_STRING = 'Active';
    public static final String PAST_STRING = 'Past';
    public static final String FUTURE_STRING = 'Future';
    public static final Date TODAY = System.today();

    public static final Id ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;

    //Static variable for custom metadata fields
    private static final String DEFAULT_RELATIONSHIP_STRING;
    public static final Integer BATCH_JOB_SIZE;
    private static Id bucketAccountId;
    private static Boolean useDefaultAccount = false;
    private static Boolean iSSupportPrimaryContact = false;
    private static Boolean iSSupportAffiliationCreation = false;

    public static Boolean isInsertAffFirstTime = true;
    public static Boolean isUpdateAffFirstTime = true;

    static {
        ACCOUNT_TO_CONTACT_RECORD_TYPE_ID = [SELECT Id, SobjectType, IsActive, DeveloperName FROM RecordType WHERE SobjectType = 'FS_Affiliation__c' AND DeveloperName = 'FS_Account_to_Contact' LIMIT 1].Id;

        List<FS_Affiliations_Accelerator_Settings__mdt> metadataSettings = [
                SELECT Id, FS_Batch_Size_for_Nightly_Job__c, FS_Bucket_Account_ID__c, FS_Use_Default_Account__c,
                        FS_Support_Affiliation_Creation__c, FS_Support_Primary_Contact__c, FS_Default_Relationship__c
                FROM FS_Affiliations_Accelerator_Settings__mdt
                LIMIT 1
        ]; //NOPMD
        if (metadataSettings != null && !metadataSettings.isEmpty()) {
            FS_Affiliations_Accelerator_Settings__mdt metadataSetting = metadataSettings[0];
            DEFAULT_RELATIONSHIP_STRING = metadataSetting.FS_Default_Relationship__c;
            useDefaultAccount = metadataSetting.FS_Use_Default_Account__c;
            bucketAccountId = metadataSetting.FS_Bucket_Account_ID__c;
            iSSupportPrimaryContact = metadataSetting.FS_Support_Primary_Contact__c;
            iSSupportAffiliationCreation = metadataSetting.FS_Support_Affiliation_Creation__c;
            try {
                BATCH_JOB_SIZE = Integer.valueOf(metadataSetting.FS_Batch_Size_for_Nightly_Job__c);
                if (BATCH_JOB_SIZE < 1 && BATCH_JOB_SIZE > 200) {
                    BATCH_JOB_SIZE = 50;
                }
            } catch (Exception e) {
                BATCH_JOB_SIZE = 50;
            }
        }
    }

    /*
    * @description This methods executes after inserting the affiliation record
    * If iSSupportPrimaryContact is TRUE:
    *   1.If FS_Is_Primary_Account__c then
    *       a) We are updating the Account field on the contact
    *       b) If Contact has an existing Primary Account affiliation then making FS_Is_Primary_Account__c to false and deactivating the affiliation,
    *           also cloning this affiliation as today as start date
    *   2.If FS_Is_Primary_Contact__c then
    *       a) We are updating the Primary Contact field on the Account
    *       b) If Contact has an existing Primary Contact affiliation then making FS_Is_Primary_Contact__c to false and deactivating the affiliation,
    *           also cloning this affiliation as today as start date
    *       c) Updating the Primary Contact feild to null on existing primary contact affiliation related Account
     */
    public static void updateContactAccountWhenAffiliationInserted(List<FS_Affiliation__c> records) {
        //If iSSupportPrimaryContact FALSE then we are not doing any operations after inserting the Affiliations
        if (isInsertAffFirstTime && iSSupportPrimaryContact) {
            isInsertAffFirstTime = false;
            Map<Id, Contact> contactsToBeUpdated = new Map<Id, Contact>();
            Map<Id, Account> accountsToBeUpdated = new Map<Id, Account>();
            Set<Id> conIds = new Set<Id>();
            Set<Id> accIds = new Set<Id>();
            Set<Id> newAffIds = new Set<Id>();

            List<FS_Affiliation__c> primaryContactTrueAffiliations = new List<FS_Affiliation__c>();
            List<FS_Affiliation__c> primaryAccountTrueAffiliations = new List<FS_Affiliation__c>();

            for (FS_Affiliation__c affiliation : records) {
                if (affiliation.FS_Status__c == ACTIVE_STRING && affiliation.RecordTypeId == ACCOUNT_TO_CONTACT_RECORD_TYPE_ID &&
                        affiliation.FS_Child_Contact__c != null && affiliation.FS_Parent_Account__c != null) {
                    newAffIds.add(affiliation.Id);
                    if (affiliation.FS_Is_Primary_Account__c) {
                        conIds.add(affiliation.FS_Child_Contact__c);
                        primaryAccountTrueAffiliations.add(affiliation);
                    }
                    if (affiliation.FS_Is_Primary_Contact__c) {
                        accIds.add(affiliation.FS_Parent_Account__c);
                        primaryContactTrueAffiliations.add(affiliation);
                    }
                }
            }

            Map<Id, Id> conIdOldAccIdMap = new Map<Id, Id>();//Map of Contact Id and existing Account Id
            Map<Id, Id> conIdNewAccIdMap = new Map<Id, Id>();//Map of Contact Id and new Account Id
            Map<Id, Id> accIdOldConIdMap = new Map<Id, Id>();//Map of Account Id and existing Primary Contact Id
            Map<Id, Id> accIdNewConIdMap = new Map<Id, Id>();//Map of Account Id and new Primary Contact Id
            Map<Id, FS_Affiliation__c> affiliationsToBeUpdated = new Map<Id, FS_Affiliation__c>();
            if (!primaryContactTrueAffiliations.isEmpty()) {
                getAccountsToUpdatedAndNewAndOldConMap(primaryContactTrueAffiliations, accIds, accountsToBeUpdated, accIdOldConIdMap, accIdNewConIdMap);
            }
            if (!primaryAccountTrueAffiliations.isEmpty()) {
                getContactsToUpdatedAndNewAndOldAccMap(primaryAccountTrueAffiliations, conIds, contactsToBeUpdated,
                        conIdOldAccIdMap, conIdNewAccIdMap, affiliationsToBeUpdated);
            }


            Map<String, FS_Affiliation__c> clonedAffiliationsToBeInsertedMap = new Map<String, FS_Affiliation__c>();
            getClonedAffiliationsToBeInsertedMap(getToBeUpdatedAffiliations(conIdOldAccIdMap, conIdNewAccIdMap,
                    accIdOldConIdMap, accIdNewConIdMap, affiliationsToBeUpdated,
                    newAffIds, accountsToBeUpdated, null, null,
                    null, null),
                    conIds,
                    accIds, clonedAffiliationsToBeInsertedMap);
            insert clonedAffiliationsToBeInsertedMap.values();
            update affiliationsToBeUpdated.values();
            update contactsToBeUpdated.values();
            update accountsToBeUpdated.values();
        }
    }

    private static void getContactsToUpdatedAndNewAndOldAccMap(List<FS_Affiliation__c> primaryAccountTrueAffiliations, Set<Id> conIds, Map<Id, Contact> contactsToBeUpdated,
            Map<Id, Id> conIdOldAccIdMap, Map<Id, Id> conIdNewAccIdMap, Map<Id, FS_Affiliation__c> affiliationsToBeUpdated) {
        Map<Id, Contact> contactsByIds = getContactsByIds(conIds);
        Map<FS_Affiliation__c, Id> affiliationAccIdMap = new Map<FS_Affiliation__c, Id>();
        for (FS_Affiliation__c affiliation : primaryAccountTrueAffiliations) {
            contactsToBeUpdated.put(affiliation.FS_Child_Contact__c, new Contact(Id = affiliation.FS_Child_Contact__c,
                    AccountId = affiliation.FS_Parent_Account__c));

            if (contactsByIds.get(affiliation.FS_Child_Contact__c) != null && contactsByIds.get(affiliation.FS_Child_Contact__c).AccountId != null
                    && affiliation.FS_Parent_Account__c != contactsByIds.get(affiliation.FS_Child_Contact__c).AccountId) {
                conIdOldAccIdMap.put(affiliation.FS_Child_Contact__c, contactsByIds.get(affiliation.FS_Child_Contact__c).AccountId);
            }
            if (affiliation.FS_Parent_Account__c != null) {
                conIdNewAccIdMap.put(affiliation.FS_Child_Contact__c, affiliation.FS_Parent_Account__c);

                if (!affiliation.FS_Is_Primary_Contact__c) {
                    affiliationAccIdMap.put(affiliation, affiliation.FS_Parent_Account__c);
                }
            }
            if (!affiliation.FS_Is_Default__c && contactsByIds.get(affiliation.FS_Child_Contact__c) != null &&
                    (contactsByIds.get(affiliation.FS_Child_Contact__c).Affiliations1__r == null ||
                            contactsByIds.get(affiliation.FS_Child_Contact__c).Affiliations1__r.size() == 0)) {
                if (affiliationsToBeUpdated != null) {
                    affiliationsToBeUpdated.put(affiliation.Id, new FS_Affiliation__c(Id = affiliation.Id, FS_Is_Default__c = true));
                } else {
                    affiliation.FS_Is_Default__c = true;
                }

            }
        }
        if (!affiliationAccIdMap.isEmpty()) {
            Set<Id> accIds = new Set<Id>();
            accIds.addAll(affiliationAccIdMap.values());
            Map<Id, Account> accountsByIds = getAccountsByIds(accIds);
            for (FS_Affiliation__c affiliation : affiliationAccIdMap.keySet()) {
                if (accountsByIds.get(affiliation.FS_Parent_Account__c) != null && accountsByIds.get(affiliation.FS_Parent_Account__c).OrderApi__Primary_Contact__c == null) {
                    if (affiliationsToBeUpdated != null) {
                        updatePrimaryContactFieldOnAffiliation(affiliationsToBeUpdated, affiliation);
                    } else {
                        affiliation.FS_Is_Primary_Contact__c = true;
                    }
                }
            }
        }
    }

    private static void getAccountsToUpdatedAndNewAndOldConMap(List<FS_Affiliation__c> primaryContactTrueAffiliations, Set<Id> accIds, Map<Id, Account> accountsToBeUpdated,
            Map<Id, Id> accIdOldConIdMap, Map<Id, Id> accIdNewConIdMap) {
        Map<Id, Account> accountsByIds = getAccountsByIds(accIds);
        for (FS_Affiliation__c affiliation : primaryContactTrueAffiliations) {
            accountsToBeUpdated.put(affiliation.FS_Parent_Account__c, new Account(Id = affiliation.FS_Parent_Account__c,
                    OrderApi__Primary_Contact__c = affiliation.FS_Child_Contact__c));

            if (accountsByIds.get(affiliation.FS_Parent_Account__c) != null && accountsByIds.get(affiliation.FS_Parent_Account__c).OrderApi__Primary_Contact__c != null
                    && affiliation.FS_Child_Contact__c != accountsByIds.get(affiliation.FS_Parent_Account__c).OrderApi__Primary_Contact__c) {
                accIdOldConIdMap.put(affiliation.FS_Parent_Account__c, accountsByIds.get(affiliation.FS_Parent_Account__c).OrderApi__Primary_Contact__c);
            }
            if (affiliation.FS_Child_Contact__c != null) {
                accIdNewConIdMap.put(affiliation.FS_Parent_Account__c, affiliation.FS_Child_Contact__c);
            }
        }
    }

    private static void getClonedAffiliationsToBeInsertedMap(List<FS_Affiliation__c> affiliationsToBeCloned,
            Set<Id> conIds, Set<Id> accIds, Map<String, FS_Affiliation__c> affiliationsToBeInsertedMap) {
        if (affiliationsToBeCloned != null && !affiliationsToBeCloned.isEmpty()) {
            for (FS_Affiliation__c clonedAffiliation : affiliationsToBeCloned) {
                if (affiliationsToBeInsertedMap.get('' + clonedAffiliation.FS_Child_Contact__c + clonedAffiliation.FS_Parent_Account__c) == null) {
                    clonedAffiliation.FS_Start_Date__c = System.today();
                    clonedAffiliation.FS_Status__c = 'Active';
                    if (clonedAffiliation.FS_Is_Primary_Contact__c && accIds != null &&
                            accIds.contains(clonedAffiliation.FS_Parent_Account__c)) {
                        clonedAffiliation.FS_Is_Primary_Contact__c = false;
                    }
                    if (clonedAffiliation.FS_Is_Primary_Account__c && conIds != null &&
                            conIds.contains(clonedAffiliation.FS_Child_Contact__c)) {
                        clonedAffiliation.FS_Is_Primary_Account__c = false;
                    }
                    affiliationsToBeInsertedMap.put('' + clonedAffiliation.FS_Child_Contact__c + clonedAffiliation.FS_Parent_Account__c, clonedAffiliation);
                }
            }
        }
    }

    /*
    * This methods executes after updating the primary contact field on account
    * If iSSupportAffiliationCreation is TRUE:
    *   1. Creating the new affiliation and making FS_Is_Primary_Contact__c as true
    *   2. If Account has an existing Primary Contact affiliation then making FS_Is_Primary_Contact__c to false and deactivating the affiliation,
    *       also cloning this affiliation as today as start date
    *   3. If there is no default affiliation for the contact and useDefaultAccount is true then we are making the newly creating affiliation in point 1 as FS_Is_Default__c = true
    *       and FS_Is_Primary_Contact__c to false and this will be the first and default affiliation for the Contact
     */
    public static void updateOrInsertAffiliationWhenAccountUpdated(List<Account> records, Map<Id, SObject> oldRecords) {
        //If iSSupportAffiliationCreation FALSE then we are not doing any operations after updating the primary contact on Account
        if (isInsertAffFirstTime && iSSupportAffiliationCreation && isUpdateAffFirstTime) {
            isInsertAffFirstTime = false;
            isUpdateAffFirstTime = false;

            Map<Id, Id> accIdOldConIdMap = new Map<Id, Id>();//Map of Account Id and existing Contact Id
            Map<Id, Id> accIdNewConIdMap = new Map<Id, Id>();//Map of Account Id and existing Contact Id
            for (Account acc : records) {
                Account oldAccount = (Account) oldRecords.get(acc.Id);
                if (oldAccount != null && acc.OrderApi__Primary_Contact__c != oldAccount.OrderApi__Primary_Contact__c) {
                    if (oldAccount.OrderApi__Primary_Contact__c != null) {
                        accIdOldConIdMap.put(acc.Id, oldAccount.OrderApi__Primary_Contact__c);
                    }
                    if (acc.OrderApi__Primary_Contact__c != null) {
                        accIdNewConIdMap.put(acc.Id, acc.OrderApi__Primary_Contact__c);
                    }
                }
            }

            Map<Id, FS_Affiliation__c> affiliationsToBeUpdated = new Map<Id, FS_Affiliation__c>();
            Set<Id> conIds = new Set<Id>();
            conIds.addAll(accIdNewConIdMap.values());
            Map<Id, Contact> newContactsByIds = getContactsByIds(conIds);
            Set<Id> conIdsToSearchForPrimaryAccAffs = new Set<Id>();
            for (Id accId : accIdNewConIdMap.keySet()) {
                Contact contactRecord = newContactsByIds.get(accIdNewConIdMap.get(accId));
                if (contactRecord != null && accId == contactRecord.AccountId) {
                    conIdsToSearchForPrimaryAccAffs.add(contactRecord.Id);
                }
            }

            Set<Id> idsToBeUncheckedIsPrimaryAccount = new Set<Id>();
            idsToBeUncheckedIsPrimaryAccount.addAll(accIdNewConIdMap.values());
            Set<Id> ignoreIds = new Set<Id>();
            Set<Id> contactsHasExistingDefaultAffiliation = new Set<Id>();
            Map<String, FS_Affiliation__c> affiliationsToBeInserted = new Map<String, FS_Affiliation__c>();

            List<FS_Affiliation__c> affiliationsToBeCloned = getToBeUpdatedAffiliations(null, null,
                    accIdOldConIdMap, accIdNewConIdMap, affiliationsToBeUpdated,
                    null, null, contactsHasExistingDefaultAffiliation, ignoreIds,
                    conIdsToSearchForPrimaryAccAffs, null);
            for (Id accId : accIdNewConIdMap.keySet()) {
                Id conId = accIdNewConIdMap.get(accId);
                if (affiliationsToBeInserted.get('' + conId + accId) == null && !ignoreIds.contains(accId)) {
                    FS_Affiliation__c affiliation = getNewAffiliation(conId, accId, true, conIdsToSearchForPrimaryAccAffs.contains(conId));
                    //If there is no default affiliation for the contact and useDefaultAccount is true then we are making this affiliation as default
                    if (!contactsHasExistingDefaultAffiliation.contains(conId) && useDefaultAccount) {
                        affiliation.FS_Is_Default__c = true;
                    }
                    affiliationsToBeInserted.put('' + conId + accId, affiliation);
                }
            }

            getClonedAffiliationsToBeInsertedMap(affiliationsToBeCloned, idsToBeUncheckedIsPrimaryAccount, accIdNewConIdMap.keySet(), affiliationsToBeInserted);

            update affiliationsToBeUpdated.values();
            insert affiliationsToBeInserted.values();
        }
    }

    /*
    * This methods executes after updating the Account field on Contact
    * If iSSupportAffiliationCreation is TRUE:
    *   1. Creating the new affiliation and making FS_Is_Primary_Account__c as true
    *   2. If Contact has an existing Primary Account affiliation then making FS_Is_Primary_Account__c to false and deactivating the affiliation,
    *       also cloning this affiliation as today as start date
    *   3. If there is no default affiliation for the contact and useDefaultAccount is true then we are making the newly creating affiliation in point 1 as FS_Is_Default__c = true
    *       and FS_Is_Primary_Account__c to false and this will be the first and default affiliation for the Contact
     */
    public static void updateOrInsertAffiliationWhenContactUpdated(List<Contact> records, Map<Id, SObject> oldRecords) {
        //If iSSupportAffiliationCreation FALSE then we are not doing any operations after updating the Account on Contact
        if (isInsertAffFirstTime && iSSupportAffiliationCreation && isUpdateAffFirstTime) {
            isInsertAffFirstTime = false;
            isUpdateAffFirstTime = false;

            Map<Id, Id> conIdOldAccIdMap = new Map<Id, Id>();//Map of Contact Id and existing Account Id
            Map<Id, Id> conIdNewAccIdMap = new Map<Id, Id>();//Map of Contact Id and new Account Id
            for (Contact con : records) {
                Contact oldContact = (Contact) oldRecords.get(con.Id);
                if (con.AccountId != oldContact.AccountId) {
                    if (oldContact.AccountId != null && oldContact.AccountId != bucketAccountId) {
                        conIdOldAccIdMap.put(con.Id, oldContact.AccountId);
                    }

                    if (con.AccountId != null && con.AccountId != bucketAccountId) {
                        conIdNewAccIdMap.put(con.Id, con.AccountId);
                    }
                }
            }
            Map<Id, FS_Affiliation__c> affiliationsToBeUpdated = new Map<Id, FS_Affiliation__c>();
            //Map<String, FS_Affiliation__c> affiliationsToBeInserted = new Map<String, FS_Affiliation__c>();

            Set<Id> accIds = new Set<Id>();
            accIds.addAll(conIdNewAccIdMap.values());
            Map<Id, Account> newAccountsByIds = getAccountsByIds(accIds);
            Set<Id> accIdsToSearchForPrimaryConAffs = new Set<Id>();
            for (Id conId : conIdNewAccIdMap.keySet()) {
                Account accRecord = newAccountsByIds.get(conIdNewAccIdMap.get(conId));
                if (accRecord != null && (conId == accRecord.OrderApi__Primary_Contact__c || accRecord.OrderApi__Primary_Contact__c == null)) {
                    accIdsToSearchForPrimaryConAffs.add(accRecord.Id);
                }
            }

            Set<Id> contactsHasExistingDefaultAffiliation = new Set<Id>();
            Set<Id> ignoreIds = new Set<Id>();
            Map<String, FS_Affiliation__c> affiliationsToBeInserted = new Map<String, FS_Affiliation__c>();

            List<FS_Affiliation__c> affiliationsToBeCloned = getToBeUpdatedAffiliations(conIdOldAccIdMap, conIdNewAccIdMap, null, null, affiliationsToBeUpdated, null, null, contactsHasExistingDefaultAffiliation,
                    ignoreIds, null, accIdsToSearchForPrimaryConAffs);
            for (Id conId : conIdNewAccIdMap.keySet()) {
                Id accId = conIdNewAccIdMap.get(conId);
                if (affiliationsToBeInserted.get('' + conId + accId) == null && !ignoreIds.contains(conId)) {
                    FS_Affiliation__c affiliation = getNewAffiliation(conId, accId, accIdsToSearchForPrimaryConAffs.contains(accId), true);
                    //If there is no default affiliation for the contact and useDefaultAccount is true then we are making this affiliation as default
                    if (!contactsHasExistingDefaultAffiliation.contains(conId) && useDefaultAccount) {
                        affiliation.FS_Is_Default__c = true;
                    }
                    affiliationsToBeInserted.put('' + conId + accId, affiliation);
                }
            }

            getClonedAffiliationsToBeInsertedMap(affiliationsToBeCloned, conIdNewAccIdMap.keySet(), null, affiliationsToBeInserted);
            update affiliationsToBeUpdated.values();
            insert affiliationsToBeInserted.values();
        }
    }

    /*
    * This methods executes after inserting the Contact and if Account Id is not null
    * If iSSupportAffiliationCreation is TRUE and useDefaultAccount is TRUE:
    *   Creating the new affiliation and making FS_Is_Default__c as true
     */
    public static void createInitialAffiliation(Map<Id, Id> conIdAccIdMap) {
        //If iSSupportAffiliationCreation FALSE then we are not doing any operations after inserting the Contact
        if (isInsertAffFirstTime && iSSupportAffiliationCreation) {
            Set<Id> accIds = new Set<Id>();
            accIds.addAll(conIdAccIdMap.values());
            Map<Id, Account> accountsByIds = getAccountsByIds(accIds);
            List<FS_Affiliation__c> affiliationsToBeInserted = new List<FS_Affiliation__c>();
            for (Id conId : conIdAccIdMap.keySet()) {
                Id accId = conIdAccIdMap.get(conId);
                FS_Affiliation__c affiliation = getNewAffiliation(conId, accId,
                        accountsByIds.get(accId) != null && accountsByIds.get(accId).OrderApi__Primary_Contact__c == conId, true);
                affiliation.FS_Is_Default__c = true;
                affiliationsToBeInserted.add(affiliation);
            }
            insert affiliationsToBeInserted; //NOPMD
        }
    }

    /*
    * This methods executes before updating the Affiliation and If iSSupportAffiliationCreation is TRUE
    * Condition 1:If any one of the following conditions met then Updating the Primary Contact field as Null on Account
    *   1)if FS_End_Date__c <= Today AND FS_Is_Primary_Contact__c is TRUE
    *   2)if Affiliation is Active(affiliation.FS_End_Date__c == null OR affiliation.FS_End_Date__c > System.today())
    *       AND FS_Is_Primary_Contact__c is updated from TRUE to FALSE
    *
    * Condition 2:If any one of the following conditions met then
    *   a) If useDefaultAccount is FALSE and bucketAccountId is not null then we are updating Account Id field with bucketAccountId on contact
    *   b) If useDefaultAccount is TRUE
    *       i) If contact has existing default affiliation then we are updating the Account Id field with Parent Account value of the affiliation on contact
    *       ii)If contact has no existing default affiliation and bucketAccountId is not null then we are updating Account Id field with bucketAccountId on contact
    *
    *   1)if FS_End_Date__c <= Today AND FS_Is_Primary_Account__c is TRUE
    *   2)if Affiliation is Active(affiliation.FS_End_Date__c == null OR affiliation.FS_End_Date__c > System.today())
    *       AND FS_Is_Primary_Account__c is updated from TRUE to FALSE
    *
    * Condition 3:if Affiliation is Active(affiliation.FS_End_Date__c == null OR affiliation.FS_End_Date__c > System.today())
    *   AND FS_Is_Primary_Contact__c is updated from FALSE to TRUE then
    *   a) We are updating the Account field on the contact
    *   b) If Contact has an existing Primary Account affiliation then making FS_Is_Primary_Account__c to false and deactivating the affiliation,
    *       also cloning this affiliation as today as start date
    *
    * Condition 4:if Affiliation is Active(affiliation.FS_End_Date__c == null OR affiliation.FS_End_Date__c > System.today())
    *       AND FS_Is_Primary_Account__c is updated from FALSE to TRUE
    *   a) We are updating the Primary Contact field on the Account
    *   b) If Contact has an existing Primary Contact affiliation then making FS_Is_Primary_Contact__c to false and deactivating the affiliation,
    *       also cloning this affiliation as today as start date
    *   c) Updating the Primary Contact feild to null on existing primary contact affiliation related Account
    *
     */
    public static void updateContactOrAccountWhenAffiliationUpdated(List<FS_Affiliation__c> records, Map<Id, SObject> oldRecords) {
        if (isUpdateAffFirstTime && iSSupportPrimaryContact) {
            isUpdateAffFirstTime = false;

            Map<Id, Contact> contactsToBeUpdated = new Map<Id, Contact>();
            Map<Id, Account> accountsToBeUpdated = new Map<Id, Account>();
            Set<Id> conIdsToUseDefaultAcc = new Set<Id>();

            Set<Id> conIds = new Set<Id>();
            Set<Id> accIds = new Set<Id>();
            Set<Id> updatedAffIds = new Set<Id>();

            List<FS_Affiliation__c> primaryContactTrueAffiliations = new List<FS_Affiliation__c>();
            List<FS_Affiliation__c> primaryAccountTrueAffiliations = new List<FS_Affiliation__c>();

            Map<Id, Id> conIdsToSearchForPrimaryAccAffs = new Map<Id, Id>();
            Map<Id, Id> accIdsToSearchForPrimaryConAffs = new Map<Id, Id>();


            for (FS_Affiliation__c affiliation : records) {
                if (affiliation.RecordTypeId == ACCOUNT_TO_CONTACT_RECORD_TYPE_ID) {
                    FS_Affiliation__c oldAffiliation = null;
                    if (oldRecords != null) {
                        oldAffiliation = (FS_Affiliation__c) oldRecords.get(affiliation.Id);
                    }

                    //Condition 1
                    if (affiliation.FS_Parent_Account__c != null) {
                        if ((affiliation.FS_Status__c == PAST_STRING || affiliation.FS_Status__c == FUTURE_STRING)
                                && affiliation.FS_Is_Primary_Contact__c && (oldAffiliation == null || affiliation.FS_Is_Primary_Contact__c == oldAffiliation.FS_Is_Primary_Contact__c)
                                ) {
                            accIdsToSearchForPrimaryConAffs.put(affiliation.FS_Parent_Account__c, affiliation.Id);
                        }

                        if (affiliation.FS_Status__c == ACTIVE_STRING
                                && !affiliation.FS_Is_Primary_Contact__c && (oldAffiliation == null || affiliation.FS_Is_Primary_Contact__c != oldAffiliation.FS_Is_Primary_Contact__c)
                                ) {
                            accountsToBeUpdated.put(affiliation.FS_Parent_Account__c, new Account(Id = affiliation.FS_Parent_Account__c,
                                    OrderApi__Primary_Contact__c = null));
                        }
                    }

                    //Condition 2
                    if (affiliation.FS_Child_Contact__c != null) {
                        if ((affiliation.FS_Status__c == PAST_STRING || affiliation.FS_Status__c == FUTURE_STRING)
                                && affiliation.FS_Is_Primary_Account__c && (oldAffiliation == null || affiliation.FS_Is_Primary_Account__c == oldAffiliation.FS_Is_Primary_Account__c)
                                ) {
                            conIdsToSearchForPrimaryAccAffs.put(affiliation.FS_Child_Contact__c, affiliation.Id);
                        }

                        if (affiliation.FS_Status__c == ACTIVE_STRING
                                && !affiliation.FS_Is_Primary_Account__c && (oldAffiliation == null || affiliation.FS_Is_Primary_Account__c != oldAffiliation.FS_Is_Primary_Account__c)
                                ) {
                            //If useDefaultAccount is FALSE and bucketAccountId is not null then we are updating Account Id field with bucketAccountId on contact
                            if (!useDefaultAccount && bucketAccountId != null) {
                                contactsToBeUpdated.put(affiliation.FS_Child_Contact__c, new Contact(Id = affiliation.FS_Child_Contact__c,
                                        AccountId = bucketAccountId));
                            } else if (useDefaultAccount) {
                                conIdsToUseDefaultAcc.add(affiliation.FS_Child_Contact__c);
                            }
                        }
                    }

                    //Condition 3
                    if (affiliation.FS_Status__c == ACTIVE_STRING && affiliation.FS_Is_Primary_Contact__c
                            && (oldAffiliation != null
                            && (affiliation.FS_Is_Primary_Contact__c != oldAffiliation.FS_Is_Primary_Contact__c
                            || affiliation.FS_Start_Date__c != oldAffiliation.FS_Start_Date__c
                            || affiliation.FS_End_Date__c != oldAffiliation.FS_End_Date__c
                    )
                    )
                            ) {
                        updatedAffIds.add(affiliation.Id);
                        accIds.add(affiliation.FS_Parent_Account__c);
                        primaryContactTrueAffiliations.add(affiliation);
                    }

                    //Condition 4
                    if (affiliation.FS_Status__c == ACTIVE_STRING && affiliation.FS_Is_Primary_Account__c
                            && (oldAffiliation != null
                            && (affiliation.FS_Is_Primary_Account__c != oldAffiliation.FS_Is_Primary_Account__c
                            || affiliation.FS_Start_Date__c != oldAffiliation.FS_Start_Date__c
                            || affiliation.FS_End_Date__c != oldAffiliation.FS_End_Date__c
                    )
                    )
                            ) {
                        updatedAffIds.add(affiliation.Id);
                        conIds.add(affiliation.FS_Child_Contact__c);
                        primaryAccountTrueAffiliations.add(affiliation);
                    }
                }

            }

            if (!conIdsToSearchForPrimaryAccAffs.isEmpty() || !accIdsToSearchForPrimaryConAffs.isEmpty()) {
                Map<Id, List<Id>> conIdPrimaryAccAffIdMap = new Map<Id, List<Id>>();
                Map<Id, List<Id>> accIdPrimaryConAffIdMap = new Map<Id, List<Id>>();

                for (FS_Affiliation__c affiliation : getAffiliations(conIdsToSearchForPrimaryAccAffs.keySet(), accIdsToSearchForPrimaryConAffs.keySet())) {
                    if (affiliation.FS_Is_Primary_Account__c) {
                        if (conIdPrimaryAccAffIdMap.containsKey(affiliation.FS_Child_Contact__c)) {
                            conIdPrimaryAccAffIdMap.get(affiliation.FS_Child_Contact__c).add(affiliation.Id);
                        } else {
                            conIdPrimaryAccAffIdMap.put(affiliation.FS_Child_Contact__c, new List<Id>{
                                    affiliation.Id
                            });
                        }
                    }
                    if (affiliation.FS_Is_Primary_Contact__c) {
                        if (accIdPrimaryConAffIdMap.containsKey(affiliation.FS_Parent_Account__c)) {
                            accIdPrimaryConAffIdMap.get(affiliation.FS_Parent_Account__c).add(affiliation.Id);
                        } else {
                            accIdPrimaryConAffIdMap.put(affiliation.FS_Parent_Account__c, new List<Id>{
                                    affiliation.Id
                            });
                        }
                    }
                }
                for (Id conId : conIdsToSearchForPrimaryAccAffs.keySet()) {
                    if (conIdPrimaryAccAffIdMap.get(conId) != null && conIdPrimaryAccAffIdMap.get(conId).size() == 1
                            && conIdsToSearchForPrimaryAccAffs.get(conId) == conIdPrimaryAccAffIdMap.get(conId)[0]) {
                        //If useDefaultAccount is FALSE and bucketAccountId is not null then we are updating Account Id field with bucketAccountId on contact
                        if (!useDefaultAccount && bucketAccountId != null) {
                            contactsToBeUpdated.put(conId, new Contact(Id = conId, AccountId = bucketAccountId));
                        } else if (useDefaultAccount) {
                            conIdsToUseDefaultAcc.add(conId);
                        }
                    }
                }
                for (Id accId : accIdsToSearchForPrimaryConAffs.keySet()) {
                    if (accIdPrimaryConAffIdMap.get(accId) != null && accIdPrimaryConAffIdMap.get(accId).size() == 1 &&
                            accIdsToSearchForPrimaryConAffs.get(accId) == accIdPrimaryConAffIdMap.get(accId)[0]) {
                        accountsToBeUpdated.put(accId, new Account(Id = accId, OrderApi__Primary_Contact__c = null));
                    }
                }
            }

            Map<Id, Id> conIdOldAccIdMap = new Map<Id, Id>();//Map of Contact Id and existing Account Id
            Map<Id, Id> conIdNewAccIdMap = new Map<Id, Id>();//Map of Contact Id and new Account Id
            Map<Id, Id> accIdOldConIdMap = new Map<Id, Id>();//Map of Account Id and existing Primary Contact Id
            Map<Id, Id> accIdNewConIdMap = new Map<Id, Id>();//Map of Account Id and new Primary Contact Id
            Map<Id, FS_Affiliation__c> affiliationsToBeUpdated = new Map<Id, FS_Affiliation__c>();
            if (!primaryContactTrueAffiliations.isEmpty()) {
                getAccountsToUpdatedAndNewAndOldConMap(primaryContactTrueAffiliations, accIds, accountsToBeUpdated, accIdOldConIdMap, accIdNewConIdMap);
            }
            if (!primaryAccountTrueAffiliations.isEmpty()) {
                getContactsToUpdatedAndNewAndOldAccMap(primaryAccountTrueAffiliations, conIds, contactsToBeUpdated,
                        conIdOldAccIdMap, conIdNewAccIdMap, null);
            }


            Map<String, FS_Affiliation__c> clonedAffiliationsToBeInsertedMap = new Map<String, FS_Affiliation__c>();
            getClonedAffiliationsToBeInsertedMap(getToBeUpdatedAffiliations(conIdOldAccIdMap, conIdNewAccIdMap,
                    accIdOldConIdMap, accIdNewConIdMap, affiliationsToBeUpdated,
                    updatedAffIds, accountsToBeUpdated, null, null, null, null),
                    conIds, accIds, clonedAffiliationsToBeInsertedMap);


            Map<Id, Id> conIdToBeUpdatedAccIdMap = new Map<Id, Id>();
            if (!conIdsToUseDefaultAcc.isEmpty()) {
                for (FS_Affiliation__c affiliation : [
                        SELECT Id, FS_Is_Primary_Account__c, FS_Parent_Account__c, FS_Is_Default__c, FS_Child_Contact__c
                        FROM FS_Affiliation__c
                        WHERE FS_Child_Contact__c IN :conIdsToUseDefaultAcc AND FS_Is_Default__c = TRUE
                        AND RecordTypeId = :ACCOUNT_TO_CONTACT_RECORD_TYPE_ID
                ]) {
                    conIdToBeUpdatedAccIdMap.put(affiliation.FS_Child_Contact__c, affiliation.FS_Parent_Account__c);
                    if (!affiliation.FS_Is_Primary_Account__c) {
                        affiliation.FS_Is_Primary_Account__c = true;
                        affiliationsToBeUpdated.put(affiliation.Id, affiliation);
                    }
                }

                for (Id conId : conIdsToUseDefaultAcc) {
                    Id accId = conIdToBeUpdatedAccIdMap.get(conId);
                    //If contact has no existing default affiliation and bucketAccountId is not null then we are updating Account Id field with bucketAccountId on contact
                    if (accId == null && bucketAccountId != null) {
                        accId = bucketAccountId;
                    }
                    if (accId != null) {
                        contactsToBeUpdated.put(conId, new Contact(Id = conId, AccountId = accId));
                    }
                }
            }
            update contactsToBeUpdated.values();
            update accountsToBeUpdated.values();
            update affiliationsToBeUpdated.values();
            insert clonedAffiliationsToBeInsertedMap.values();
        }
    }

    @TestVisible
    private static void setMetadataValues(Boolean isSupportPrimaryCon, Boolean isSupportAffCreation, Id bucketAccId, Boolean isFirstTimeValue, Boolean useDefaultAcc) {
        bucketAccountId = bucketAccId;
        useDefaultAccount = useDefaultAcc;
        isInsertAffFirstTime = isFirstTimeValue;
        isUpdateAffFirstTime = isFirstTimeValue;
        iSSupportPrimaryContact = isSupportPrimaryCon;
        iSSupportAffiliationCreation = isSupportAffCreation;
    }


    /**
     * @description This method has the common logic, and it is being called from updateContactAccountWhenAffiliationInserted, updateOrInsertAffiliationWhenContactUpdated
     *   and updateOrInsertAffiliationWhenAccountUpdated
     *
     */
    private static List<FS_Affiliation__c> getToBeUpdatedAffiliations(Map<Id, Id> conIdOldAccIdMap, Map<Id, Id> conIdNewAccIdMap, Map<Id, Id> accIdOldConIdMap,
            Map<Id, Id> accIdNewConIdMap, Map<Id, FS_Affiliation__c> affiliationsToBeUpdated,
            Set<Id> newAffIds, Map<Id, Account> accountsToBeUpdated,
            Set<Id> contactsHasExistingDefaultAffiliation, Set<Id> ignoreIds,
            Set<Id> conIdsToSearchForPrimaryAccAffs, Set<Id> accIdsToSearchForPrimaryConAffs) {
        Set<Id> conIdsSet = new Set<Id>();
        if (conIdOldAccIdMap != null) {
            conIdsSet.addAll(conIdOldAccIdMap.keySet());
        }
        if (conIdNewAccIdMap != null) {
            conIdsSet.addAll(conIdNewAccIdMap.keySet());
        }
        if (conIdsToSearchForPrimaryAccAffs != null) {
            conIdsSet.addAll(conIdsToSearchForPrimaryAccAffs);
        }

        Set<Id> accIdsSet = new Set<Id>();
        if (accIdOldConIdMap != null) {
            accIdsSet.addAll(accIdOldConIdMap.keySet());
        }
        if (accIdsToSearchForPrimaryConAffs != null) {
            accIdsSet.addAll(accIdsToSearchForPrimaryConAffs);
        }
        if (accIdNewConIdMap != null) {
            accIdsSet.addAll(accIdNewConIdMap.keySet());
            conIdsSet.addAll(accIdNewConIdMap.values());
        }

        List<FS_Affiliation__c> affiliationsToBeCloned = new List<FS_Affiliation__c>();
        if (!conIdsSet.isEmpty() || !accIdsSet.isEmpty()) {
            for (FS_Affiliation__c affiliation : getAffiliations(conIdsSet, accIdsSet)) {
                /*
                * Checking affiliation shouldn't be default affiliation using !affiliation.FS_Is_Default__c
                * newAffIds is not null only when affiliation inserted and it comes from the method updateContactAccountWhenAffiliationInserted,
                    so making sure we are ignoring newly inserted affiliations using newAffIds == null || !newAffIds.contains(affiliation.Id)
                *
                * From the method updateContactAccountWhenAffiliationInserted:
                * 1.If the affiliation IsPrimaryAccount true then we will have the values in conIdOldAccIdMap and conIdNewAccIdMap
                * 2.If the affiliation IsPrimaryContact true then we will have the values in accIdNewConIdMap and accIdOldConIdMap
                * 3.If there is any existing affiliation meeting the following conditions then we are deactivating the affiliation,
                *   also cloning the affiliation and updating the primary contact field on account to null as described below
                *
                * From the method updateInsertAffiliationWhenAccountUpdated:
                * 1. then we will have the values in accIdNewConIdMap and accIdOldConIdMap
                * 2. conIdNewAccIdMap and conIdOldAccIdMap are null in this case
                * 3.If there is any existing affiliation meeting the following conditions then we are deactivating the affiliation,
                *    also cloning the affiliation as described below
                *
                * From the method updateOrInsertAffiliationWhenContactUpdated:
                * 1. then we will have the values in conIdNewAccIdMap and conIdOldAccIdMap
                * 2. If there is any existing affiliation meeting the following conditions then we are deactivating the affiliation
                * 3. accIdNewConIdMap and accIdOldConIdMap are null in this case
                */
                if ((newAffIds == null || !newAffIds.contains(affiliation.Id))
                        && ((conIdOldAccIdMap != null && conIdOldAccIdMap.get(affiliation.FS_Child_Contact__c) == affiliation.FS_Parent_Account__c)
                        || (conIdNewAccIdMap != null && conIdNewAccIdMap.get(affiliation.FS_Child_Contact__c) == affiliation.FS_Parent_Account__c)
                        || (accIdNewConIdMap != null && accIdNewConIdMap.get(affiliation.FS_Parent_Account__c) == affiliation.FS_Child_Contact__c)
                        || (accIdOldConIdMap != null && accIdOldConIdMap.get(affiliation.FS_Parent_Account__c) == affiliation.FS_Child_Contact__c)
                        || (conIdsToSearchForPrimaryAccAffs != null && conIdsToSearchForPrimaryAccAffs.contains(affiliation.FS_Child_Contact__c)
                        && affiliation.FS_Is_Primary_Account__c)
                        || (accIdsToSearchForPrimaryConAffs != null && accIdsToSearchForPrimaryConAffs.contains(affiliation.FS_Parent_Account__c)
                        && affiliation.FS_Is_Primary_Contact__c))) {
                    FS_Affiliation__c clonedAffiliation = affiliation.clone(false, true, false, false);
                    //When a user updates the Primary Contact on the Account directly and if there is existing Primary Contact for the account
                    //Deactivating this affiliation below and also we need to clone the affiliation with start date as today
                    if ((accIdOldConIdMap != null && accIdOldConIdMap.get(affiliation.FS_Parent_Account__c) == affiliation.FS_Child_Contact__c)
                            || (conIdsToSearchForPrimaryAccAffs != null && conIdsToSearchForPrimaryAccAffs.contains(affiliation.FS_Child_Contact__c)
                            && affiliation.FS_Is_Primary_Account__c)) {
                        if (!affiliation.FS_Is_Default__c) {
                            affiliationsToBeCloned.add(clonedAffiliation);
                        } else {
                            affiliation.FS_Is_Primary_Contact__c = false;
                        }
                    }

                    //When a user creates an active affiliation of type Account to Contact and provides the Parent Account and the Child Contact
                    // and checks on the Primary Contact to true and the Account has any existing Primary Contact affiliations.
                    if ((conIdOldAccIdMap != null && conIdOldAccIdMap.get(affiliation.FS_Child_Contact__c) == affiliation.FS_Parent_Account__c)
                            || (accIdsToSearchForPrimaryConAffs != null && accIdsToSearchForPrimaryConAffs.contains(affiliation.FS_Parent_Account__c)
                            && affiliation.FS_Is_Primary_Contact__c)) {
                        //Deactivating this affiliation below and also we need to clone the affiliation with start date as today
                        if (!affiliation.FS_Is_Default__c) {
                            affiliationsToBeCloned.add(clonedAffiliation);
                        } else {
                            affiliation.FS_Is_Primary_Account__c = false;
                        }
                        //Update Primary Contact for the previously affiliated Account record to Blank
                        if (accountsToBeUpdated != null && !affiliation.FS_Is_Primary_Contact__c) {
                            accountsToBeUpdated.put(affiliation.FS_Parent_Account__c, new Account(Id = affiliation.FS_Parent_Account__c,
                                    OrderApi__Primary_Contact__c = null));
                        }
                    }
                    if (!affiliation.FS_Is_Default__c) {
                        affiliation.FS_End_Date__c = System.today();
                        affiliation.FS_Status__c = PAST_STRING;
                    } else {
                        if (conIdNewAccIdMap != null && conIdNewAccIdMap.get(affiliation.FS_Child_Contact__c) == affiliation.FS_Parent_Account__c) {
                            affiliation.FS_Is_Primary_Account__c = true;
                        }
                        if (accIdNewConIdMap != null && accIdNewConIdMap.get(affiliation.FS_Parent_Account__c) == affiliation.FS_Child_Contact__c) {
                            affiliation.FS_Is_Primary_Contact__c = true;
                        }

                    }
                    affiliationsToBeUpdated.put(affiliation.Id, affiliation);
                }

                if (affiliation.FS_Is_Default__c) {
                    if (ignoreIds != null) {
                        if (accIdNewConIdMap != null && accIdNewConIdMap.get(affiliation.FS_Parent_Account__c) == affiliation.FS_Child_Contact__c) {
                            ignoreIds.add(affiliation.FS_Parent_Account__c);
                        }

                        if (conIdNewAccIdMap != null && conIdNewAccIdMap.get(affiliation.FS_Child_Contact__c) == affiliation.FS_Parent_Account__c) {
                            ignoreIds.add(affiliation.FS_Child_Contact__c);
                        }
                    }
                    //Adding contact Id to contactsHasExistingDefaultAffiliation to avoid creating the new affiliation if contact has default active affiliation with account
                    if (contactsHasExistingDefaultAffiliation != null) {
                        contactsHasExistingDefaultAffiliation.add(affiliation.FS_Child_Contact__c);
                    }
                }
            }
        }
        return affiliationsToBeCloned;
    }

    private static List<FS_Affiliation__c> getAffiliations(Set<Id> conIdsSet, Set<Id> accIdsSet) {
        String query = 'SELECT Id, RecordTypeId, FS_Child_Account__c, FS_Child_Contact__c, FS_End_Date__c,\n' +
                ' FS_Is_Primary_Account__c, FS_Is_Primary_Contact__c, FS_Parent_Account__c, FS_Parent_Contact__c,\n' +
                ' FS_Relationship__c, FS_Start_Date__c, FS_Status__c, FS_Is_Default__c\n' +
                ' FROM FS_Affiliation__c\n' +
                ' WHERE FS_Status__c = :ACTIVE_STRING AND RecordTypeId = :ACCOUNT_TO_CONTACT_RECORD_TYPE_ID ';
        if (!conIdsSet.isEmpty() && !accIdsSet.isEmpty()) {
            query += ' AND (FS_Child_Contact__c IN :conIdsSet OR FS_Parent_Account__c IN :accIdsSet) ';
        } else {
            if (!conIdsSet.isEmpty()) {
                query += ' AND FS_Child_Contact__c IN :conIdsSet ';
            } else {
                query += ' AND FS_Parent_Account__c IN :accIdsSet ';
            }
        }
        return Database.query(query);
    }

    private static Map<Id, Contact> getContactsByIds(Set<Id> conIds) {
        return new Map<Id, Contact>([
                SELECT Id, AccountId, (
                        SELECT Id
                        FROM Affiliations1__r
                        WHERE FS_Is_Default__c = TRUE
                        AND RecordTypeId = :ACCOUNT_TO_CONTACT_RECORD_TYPE_ID AND FS_Parent_Account__c != NULL AND FS_Child_Contact__c != NULL
                )
                FROM Contact
                WHERE Id IN :conIds
        ]);
    }

    private static Map<Id, Account> getAccountsByIds(Set<Id> accIds) {
        return new Map<Id, Account>([SELECT Id, OrderApi__Primary_Contact__c FROM Account WHERE Id IN :accIds]);
    }

    private static FS_Affiliation__c getNewAffiliation(Id contactId, Id accountId, Boolean isPrimaryContact, Boolean isPrimaryAccount) {
        FS_Affiliation__c newAffiliation = new FS_Affiliation__c();
        newAffiliation.FS_Start_Date__c = System.today();
        newAffiliation.FS_End_Date__c = null;
        newAffiliation.FS_Status__c = ACTIVE_STRING;
        newAffiliation.FS_Is_Primary_Contact__c = isPrimaryContact;
        newAffiliation.FS_Is_Primary_Account__c = isPrimaryAccount;
        newAffiliation.FS_Child_Contact__c = contactId;
        newAffiliation.FS_Parent_Account__c = accountId;
        newAffiliation.RecordTypeId = ACCOUNT_TO_CONTACT_RECORD_TYPE_ID;
        newAffiliation.FS_Relationship__c = DEFAULT_RELATIONSHIP_STRING;
        return newAffiliation;
    }
    private static void updatePrimaryContactFieldOnAffiliation(Map<Id, FS_Affiliation__c> affiliationsToBeUpdated, FS_Affiliation__c affiliation) {
        if (affiliationsToBeUpdated.containsKey(affiliation.Id)) {
            affiliationsToBeUpdated.get(affiliation.Id).FS_Is_Primary_Contact__c = true;
        } else {
            affiliationsToBeUpdated.put(affiliation.Id, new FS_Affiliation__c(Id = affiliation.Id, FS_Is_Primary_Contact__c = true));
        }
    }
}