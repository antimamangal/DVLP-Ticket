@isTest
private class ISOC_ActorMultiCreatorController_Test {

    // Utility to create Accounts
    private static Account createAccount(String name) {
        Account a = new Account(Name = name,type = 'Chapter');
        insert a;
        return a;
    }

    // Utility to create Contacts
    private static Contact createContact(String name, Id accId, string email) {
        Contact c = new Contact(FirstName='Test', LastName=name, AccountId = accId, MailingCountry = 'India',email = email);
        insert c;
        return c;
    }

    // Utility to create ISOC_Actors__c records
    private static ISOC_Actors__c createActor(String name, Id accId) {
        ISOC_Actors__c actor = new ISOC_Actors__c(
            Name = name,
        ISOC_Account__c = accId,   // satisfies rule
        ISOC_Contact__c = null
        );
        insert actor;
        return actor;
    }

    @isTest
    static void testSearchAccounts() {
        Account a1 = createAccount('Alpha Corp');
        Account a2 = createAccount('Beta Corp');

        Test.startTest();
        List<Account> results = ISOC_ActorMultiCreatorController.searchAccounts('Alpha');
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Only Alpha Corp should match');
    }

    @isTest
    static void testSearchContactsWithAccountId() {
        Account acc = createAccount('Main Account');
        Contact c1 = createContact('John Doe', acc.Id,'test@gmail.com');
        Contact c2 = createContact('Jane Test', acc.Id,'test1@gmail.com');

        // contact not in account
        Account acc2 = createAccount('Other Account');
        Contact c3 = createContact('test contact', acc2.Id,'antest@gmail.com');

        Test.startTest();
        List<Contact> results = ISOC_ActorMultiCreatorController.searchContacts('John', acc.Id);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return only contacts under the provided account');
    }

    @isTest
    static void testSearchContactsWithoutAccountId() {
        Account acc = createAccount('Acc A');
        Contact c1 = createContact('Sam Smith', acc.Id,'test3@gmail.com');
        Contact c2 = createContact('Samuel Test', acc.Id,'test4@gmail.com');

        Test.startTest();
        List<Contact> results = ISOC_ActorMultiCreatorController.searchContacts('Sam', null);
        Test.stopTest();

        System.assert(results.size() >= 2, 'Should return all matching contacts regardless of accountId');
    }

    @isTest
    static void testCreateActorsSuccess() {
        Account a1 = createAccount('test account actor');
        Contact c1 = createContact('test', a1.Id,'test5@gmail.com');
        List<ISOC_Actors__c> actorsList = new List<ISOC_Actors__c>{
            new ISOC_Actors__c(Name='Actor One',ISOC_Contact__c = c1.id),
            new ISOC_Actors__c(Name='Actor Two',ISOC_Contact__c = c1.id)
        };

        Test.startTest();
        Integer count = ISOC_ActorMultiCreatorController.createActors(actorsList);
        Test.stopTest();

        System.assertEquals(2, count, 'Two actors should be inserted');
    }

    @isTest
    static void testCreateActorsError() {
        try {
            Test.startTest();
            ISOC_ActorMultiCreatorController.createActors(new List<ISOC_Actors__c>());
            Test.stopTest();
            System.assert(false, 'Exception should have been thrown');
        } catch (AuraHandledException e) {
        }
    }

    @isTest
    static void testGetAccountsByIds() {
        Account a1 = createAccount('test account for actor');
        Contact c1 = createContact('Sam Smith', a1.Id,'test6@gmail.com');
        ISOC_Actors__c actor1 = new ISOC_Actors__c(Name='A1',ISOC_Contact__c = c1.id);
        ISOC_Actors__c actor2 = new ISOC_Actors__c(Name='A2',ISOC_Contact__c = c1.id);
        insert new List<ISOC_Actors__c>{ actor1, actor2 };

        Test.startTest();
        List<ISOC_Actors__c> result =
            ISOC_ActorMultiCreatorController.getAccountsByIds(
                new List<Id>{actor1.Id, actor2.Id});
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Should return both actors');
    }

    @isTest
    static void testGetObjectApiNameValidId() {
        Account acc = createAccount('Object Test');

        Test.startTest();
        String apiName = ISOC_ActorMultiCreatorController.getObjectApiName(acc.Id);
        Test.stopTest();

        System.assertEquals('Account', apiName, 'Should return Account');
    }

    @isTest
    static void testGetObjectApiNameInvalidId() {
        Test.startTest();
        String result = ISOC_ActorMultiCreatorController.getObjectApiName('123'); // invalid Id
        Test.stopTest();

        System.assertEquals(null, result, 'Invalid Id should return null');
    }

    @isTest
    static void testGetObjectApiNameNull() {
        Test.startTest();
        String result = ISOC_ActorMultiCreatorController.getObjectApiName(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Null should return null');
    }

}