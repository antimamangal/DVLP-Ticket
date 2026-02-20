/**
* @File Name : ISOC_CESendGridEmailService1.cls
* @Description :
* @Author :
* @Last Modified By : Tolu McCary
* @Last Modified On : Sept 30, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | March 6, 2025 |   | Initial Version
**/

public class ISOC_CESendGridEmailService1 {
    
    private static final Integer MAX_PERSONALIZATIONS_PER_REQUEST = 1000;
  	private static final String NAMED_CREDENTIAL = 'SendGrid';
    private static final String API_PATH = '/v3/mail/send';
  	private static final String SENDGRID_API_URL = 'https://api.sendgrid.com/v3/mail/send';
    private static final String SENDGRID_API_KEY = '';  // Store securely via Named Credential or Custom Metadata
    public static final Integer ASM_GROUP_ID = 30364;
    public static final Boolean SANDBOX_MODE_ENABLED = false;


    @Future(Callout=true)
    public static void sendPersonalizedEmail(String emailBatchId) {
        try {
            ISOC_Chapter_Email__c emailBatch = [SELECT Id, ISOC_Body__c,ISOC_Reply_To__c, ISOC_From_Email__c, ISOC_From_Name__c, ISOC_Subject__c, ISOC_Scheduled_Date_Time__c,ISOC_Email_Type__c
               FROM ISOC_Chapter_Email__c 
               WHERE Id = :emailBatchId 
               LIMIT 1];
         System.debug('emailBatch: '+emailBatch);
            if(emailBatch == null) throw new AuraHandledException('Email batch not found');
            
            List<ISOC_Chapter_Email_Recipient__c> allRecipients = 
                [SELECT Id, Name, ISOC_Email__c, ISOC_First_Name__c, ISOC_Last_Name__c 
               FROM ISOC_Chapter_Email_Recipient__c 
               WHERE ISOC_Chapter_Email__c = :emailBatchId
               ORDER BY CreatedDate ASC];
            System.debug('allRecipients: '+allRecipients.size());
            // Process in chunks of MAX_PERSONALIZATIONS_PER_REQUEST
            for(Integer i = 0; i < allRecipients.size(); i += MAX_PERSONALIZATIONS_PER_REQUEST) {
                List<ISOC_Chapter_Email_Recipient__c> subList = new List<ISOC_Chapter_Email_Recipient__c>();
                //List<ISOC_Chapter_Email_Recipient__c> recipientsChunk = allRecipients.subList(i, endIndex);
        // Add items manually since subList doesn't work
        for (Integer j = i; j < Math.min(i + MAX_PERSONALIZATIONS_PER_REQUEST, allRecipients.size()); j++) {
            subList.add(allRecipients[j]);
        }
                
                ISOC_CESendGridPayload payload = new ISOC_CESendGridPayloadBuilder()
                    .withEmailBatch(emailBatch, subList)
                    .build();
                String jsonPayload = JSON.serializePretty(payload,true).replace('fromAddress', 'from').replace('mailSettings','mail_settings');
                System.debug(jsonPayload);
                               
                
                sendEmailRequestAsync(jsonPayload);
                ISOC_Chapter_Email__c updateEmailBatch = new ISOC_Chapter_Email__c();
                updateEmailBatch.ISOC_Submitted_On__c = DateTime.now();
                updateEmailBatch.Id = emailBatchId;
                update updateEmailBatch;
            }
        } catch(Exception e) {
            System.debug(LoggingLevel.ERROR, e.getMessage());
            throw e;
        }
    }


    
    private static void sendEmailRequestAsync(String payload) {
        sendEmail(payload);
    }

  

    public static HttpResponse sendEmail(String payload) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(SENDGRID_API_URL);
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + SENDGRID_API_KEY);
        req.setHeader('Content-Type', 'application/json');
        req.setBody(payload);
        
        // Send the request
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        // Check the response status
        if (res.getStatusCode() == 200 || res.getStatusCode() == 202 ) {
            System.debug('Email sent successfully!');
        } else {
            System.debug('Failed to send email: ' + res.getStatusCode() + ' - ' + res.getBody());
        }
        return res;
    }

    private static void handleResponse(HttpResponse res) {
        if(res.getStatusCode() != 200) {
            throw new AuraHandledException('API Error: ' + res.getStatusCode() + ' - ' + res.getBody());
        }
    }
}