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
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_RecaptchaControllerMockTest implements HttpCalloutMock {
    public Boolean useV3;

    public FS_RecaptchaControllerMockTest(Boolean useV3) {
        this.useV3 = useV3;
    }
    public HTTPResponse respond(HTTPRequest request) {
        HttpResponse response = new HttpResponse();
        response.setHeader('Content-Type', 'application/json');
        if (useV3) {
            response.setBody('{"success": true, "challenge_ts": "2020-08-05T05:20:17Z",' +
                    ' "hostname": "login.salesforce.com", "score": 0.9, "action": "sampleAction"}');
        } else {
            response.setBody('{"success": true, "challenge_ts": "2020-08-06T05:22:55Z", "hostname": "login.salesforce.com"}');
        }
        response.setStatusCode(200);
        return response;
    }
}