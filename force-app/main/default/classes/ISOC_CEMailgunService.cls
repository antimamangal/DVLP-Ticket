public with sharing class ISOC_CEMailgunService {  
    private static final Integer MAILHUN_HTTP_TIMEOUT = 120000;
    // Build the multipart/form-data body as a Blob for HttpRequest.setBodyAsBlob()
    public static HttpRequest buildMultipartRequest(
        List<String> recipients,
        Map<String, Object> formFields,
        Map<String, Map<String, Object>> recipientVariables,
        Map<String, String> userVariables,
        List<ContentVersion> attachments
    ) {
        String boundary = '----Boundary' + Crypto.getRandomLong();
        String crlf = '\r\n';
        List<Blob> parts = new List<Blob>();

        // Add 'to' field
        if (recipients == null || recipients.isEmpty()) {
            throw new MailgunException('No recipients provided for Mailgun request.');
        }
        String toValue = String.join(recipients, ',');

        parts.add(strToBlob('--' + boundary + crlf));
        parts.add(strToBlob('Content-Disposition: form-data; name="to"' + crlf + crlf));
        parts.add(strToBlob(toValue + crlf));
        List<Blob> inlineAttachments = null;
        List<String> inlineCids = null;
        // Add other formFields (from, subject, text, html)
        if (formFields != null) {
            for (String key : formFields.keySet()) {
                
                String value = (String) formFields.get(key);
                if (value == null) continue;
                // Replace unsubscribe link with handlebars
                if( key == 'html') {
                    value = value.replace('http://www.example.com', '%recipient.unsubscribeUrl%');
                    //Map<String, Object> result = processInlineImages(value);
                    //Object attachmentObject = result.get('inlineAttachments');
                    //Object inlineCidObject = result.get('inlineCids');
                    //inlineAttachments = ( attachmentObject != null )? (List<Blob>) attachmentObject : null;
                    //inlineCids = ( inlineCidObject != null )? (List<String>) inlineCidObject : null;
                    //value = (String) result.get('updatedHtml');
                }
                parts.add(strToBlob('--' + boundary + crlf));
                parts.add(strToBlob('Content-Disposition: form-data; name="' + key + '"' + crlf + crlf));                
                parts.add(strToBlob(value + crlf));
            }
        }

        // Add recipient-variables JSON if provided
        if (recipientVariables != null && !recipientVariables.isEmpty()) {
            String jsonRecipientVars = JSON.serialize(recipientVariables);
            parts.add(strToBlob('--' + boundary + crlf));
            parts.add(strToBlob('Content-Disposition: form-data; name="recipient-variables"' + crlf + crlf));
            parts.add(strToBlob(jsonRecipientVars + crlf));
        }

        // Normalize unsubscribeUrl -> v:unsubscribe_link
        if (formFields != null && formFields.containsKey('unsubscribeUrl')) {
            String unsubscribeUrl = (String) formFields.remove('unsubscribeUrl');
            if (!String.isBlank(unsubscribeUrl)) {
                formFields.put('v:unsubscribe_link', unsubscribeUrl);
            }
        }

        // Add user-variables if provided
        if (userVariables != null && !userVariables.isEmpty()) {
            for (String key : userVariables.keySet()) {
                String mailgunKey = 'v:' + key; // Mailgun expects "v:" prefix
                String value = String.valueOf(userVariables.get(key));

                parts.add(strToBlob('--' + boundary + crlf));
                parts.add(strToBlob('Content-Disposition: form-data; name="' + mailgunKey + '"' + crlf + crlf));
                parts.add(strToBlob(value + crlf));
            }
        }


        // Add attachments
        if (attachments != null && !attachments.isEmpty()) {
            for (ContentVersion cv : attachments) {
                //System.debug('Content-Disposition: form-data; name="attachment"; filename="' + fname + '"' + crlf);
                String fname = (cv.PathOnClient != null) ? cv.PathOnClient : ((cv.Title != null) ? cv.Title : 'attachment');
                parts.add(strToBlob('--' + boundary + crlf));
                parts.add(strToBlob('Content-Disposition: form-data; name="attachment"; filename="' + fname + '"' + crlf));
                parts.add(strToBlob('Content-Type: application/octet-stream' + crlf + crlf));
                parts.add(cv.VersionData); // binary content
                parts.add(strToBlob(crlf));
            }
        }


        
        /*if (inlineAttachments != null && !inlineAttachments.isEmpty()) {
            for (Integer i = 0; i < inlineAttachments.size(); i++) {
                Blob imageBlob = inlineAttachments[i];
                String cidName = inlineCids[i]; // must match the cid reference in HTML

                String fname = cidName + '.bin'; // filename for Mailgun
                parts.add(Blob.valueOf('--' + boundary + crlf));
                parts.add(Blob.valueOf('Content-Disposition: form-data; name="inline"; filename="' + fname + '"' + crlf));
                parts.add(Blob.valueOf('Content-Type: application/octet-stream' + crlf));
                parts.add(Blob.valueOf('Content-ID: <' + cidName + '>' + crlf + crlf)); // IMPORTANT: CID
                parts.add(imageBlob); // binary content
                parts.add(strToBlob(crlf));
            }
        }*/


        // Close boundary
        parts.add(strToBlob('--' + boundary + '--' + crlf));



        // ✅ Combine all blobs into one (Apex-safe)
        Blob bodyBlob = Blob.valueOf('');
        for (Blob b : parts) {
            String combinedDataAsHex = EncodingUtil.convertToHex(bodyBlob) + EncodingUtil.convertToHex(b);
            bodyBlob = EncodingUtil.convertFromHex(combinedDataAsHex);
        }
    

        // Build HttpRequest
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint('callout:ISOC_Mailgun_NC/chapters.isoc.org/messages');
        req.setTimeout(MAILHUN_HTTP_TIMEOUT);
        req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
        req.setBodyAsBlob(bodyBlob);
        return req;
    }

    // Perform HTTP callout
    public static HttpResponse doCallout(HttpRequest req) {
        Http http = new Http();
        // ---- LOGGING before sending ----
        System.debug('--- HTTP REQUEST LOG ---');
        System.debug('Endpoint: ' + req.getEndpoint());
        System.debug('Method: ' + req.getMethod());
        System.debug('Headers: ' + req.getHeader('Authorization') + ' | Content-Type: ' + req.getHeader('Content-Type'));
        System.debug('Body: ' + req.getBody());
        return http.send(req);
    }

    // Convert handlebars-like tokens {{token}} -> Mailgun %recipient.token%
    public static Map<String, Object> convertHandlebarsToMailgunPlaceholders(String input) {
        Map<String, Object> result = new Map<String, Object>();
        if (String.isBlank(input)) {
            result.put('rendered', input);
            result.put('placeholders', new List<String>());
            return result;
        }
        List<String> placeholders = new List<String>();
        String output = input;
        Pattern p = Pattern.compile('\\{\\{\\s*([A-Za-z0-9_\\.]+)\\s*\\}\\}');
        Matcher m = p.matcher(input);
        while (m.find()) {
            String token = m.group(1);
            placeholders.add(token);
            String mgToken = '%recipient.' + token + '%';
            output = output.replace('{{' + token + '}}', mgToken);
        }
        result.put('rendered', output);
        result.put('placeholders', placeholders);
        System.debug(output);
        return result;
    }

    // Build recipient variables map
    public static Map<String, Map<String, Object>> buildRecipientVariables(Map<String, Map<String, Object>> fieldMap) {
        Map<String, Map<String, Object>> recipientVars = new Map<String, Map<String, Object>>();
        for (String email : fieldMap.keySet()) {
            recipientVars.put(email, fieldMap.get(email));
        }
        return recipientVars;
    }

    // Custom exception
    public class MailgunException extends Exception {}

    // Helper: convert string to blob
    private static Blob strToBlob(String s) {
        return Blob.valueOf(s == null ? '' : s);
    }

    /**
 * Processes inline images from Salesforce Rich Text Editor content.
 * - Inlines only Salesforce-hosted images (those with rtaImage & valid ContentDocument/Version IDs)
 * - Leaves all other images (AWS, external URLs, etc.) untouched.
 *
 * @param htmlBody The HTML content containing <img> tags
 * @return Map<String, Object> {
 *   'updatedHtml' => String (HTML with cid: refs for inline images),
 *   'inlineAttachments' => List<ContentVersion> (for Mailgun attachments)
 * }
 */

public static Map<String, Object> processInlineImages(String htmlBody) {
    Map<String, Object> result = new Map<String, Object>();

    if (String.isBlank(htmlBody)) {
        result.put('updatedHtml', htmlBody);
        return result;
    }

    // Extract org prefix to recognize internal URLs
    String orgDomain = URL.getOrgDomainUrl().toExternalForm();
    System.debug('orgDomain: ' + orgDomain);

    String orgPrefix = '';
    Pattern domainPattern = Pattern.compile('https://([a-zA-Z0-9-]+)\\.');
    Matcher domainMatcher = domainPattern.matcher(orgDomain);
    if (domainMatcher.find()) {
        orgPrefix = domainMatcher.group(1);
    }

    // Find all image tags
    Pattern imgPattern = Pattern.compile('(?is)<img[^>]*?src=["\']([^"\']+)["\'][^>]*?>');
    Matcher matcher = imgPattern.matcher(htmlBody);
    Integer counter = 0;

    while (matcher.find()) {
        String imgUrl = matcher.group(1);
        if (String.isBlank(imgUrl)) continue;

        System.debug('imgUrl: ' + imgUrl);

        // Only handle internal org images
        if (!imgUrl.contains(orgPrefix)) {
            continue;
        }

        try {
            counter++;

            // --- 1st request ---
            HttpRequest req = new HttpRequest();
            req.setEndpoint(imgUrl);
            req.setMethod('GET');
            req.setTimeout(60000);
            req.setHeader('Authorization', 'Bearer ' + UserInfo.getSessionId());
            req.setHeader('Cookie', 'sid=' + UserInfo.getSessionId());

            Http http = new Http();
            HttpResponse resp = http.send(req);

            // --- Handle redirect (302 Found) ---
            if (resp.getStatusCode() == 302) {
                String redirectUrl = resp.getHeader('Location');
                if (!String.isBlank(redirectUrl)) {
                    System.debug('Following redirect to: ' + redirectUrl);

                    HttpRequest followReq = new HttpRequest();
                    followReq.setEndpoint(redirectUrl);
                    followReq.setMethod('GET');
                    followReq.setTimeout(60000);
                    followReq.setHeader('Authorization', 'Bearer ' + UserInfo.getSessionId());
                    followReq.setHeader('Cookie', 'sid=' + UserInfo.getSessionId());

                    resp = http.send(followReq);
                }
            }

            if (resp.getStatusCode() == 200) {
                Blob imageBlob = resp.getBodyAsBlob();

                // --- Upload as public file ---
                ContentVersion cv = new ContentVersion();
                cv.Title = 'PublicImage_' + counter;
                cv.PathOnClient = 'PublicImage_' + counter + '.png';
                cv.VersionData = imageBlob;
                insert cv;

                ContentDistribution cd = new ContentDistribution();
                cd.ContentVersionId = cv.Id;
                cd.Name = 'PublicLink_' + counter;
                cd.PreferencesAllowViewInBrowser = true;
                cd.PreferencesAllowOriginalDownload = true;
                insert cd;

                String publicUrl = cd.DistributionPublicUrl;
                System.debug('Public URL: ' + publicUrl);

                htmlBody = htmlBody.replace(imgUrl, publicUrl);

            } else {
                System.debug('Failed to fetch image: ' + imgUrl + ' | Status: ' + resp.getStatus());
            }

        } catch (Exception e) {
            System.debug('Error processing image: ' + e.getMessage());
        }
    }

    result.put('updatedHtml', htmlBody);
    return result;
}


}