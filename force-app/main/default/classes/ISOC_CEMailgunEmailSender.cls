public  class ISOC_CEMailgunEmailSender {

    // Secret key for HMAC (store securely in Custom Metadata / Named Credential in real apps)
    private static final String SECRET_KEY = 'YourSecretKeyHere';

    @Future(Callout=true)
    public static void sendEmailBatch(Id emailBatchId) {
        // Load email batch info
        // tm updated 10.23.25 to add reply to email 
        ISOC_Chapter_Email__c batch = [
            SELECT Id, ISOC_Body__c, ISOC_From_Email__c, ISOC_Reply_To__c, ISOC_From_Name__c, ISOC_Subject__c, ISOC_Scheduled_Date_Time__c
            FROM ISOC_Chapter_Email__c 
            WHERE Id = :emailBatchId 
            LIMIT 1
        ];

        // Load recipients
        List<ISOC_Chapter_Email_Recipient__c> recipients = [
            SELECT Id, Name, ISOC_Email__c, ISOC_First_Name__c, ISOC_Last_Name__c 
            FROM ISOC_Chapter_Email_Recipient__c 
            WHERE ISOC_Chapter_Email__c = :emailBatchId
            ORDER BY CreatedDate ASC
        ];

        if (recipients.isEmpty()) {
            System.debug('No recipients found for batch ' + emailBatchId);
            return;
        }

        String chapterGroupName = getChapterGroupName();
        // Build form fields (convert Handlebars to Mailgun placeholders)
        // tm updated 10.23.25 to include reply to email 
        Map<String, Object> formFields = new Map<String, Object>{
            'from'    => batch.ISOC_From_Name__c + ' <' + batch.ISOC_From_Email__c + '>',
            'h:Reply-To'    => batch.ISOC_Reply_To__c,
            'subject' => (String) ISOC_CEMailgunService.convertHandlebarsToMailgunPlaceholders(batch.ISOC_Subject__c).get('rendered'),
            'html'    => (String) ISOC_CEMailgunService.convertHandlebarsToMailgunPlaceholders(batch.ISOC_Body__c).get('rendered')
        };

        // Build recipient variables
        // tm updated 10.23.25 to add space between first and last name 
        Map<String, Map<String, Object>> recipientVars = new Map<String, Map<String, Object>>();
        List<String> emails = new List<String>();  
        Map<String, String> userVariables = new Map<String, String>();
        for (ISOC_Chapter_Email_Recipient__c r : recipients) {
            emails.add(r.ISOC_Email__c);
            Map<String, Object> vars = new Map<String, Object>{
                'recipientName' => r.ISOC_First_Name__c + ' ' + r.ISOC_Last_Name__c,
                'firstName' => r.ISOC_First_Name__c ,
                'lastName' =>  r.ISOC_Last_Name__c,
                'chapterGroupName'  => chapterGroupName,
                'senderName'       => batch.ISOC_From_Name__c,
                'unsubscribeUrl' => getBuildUnsubscribeUrl(r.ISOC_Email__c,chapterGroupName),
                'emailBatchRecipientId' => r.Id
            };
            recipientVars.put(r.ISOC_Email__c, vars);
            userVariables.put('emailBatchRecipientId', r.Id);
        }

        // Retrieve attachments
        List<ContentDocumentLink> links = [
            SELECT ContentDocumentId 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :batch.Id
        ];
        Set<Id> docIds = new Set<Id>();
        for (ContentDocumentLink l : links) {
            docIds.add(l.ContentDocumentId);
        }
        List<ContentVersion> attachments = new List<ContentVersion>();
        if (!docIds.isEmpty()) {
            attachments = [
                SELECT Id, Title, VersionData, PathOnClient 
                FROM ContentVersion 
                WHERE ContentDocumentId IN :docIds
                AND IsLatest = true
            ];
        }

        // Chunk recipients into batches of 1000
        Integer chunkSize = 1000;
        Integer startIdx = 0;
        while (startIdx < emails.size()) {
            Integer endIdx = Math.min(startIdx + chunkSize, emails.size());

            List<String> emailChunk = new List<String>();
            for (Integer i = startIdx; i < endIdx; i++) {
                emailChunk.add(emails[i]);
            }

            Map<String, Map<String, Object>> varsChunk = new Map<String, Map<String, Object>>();
            for (String e : emailChunk) {
                varsChunk.put(e, recipientVars.get(e));
            }

            // Build and send request
            HttpRequest req = ISOC_CEMailgunService.buildMultipartRequest(
                emailChunk,
                formFields,
                varsChunk,
                userVariables,
                attachments
            );
            HttpResponse res = ISOC_CEMailgunService.doCallout(req);
            System.debug('Mailgun response: ' + res.getBody());

            startIdx = endIdx;
        }

        ISOC_Chapter_Email__c updateEmailBatch = new ISOC_Chapter_Email__c();
        updateEmailBatch.ISOC_Submitted_On__c = DateTime.now();
        updateEmailBatch.Id = emailBatchId;
        update updateEmailBatch;
    }

    private static String getChapterGroupName() {
        return [ SELECT ISOC_Community_Group_Member__r.PagesApi__Community_Group__r.Name 
               FROM ISOC_Chapter_Email_Template_Content__c 
               WHERE ISOC_Community_Group_Member__r.PagesApi__User__c = :UserInfo.getUserId()
               LIMIT 1]?.ISOC_Community_Group_Member__r.PagesApi__Community_Group__r.Name;
    }

    private static String getBuildUnsubscribeUrl(String email,String chapterName) {
        
        String urlParams = 'email=' + email + '&chapterName=' + chapterName;        
        // Build URL
        String baseUrl = 'https://dev-data.isoc.org/email/outreach/unsubscribe?';
        //String unsubscribeUrl = baseUrl + urlParams;//EncodingUtil.urlEncode(urlParams, 'UTF-8') ;
        String unsubscribeUrl = baseUrl + EncodingUtil.urlEncode(urlParams, 'UTF-8').replaceAll('\\+', '%20'); 
        return unsubscribeUrl;
    }

    // Generate a secure unsubscribe URL
    public static String getBuildSecureUnsubscribeUrl(String email, String chapterName) {

        // Step 1: Create payload with email + chapter
        String payload = email + '|' + chapterName;

        // Step 2: Generate HMAC-SHA256 hash of payload using secret key
        Blob key = Blob.valueOf(SECRET_KEY);
        Blob data = Blob.valueOf(payload);
        Blob hash = Crypto.generateMac('HmacSHA256', data, key);

        // Step 3: Convert hash to hex string
        String token = EncodingUtil.convertToHex(hash);

        // Step 4: Base64-encode the payload (to hide plain text)
        String encodedPayload = EncodingUtil.base64Encode(Blob.valueOf(payload));

        // Step 5: Build the unsubscribe URL
        String baseUrl = 'https://dev-data.isoc.org/email/outreach/unsubscribe?';
        String unsubscribeUrl = baseUrl + 'data=' + EncodingUtil.urlEncode(encodedPayload, 'UTF-8') 
                                         + '&token=' + EncodingUtil.urlEncode(token, 'UTF-8');

        return unsubscribeUrl;
    }
}