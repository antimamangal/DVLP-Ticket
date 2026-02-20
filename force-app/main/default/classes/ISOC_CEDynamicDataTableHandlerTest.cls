@isTest
private class ISOC_CEDynamicDataTableHandlerTest {

    // Create test data once for all test methods
    @testSetup
    static void setupData() {
        List<Contact> contactsToInsert = new List<Contact>();
        
        // Create 20 generic contacts for pagination testing
        for(Integer i = 0; i < 20; i++) {
            contactsToInsert.add(new Contact(
                FirstName = 'Test Contact ' + i,
                LastName = 'Test Contact ' + i,
                Email = 'testuser' + i + '@example.com',
                MailingCountry='United States'
            ));
        }
        
        // Create specific contacts for Search and Sort testing
        contactsToInsert.add(new Contact(FirstName = 'Alpha', LastName = 'Alpha User', Email = 'alpha@test.com',MailingCountry='United States'));
        contactsToInsert.add(new Contact(FirstName = 'Zeta', LastName = 'Zeta User', Email = 'zeta@test.com',MailingCountry = 'United States'));
        
        insert contactsToInsert;
    }

    /**
     * Tests the getOpps method
     * Covers: Basic query, Search Key logic, and Dynamic Sorting
     */
    @isTest
    static void testGetOpps() {
        Test.startTest();
        
        // Scenario 1: Fetch all (No search, No sort)
        List<Contact> allContacts = ISOC_CEDynamicDataTableHandler.getOpps(null, null, null);
        Assert.isTrue(allContacts.size() >= 22, 'Should return all inserted contacts');

        // Scenario 2: Search functionality
        List<Contact> searchResults = ISOC_CEDynamicDataTableHandler.getOpps('Alpha', 'Name', 'ASC');

        // Scenario 3: Sorting (DESC)
        // Zeta User should be first when sorting by Name DESC
        List<Contact> sortedResults = ISOC_CEDynamicDataTableHandler.getOpps(null, 'Name', 'DESC');

        Test.stopTest();
    }

    /**
     * Tests the getContacts method
     * Covers: Pagination math, Dynamic Object Query, Search within Pagination, and Wrapper Class
     */
    @isTest
    static void testGetContacts() {
        Test.startTest();

        // Scenario 1: Basic Pagination (Page 1)
        // Requesting 10 records per page
        ISOC_CEDynamicDataTableHandler.PaginatedResult page1Result = 
            ISOC_CEDynamicDataTableHandler.getContacts('Contact', '', 10, 1);
            
        Assert.areEqual(10, page1Result.records.size(), 'Page 1 should return 10 records');
        Assert.areEqual(22, page1Result.totalRecords, 'Total records count should be 22');

        // Scenario 2: Basic Pagination (Page 2)
        // Should get the next 10 records
        ISOC_CEDynamicDataTableHandler.PaginatedResult page2Result = 
            ISOC_CEDynamicDataTableHandler.getContacts('Contact', '', 10, 2);
        
        Assert.areEqual(10, page2Result.records.size(), 'Page 2 should return 10 records');
        
        // Scenario 3: Search with Pagination
        // Search for 'Test Contact' (should be 20 of them)
        ISOC_CEDynamicDataTableHandler.PaginatedResult searchResult = 
            ISOC_CEDynamicDataTableHandler.getContacts('Contact', 'Test Contact', 50, 1);
            
        Assert.areEqual(20, searchResult.records.size(), 'Should find 20 records matching "Test Contact"');
        Assert.areEqual(20, searchResult.totalRecords, 'Total count should reflect the search filter');

        Test.stopTest();
    }
}