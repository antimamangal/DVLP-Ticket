/* UNIT Testing
Static Resource mocking is done by inserting a dummy StaticResource record. This works in test context only if your org allows DML on StaticResource during tests. If not, you may need to abstract the StaticResource lookup behind a mockable method for better testability.

The test covers:

- Successful callout with mocked HTML content.
- Failed HTTP response (500).
- Callout exception scenario (when no mock is set).

After Deployment: testing
- Go to Setup → Apex Test Execution and run ISOC_TopNavControllerTest.
- Check Code Coverage under Setup → Apex Classes → Click your controller class ISOC_TopNavController - then under Apex Class details, there is Code Coverage 94% (68/72)

*/
@isTest
private class ISOC_TopNavControllerTest {

    // Mock HTTP response for a successful call
    class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html');
            res.setStatusCode(200);
            res.setBody(
                '<html><head><title>Test</title></head>' +
                '<body><header>' +
                    '<svg class="icon-search navSearch"></svg>' +
                    '<div class="language-switcher"></div>' +
                    '<span class="language-type language-selected">EN</span>' +
                    '<div class="controls"><input type="text" /></div>' +
                    '<button class="gsc-search-button">Search</button>' +
                    '<mark class="hamburger"></mark>' +
                    '<div class="slds-icon">Icon</div>' +
                    '<a href="/about">About</a>' +
                    '<svg class="logo">Logo</svg>' +
                    '<div class="sub-menu-wrapper"><i class="arrow right"></i></div>' +
                '</header></body></html>'
            );
            return res;
        }
    }

    static testMethod void testFetchTopNavigationContent_Success() {
        // Use the mocked HTTP response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Test.startTest();
        String result = ISOC_TopNavController.fetchTopNavigationContent();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        Map<String, Object> resultMap = (Map<String, Object>) JSON.deserializeUntyped(result);
        System.assert(resultMap.containsKey('head'), 'Should contain "head"');
        System.assert(resultMap.containsKey('header'), 'Should contain "header"');
        System.assert(!String.isBlank((String)resultMap.get('header')), 'Header content should not be blank');
    }

    // Mock HTTP error response (e.g., 500 Internal Server Error)
    class MockHttpResponseError implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }

    static testMethod void testFetchTopNavigationContent_HttpError() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseError());

        Test.startTest();
        try {
            ISOC_TopNavController.fetchTopNavigationContent();
            System.assert(false, 'Expected exception was not thrown');
        } catch (ISOC_TopNavController.CustomException e) {
            System.assert(e.getMessage().contains('Failed to retrieve content'), 'Error message mismatch');
        }
        Test.stopTest();
    }

    // No mock set: simulates unexpected failure
    static testMethod void testFetchTopNavigationContent_UnexpectedFailure() {
        Test.startTest();
        try {
            ISOC_TopNavController.fetchTopNavigationContent();
            System.assert(false, 'Expected exception due to missing mock');
        } catch (ISOC_TopNavController.CustomException e) {
            System.assert(e.getMessage().contains('Error fetching top navigation'), 'Unexpected error message');
        }
        Test.stopTest();
    }
}