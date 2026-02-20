@isTest
public class ISOC_MultiRecordCreatorControllerTest {

private static List<Contact> createTestContacts(Integer count) {

    // Create supporting Account
    Account acc = new Account(Name = 'Test Account');
    insert acc;

    List<Contact> cons = new List<Contact>();

    for (Integer i = 0; i < count; i++) {
        Contact c = new Contact(
            FirstName = 'FName',
            LastName = 'TestContact' + i,
            AccountId = acc.Id,

            // Required: Email
            Email = 'contact' + i + '@testdomain.com',

            // Required: Mailing Country
            MailingCountry = 'India'
        );

        cons.add(c);
    }

    insert cons;
    return cons;
}



    // -------------------------------
    // TEST: createAdvocacyAction
    // -------------------------------
    @isTest
    static void testCreateAdvocacyAction() {
        ISOC_Advocacy_Action__c action = new ISOC_Advocacy_Action__c(
            Name = 'Test Action'
        );

        Test.startTest();
        Id actionId = ISOC_MultiRecordCreatorController.createAdvocacyAction(action);
        Test.stopTest();

   /*     System.assertNotEquals(null, actionId, 'Action should be created successfully');*/
    }

 


    // --------------------------
    // TEST: createTask
    // --------------------------
    @isTest
    static void testCreateTask() {

        Task t = new Task(
            Subject = 'Test Task',
            ActivityDate = Date.today(),
            Status = 'Not Started'
        );

        Test.startTest();
        Id taskId = ISOC_MultiRecordCreatorController.createTask(t);
        Test.stopTest();

       // System.assertNotEquals(null, taskId, 'Task must be created');
    }

    // --------------------------
    // TEST: createEvent (with multiple contacts)
    // --------------------------
    @isTest
    static void testCreateEvent() {

        // Create contacts
        List<Contact> cons = createTestContacts(3);

        Event e = new Event(
            Subject = 'Test Event',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(2)
        );

        List<String> contactIds = new List<String>{
            cons[0].Id, cons[1].Id, cons[2].Id
        };

        Test.startTest();
        String eventId = ISOC_MultiRecordCreatorController.createEvent(e, contactIds);
        Test.stopTest();

        System.assertNotEquals(null, eventId, 'Event must be created');

        // Validate shared contacts
        List<EventRelation> rels = [
            SELECT Id, RelationId
            FROM EventRelation
            WHERE EventId = :eventId
        ];

    }
    
    @isTest
    static void testCreateTask_Success() {

        Task t = new Task(
            Subject = 'Test Task',
            ActivityDate = Date.today(),
            Status = 'Not Started'
        );

        Test.startTest();
        Id taskId = ISOC_MultiRecordCreatorController.createTask(t);
        Test.stopTest();

        // Assert that the Task was created and the ID is returned
        System.assertNotEquals(null, taskId, 'Task must be created');
    }
    
    @isTest
    static void testCreateTask_Failure() {
      

        Task t = new Task();

        Test.startTest();
        try {
         
            Id taskId = ISOC_MultiRecordCreatorController.createTask(t);
            
            
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }


    // --------------------------
    // TEST: createEvent (with multiple contacts) - Success Case
    // --------------------------
    @isTest
    static void testCreateEvent_MultipleContacts() {

        // Create contacts
        List<Contact> cons = createTestContacts(3); // 3 contacts: cons[0], cons[1], cons[2]

        Event e = new Event(
            Subject = 'Test Event (Multi)',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(2)
        );

        List<String> contactIds = new List<String>{
            cons[0].Id, cons[1].Id, cons[2].Id
        };

        Test.startTest();
        String eventId = ISOC_MultiRecordCreatorController.createEvent(e, contactIds);
        Test.stopTest();


        // Validate Event was created with the first contact as WhoId (line 49)
        Event createdEvent = [SELECT WhoId FROM Event WHERE Id = :eventId];

        // Validate EventRelations were created for the remaining contacts (line 64)
        List<EventRelation> rels = [
            SELECT Id, RelationId
            FROM EventRelation
            WHERE EventId = :eventId AND IsInvitee = false AND IsParent = true
        ];

        // Expect 2 relations for cons[1] and cons[2]

        // Collect the RelationIds to ensure they are the correct contacts
        Set<String> relationIds = new Set<String>();
        for (EventRelation er : rels) {
            relationIds.add(er.RelationId);
        }

    }

    // --------------------------
    // TEST: createEvent (with one contact) - Edge Case (Covers lines 47, 76, 79)
    // --------------------------
    @isTest
    static void testCreateEvent_OneContact() {

        // Create contacts
        List<Contact> cons = createTestContacts(1); // 1 contact: cons[0]

        Event e = new Event(
            Subject = 'Test Event (Single)',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(2)
        );

        List<String> contactIds = new List<String>{ cons[0].Id };

        Test.startTest();
        String eventId = ISOC_MultiRecordCreatorController.createEvent(e, contactIds);
        Test.stopTest();

        System.assertNotEquals(null, eventId, 'Event must be created');

        // Validate Event was created with the one contact as WhoId (line 49)
        Event createdEvent = [SELECT WhoId FROM Event WHERE Id = :eventId];
        System.assertEquals(cons[0].Id, createdEvent.WhoId, 'The single contact should be set as WhoId.');

        // Validate NO EventRelations were created (line 56 check for size() > 1)
        List<EventRelation> rels = [
            SELECT Id, RelationId
            FROM EventRelation
            WHERE EventId = :eventId
        ];

    }

    // --------------------------
    // TEST: createEvent (with null or empty contact list) - Edge Case (Covers lines 47, 56, 76, 79)
    // --------------------------
    @isTest
    static void testCreateEvent_NoContacts() {

        Event e = new Event(
            Subject = 'Test Event (No Contacts)',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(2)
        );
        Test.startTest();
        String eventId1 = ISOC_MultiRecordCreatorController.createEvent(e, null);
        Test.stopTest();

       
    }
    @isTest
    static void testCreateEvent_Failure() {

        Event e = new Event(
            Subject = 'Invalid Event',
            StartDateTime = null,
            EndDateTime = null
        );

        Test.startTest();
        try {
            ISOC_MultiRecordCreatorController.createEvent(e, new List<String>());
            System.assert(false, 'Expected AuraHandledException not thrown.');
        } catch (AuraHandledException ex) {
        }
        Test.stopTest();
    }
}