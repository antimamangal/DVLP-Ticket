@isTest
private class ISOC_LookupController_Test {

    // -------------------------------------
    // Test Data Setup
    // -------------------------------------
    private static void setupData() {
        // Create Tasks
        List<Task> tasks = new List<Task>{
            new Task(Subject = 'Call Client A', TaskSubtype = 'Call'),
            new Task(Subject = 'Call Client B', TaskSubtype = 'Call')
        };
        insert tasks;

        // Create Events
        List<Event> events = new List<Event>{
            new Event(Subject = 'Meeting A', StartDateTime = System.now(), EndDateTime = System.now().addHours(1)),
            new Event(Subject = 'Meeting B', StartDateTime = System.now(), EndDateTime = System.now().addHours(1))
        };
        insert events;

        // Generic sObject (Account)
        insert new Account(Name = 'Test Account');
    }

    // -------------------------------------
    // Test searchRecords for Task
    // -------------------------------------
    @isTest
    static void testSearchRecordsForTask() {
        setupData();

        Test.startTest();
        List<SObject> results = ISOC_LookupController.searchRecords(
            'Task', 'Call', null
        );
        Test.stopTest();

        System.assert(results.size() > 0, 'Should return tasks');
        System.assertEquals('Task', results[0].getSObjectType().getDescribe().getName());
    }

    // -------------------------------------
    // Test searchRecords for Regular Object (Account)
    // -------------------------------------
    @isTest
    static void testSearchRecordsForAccount() {
        setupData();

        Test.startTest();
        List<SObject> results = ISOC_LookupController.searchRecords(
            'Account', 'Test', null
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Account result should return one record');
        System.assertEquals('Test Account', (String)results[0].get('Name'));
    }

    // -------------------------------------
    // Test searchRecords with Filter Clause
    // -------------------------------------
    @isTest
    static void testSearchRecordsWithFilterClause() {
        setupData();

        Test.startTest();
        List<SObject> results = ISOC_LookupController.searchRecords(
            'Task', 'Call', 'TaskSubtype = \'Call\''
        );
        Test.stopTest();

        System.assert(results.size() == 2, 'Should return filtered tasks only');
    }

    // -------------------------------------
    // Test searchRecords blank object name
    // -------------------------------------
    @isTest
    static void testSearchRecordsBlankObject() {
        Test.startTest();
        List<SObject> results = ISOC_LookupController.searchRecords('', 'Test', null);
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Blank objectApiName should return empty list');
    }

    // -------------------------------------
    // Test getRecordName for Task
    // -------------------------------------
    @isTest
    static void testGetRecordNameTask() {
        setupData();
        Task t = [SELECT Id, Subject FROM Task LIMIT 1];

        Test.startTest();
        String name = ISOC_LookupController.getRecordName(t.Id);
        Test.stopTest();

        System.assertEquals(t.Subject, name, 'Should return subject for Task');
    }

    // -------------------------------------
    // Test getRecordName for Account
    // -------------------------------------
    @isTest
    static void testGetRecordNameAccount() {
        setupData();
        Account acc = [SELECT Id, Name FROM Account WHERE Name = 'Test Account' LIMIT 1];

        Test.startTest();
        String name = ISOC_LookupController.getRecordName(acc.Id);
        Test.stopTest();

        System.assertEquals('Test Account', name, 'Should return Name for normal objects');
    }

    // -------------------------------------
    // Test getRecordName null Id
    // -------------------------------------
    @isTest
    static void testGetRecordNameNull() {
        Test.startTest();
        String name = ISOC_LookupController.getRecordName(null);
        Test.stopTest();

        System.assertEquals('', name, 'Null recordId should return empty string');
    }

    // -------------------------------------
    // Test searchTaskEvents
    // -------------------------------------
    @isTest
    static void testSearchTaskEvents() {
        setupData();

        Test.startTest();
        List<Map<String, String>> results = ISOC_LookupController.searchTaskEvents('Call');
        Test.stopTest();

        System.assert(results.size() > 0, 'Should return Task or Event results');
        System.assertEquals('Task', results[0].get('Type'), 'Type should be Task');
    }
}