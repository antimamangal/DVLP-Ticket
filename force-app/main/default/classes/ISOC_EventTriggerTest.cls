@isTest
private class ISOC_EventTriggerTest {

    // 1. Setup reusable data for all tests
    @testSetup
    static void setupData() {
        // Create a Dummy Contact for the Attendee relation
        Contact testContact = new Contact(LastName = 'TestContact',MailingCountry = 'United States',email = 'test@gmail.com',FirstName = 'test');
        insert testContact;

        // Create the Parent Work Engagement record (Required for the trigger to fire)
        // Note: Add any other required fields for this object here if validation rules exist
        ISOC_Programs__c p  = new  ISOC_Programs__c(name = 'test');
        insert p;
        ISOC_Work_Engagement__c workEngagement = new ISOC_Work_Engagement__c(
            Name = 'Test Engagement',
            ISOC_Program__c = p.id
        );
        insert workEngagement;
    }

    /**
     * @description Happy Path: Event has Work Engagement and a Contact (WhoId).
     * Expectation: Event Report created AND Attendee Report created.
     */
    @isTest
    static void testEventWithEngagementAndContact() {
        // Retrieve setup data
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        ISOC_Work_Engagement__c we = [SELECT Id FROM ISOC_Work_Engagement__c LIMIT 1];

        // Create Event
        Event evt = new Event(
            Subject = 'Strategic Planning Session',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(1),
            Location = 'Conference Room A',
            ISOC_Work_Engagement__c = we.Id, // This triggers the logic
            WhoId = c.Id // This creates the underlying EventRelation
        );

        Test.startTest();
        insert evt;
        Test.stopTest();

        // --- ASSERTIONS ---

        // 1. Verify ISOC_Event_Report__c was created
        List<ISOC_Event_Report__c> reports = [
            SELECT Id, Name, ISOC_Source_Record_Id__c, ISOC_Work_Engagement__c 
            FROM ISOC_Event_Report__c
        ];
        
        System.assertEquals(1, reports.size(), 'One Event Report should be created.');
        System.assertEquals('Strategic Planning Session', reports[0].Name, 'Name should match Event Subject.');
        System.assertEquals(we.Id, reports[0].ISOC_Work_Engagement__c, 'Work Engagement should be linked.');

        // 2. Verify ISOC_Event_Attendees_Report__c was created
        List<ISOC_Event_Attendees_Report__c> attendees = [
            SELECT Id, ISOC_Contact__c, ISOC_Attendance_Status__c, ISOC_Event_Report__c 
            FROM ISOC_Event_Attendees_Report__c
        ];

        System.assertEquals(1, attendees.size(), 'One Attendee Report should be created.');
        System.assertEquals(c.Id, attendees[0].ISOC_Contact__c, 'Contact should be linked correctly.');
        System.assertEquals('Registered', attendees[0].ISOC_Attendance_Status__c, 'Status should be Registered.');
        System.assertEquals(reports[0].Id, attendees[0].ISOC_Event_Report__c, 'Attendee should link to the new Report.');
    }

    /**
     * @description Negative Test: Event has NO Work Engagement.
     * Expectation: No custom records created.
     */
    @isTest
    static void testEventWithoutEngagement() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];

        Event evt = new Event(
            Subject = 'Lunch Meeting',
            StartDateTime = System.now(),
            EndDateTime = System.now().addHours(1),
            WhoId = c.Id
            // ISOC_Work_Engagement__c is purposefully left NULL
        );

        Test.startTest();
        insert evt;
        Test.stopTest();

        // Assert no reports created
        Integer reportCount = [SELECT COUNT() FROM ISOC_Event_Report__c];
        System.assertEquals(0, reportCount, 'No Event Report should be created if Work Engagement is null.');
    }

    /**
     * @description Bulk Test: Insert 200 events.
     * Expectation: 200 Reports created.
     */
    @isTest
    static void testBulkInsert() {
        ISOC_Work_Engagement__c we = [SELECT Id FROM ISOC_Work_Engagement__c LIMIT 1];
        List<Event> eventList = new List<Event>();

        for(Integer i = 0; i < 200; i++) {
            eventList.add(new Event(
                Subject = 'Bulk Event ' + i,
                StartDateTime = System.now(),
                EndDateTime = System.now().addHours(1),
                ISOC_Work_Engagement__c = we.Id
            ));
        }

        Test.startTest();
        insert eventList;
        Test.stopTest();

        // Verify volume
        Integer reportCount = [SELECT COUNT() FROM ISOC_Event_Report__c];
        System.assertEquals(200, reportCount, 'Should handle 200 records without hitting governor limits.');
    }
}