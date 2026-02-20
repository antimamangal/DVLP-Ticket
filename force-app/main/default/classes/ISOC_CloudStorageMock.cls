/**
 * @description Mock HttpCallout class for testing Cloud Storage integration.
 * This enhanced version supports both single static responses and a queue of sequential responses.
 */
@isTest
global class ISOC_CloudStorageMock implements HttpCalloutMock {

    // For single mock responses
    private static Integer singleStatusCode = 200;
    private static String singleStatus = 'OK';
    public static String singleResponseBody = '';
    private static Map<String, String> singleResponseHeaders = new Map<String, String>{'Content-Type' => 'application/json'};

    // For sequential mock responses
    private static List<HttpResponse> sequentialResponses = new List<HttpResponse>();
    private static Integer calloutIndex = 0;

    /**
     * @description This method is called by the Apex test framework.
     * It returns a response from the sequential queue if available, otherwise returns the single static response.
     */
    global HttpResponse respond(HttpRequest req) {
        if (!sequentialResponses.isEmpty()) {
            if (calloutIndex < sequentialResponses.size()) {
                HttpResponse res = sequentialResponses[calloutIndex];
                calloutIndex++;
                return res;
            } else {
                // Fallback if more callouts are made than mocks are set.
                return createErrorResponse('Too many callouts for the number of mocks set.', 500);
            }
        }

        // Fallback to original single response logic
        HttpResponse res = new HttpResponse();
        res.setStatusCode(singleStatusCode);
        res.setStatus(singleStatus);
        if (String.isNotBlank(singleResponseBody)) {
            res.setBody(singleResponseBody);
        }
        for (String key : singleResponseHeaders.keySet()) {
            res.setHeader(key, singleResponseHeaders.get(key));
        }
        return res;
    }

    /**
     * @description Resets the mock to its default state for both single and sequential responses.
     */
    public static void reset() {
        singleStatusCode = 200;
        singleStatus = 'OK';
        singleResponseBody = '';
        singleResponseHeaders = new Map<String, String>{'Content-Type' => 'application/json'};
        sequentialResponses.clear();
        calloutIndex = 0;
    }

    /**
     * @description Adds a mock response to the sequential queue.
     * @param code The HTTP status code.
     * @param status The HTTP status message.
     * @param body The response body string.
     * @param headers The response headers.
     */
    public static void addResponse(Integer code, String status, String body, Map<String, String> headers) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(code);
        res.setStatus(status);
        if (String.isNotBlank(body)) {
            res.setBody(body);
        }
        if (headers != null) {
            for (String key : headers.keySet()) {
                res.setHeader(key, headers.get(key));
            }
        }
        sequentialResponses.add(res);
    }

    private static HttpResponse createErrorResponse(String message, Integer code) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(code);
        res.setStatus('Error');
        res.setBody('{"error": "' + message + '"}');
        return res;
    }

    // --- Setup Methods for Specific Scenarios ---

    public static void setGetItemResponse(String itemId, String itemName, String parentPath) {
        addResponse(200, 'OK', JSON.serialize(new Map<String, Object>{
            'id' => itemId,
            'name' => itemName,
            'parentReference' => new Map<String, Object>{
                'path' => '/drive/root:' + parentPath
            },
             'webUrl' => 'https://host/somepath/' + itemName
        }), null);
    }
    
    public static void setMoveSuccessResponse() {
        addResponse(200, 'OK', JSON.serialize(new Map<String, Object>{
            'id' => 'movedFileId',
            'name' => 'MovedFile.docx'
        }), null);
    }
    
    public static void setGetFilesResponse() {
        singleStatusCode = 200;
        singleResponseBody = JSON.serialize(new Map<String, Object>{
            'value' => new List<Object>{
                new Map<String, Object>{
                    'id' => 'file123', 'name' => 'Test Document.docx', 'size' => 56789,
                    'file' => new Map<String, Object>{ 'mimeType' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'},
                    'fileSystemInfo' => new Map<String, Object>{'lastModifiedDateTime' => System.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')}
                }
            }
        });
    }

    public static void setNotFoundResponse() {
        singleStatusCode = 404;
        singleStatus = 'Not Found';
        singleResponseBody = '{"error": "itemNotFound"}';
    }
    
    public static void setNotFound() {
        singleStatusCode = 400;
        singleStatus = 'Not Found';
        singleResponseBody = '{"error": "itemNotFound"}';
    }

    public static void setCreateUploadSessionResponse() {
        addResponse(200, 'OK', JSON.serialize(new Map<String, Object>{
            'uploadUrl' => 'https://graph.microsoft.com/v1.0/drives/123/items/456/createUploadSession',
            'expirationDateTime' => System.now().addHours(1).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
        }), null);
    }

    public static void setSimpleUploadResponse() {
         addResponse(201, 'Created', JSON.serialize(new Map<String, Object>{
            'id' => 'simpleUploadFileId', 'name' => 'SimpleFile.txt', 'size' => 100,
             'webUrl' => 'https://host/somepath/SimpleFile.txt',
            'fileSystemInfo' => new Map<String, Object>{ 'lastModifiedDateTime' => System.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'') }
        }), null);
    }

    public static void setPreviewUrlResponse() {
        singleStatusCode = 200;
        singleResponseBody = '{"getUrl": "https://preview.url/for/file"}';
    }
    
    public static void setDeleteSuccessResponse() {
        addResponse(204, 'No Content', '', null);
    }
    
    public static void addResponse(Integer code, String status, Blob body, Map<String, String> headers) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(code);
        res.setStatus(status);
        if (body != null) {
            res.setBodyAsBlob(body);
        }
        if (headers != null) {
            for (String key : headers.keySet()) {
                res.setHeader(key, headers.get(key));
            }
        }
        sequentialResponses.add(res);
    }
}