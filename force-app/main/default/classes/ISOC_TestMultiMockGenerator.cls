@isTest
public class ISOC_TestMultiMockGenerator implements HTTPCalloutMock {

    Map<String, ISOC_TestMockGenerator> calloutMocks;

    /*
    * Constructor initializing the class variables
    */
    public ISOC_TestMultiMockGenerator() {
        calloutMocks = new Map<String, ISOC_TestMockGenerator>();
    }

    /*
    * Constructor initializing the class variables (from user input if available)
    */
    public ISOC_TestMultiMockGenerator(Map<String, ISOC_TestMockGenerator> calloutMocks) {
        this.calloutMocks = calloutMocks;
        if(this.calloutMocks == null) {
            calloutMocks = new Map<String, ISOC_TestMockGenerator>();
        }
    }

    /*
    * Adding a callout mock class instance to (URL - Mock) map
    */
    public void addCalloutMock(String endpoint, ISOC_TestMockGenerator calloutMock) {
        calloutMocks.put(endpoint, calloutMock);
    }

    /*
    * This method is used to generate and send a mock HTTP response for the incoming request
    * It also throws a custom exception in case the mock is not found for the input request URL
    */
    public HTTPResponse respond(HTTPRequest request) {
        ISOC_TestMockGenerator calloutMock = calloutMocks.get(request.getEndpoint());
        if(calloutMock != null) {
            return calloutMock.respond(request);
        } else {
            throw new ISOC_TestMultiMockGeneratorException('Response Mock not found for the current request URL');
        }
    }

    public class ISOC_TestMultiMockGeneratorException extends Exception {}
}