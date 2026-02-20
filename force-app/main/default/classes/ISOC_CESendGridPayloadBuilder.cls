/**
* @File Name : ISOC_CESendGridPayloadBuilder.cls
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

public class ISOC_CESendGridPayloadBuilder {
    
    private ISOC_Chapter_Email__c emailBatch;
    private List<ISOC_Chapter_Email_Recipient__c> recipients;
    private List<ISOC_CESendGridPayload.Personalization> personalizations = new List<ISOC_CESendGridPayload.Personalization>();
    private List<ISOC_CESendGridPayload.EmailContent> content = new List<ISOC_CESendGridPayload.EmailContent>();
    private List<ISOC_CESendGridPayload.EmailAttachment> attachments = null;
    private ISOC_CESendGridPayload.ASMSettings asm = new ISOC_CESendGridPayload.ASMSettings();
    private ISOC_CESendGridPayload.MailSettings mailSettings = new ISOC_CESendGridPayload.MailSettings();
  private ISOC_CESendGridPayload.EmailParticipant fromAddress = null;

    public ISOC_CESendGridPayloadBuilder withEmailBatch(ISOC_Chapter_Email__c batch, List<ISOC_Chapter_Email_Recipient__c> recipients) {
        this.emailBatch = batch;
        this.recipients = recipients;
        initializeASMSettings();
        initializeMailSettings();
        buildContent();
        buildPersonalizations();
        buildAttachments();
        return this;
    }

    public ISOC_CESendGridPayload build() {
        ISOC_CESendGridPayload payload = new ISOC_CESendGridPayload();
        payload.fromAddress = new ISOC_CESendGridPayload.EmailParticipant(emailBatch.ISOC_From_Email__c, emailBatch.ISOC_From_Name__c);
        payload.reply_to = new ISOC_CESendGridPayload.EmailParticipant(emailBatch.ISOC_Reply_To__c, 'ISOC');
        payload.subject = emailBatch.ISOC_Subject__c;
        payload.content = this.content;
        payload.personalizations = this.personalizations;
        payload.attachments = this.attachments;
        payload.custom_args = new Map<String, String>{ 'emailBatchId' => emailBatch.Id };
        //payload.asm = this.asm;
        payload.mailSettings = this.mailSettings;
    Long sentAt = getSendAtTimestamp();
    if( sentAt != null ) {
      payload.sent_at = sentAt;
    }
        
        
        return payload;
    }

    private String getBuildUnsubscribeUrl(String email,String chapterName) {

        
        String urlParams = 'email=' + email + '&chapterName=' + chapterName;
        /*
        // Generate HMAC-SHA256 signature
        String secretKey = 'YOUR_SECRET_KEY'; // Store securely in Protected Custom Settings
        Blob mac = Crypto.generateMac('HmacSHA256', Blob.valueOf(params), Blob.valueOf(secretKey));
        String signature = EncodingUtil.convertToHex(mac); */

        // Build URL
        String baseUrl = 'http://isoc-sf-sendgrid-integration-qxrtul.5sc6y6-2.usa-e2.cloudhub.io/unsubscribe?';
        String unsubscribeUrl = baseUrl + EncodingUtil.urlEncode(urlParams, 'UTF-8').replace('+', '%20');
        //String unsubscribeUrl = baseUrl + urlParams;//EncodingUtil.urlEncode(urlParams, 'UTF-8') ;
        return unsubscribeUrl;
    }

    private void buildPersonalizations() {
        String chapterGroupName = getChapterGroupName();        
    Map<String, String> substitutions = new Map<String, String>();
    //List<ISOC_CESendGridPayload.Personalization> personalizations = new List<ISOC_CESendGridPayload.Personalization>();
    for (ISOC_Chapter_Email_Recipient__c recipient : recipients ) {
      String fullName = (recipient.ISOC_First_Name__c != null ? recipient.ISOC_First_Name__c : '') + ' ' + 
                (recipient.ISOC_Last_Name__c != null ? recipient.ISOC_Last_Name__c : '');
            String recipientEmail = recipient.ISOC_Email__c;
      fullName = fullName.trim();            
      substitutions = new Map<String, String>{
        '{{recipientName}}' => fullName,
        '{{senderName}}' => emailBatch.ISOC_From_Name__c,
                '{{recipientEmail}}' => recipientEmail,
                '{{firstName}}' => recipient.ISOC_First_Name__c,
                '{{lastName}}' => recipient.ISOC_Last_Name__c,
                '{{unsubscribeUrl}}' => getBuildUnsubscribeUrl(recipientEmail,chapterGroupName),
        '{{chapterGroupName}}' => chapterGroupName
      };
      personalizations.add(new ISOC_CESendGridPayload.Personalization(recipient.ISOC_Email__c, fullName, recipient.Id,substitutions));
    }
    }

    private Map<String, String> createSubstitutions(ISOC_Chapter_Email_Recipient__c recipient) {
        return new Map<String, String>{
            '{{recipientName}}' => recipient.Name,
            '{{senderName}}' => emailBatch.ISOC_From_Name__c,
            '{{chapterGroupName}}' => getChapterGroupName()
        };
    }

    private void buildContent() {        
        String emailBodyWithHeaderAndFooter = ISOC_CEOutreachEmailBatchHandler.includeHeaderAndFooterInEmail(emailBatch.ISOC_Body__c,getChapterGroupName(),emailBatch.ISOC_Email_Type__c);
        content.add(new ISOC_CESendGridPayload.EmailContent('text/html',emailBodyWithHeaderAndFooter.replace('http://www.example.com', '{{unsubscribeUrl}}') ));
    }

    private void buildAttachments() {
    List<ISOC_CESendGridPayload.EmailAttachment> tempAttachments = getEmailAttachments(emailBatch.Id);
    if( tempAttachments != null && (tempAttachments.size() > 0) ){
      attachments = new List<ISOC_CESendGridPayload.EmailAttachment>();
      attachments.addAll(tempAttachments);
    }
        
    }

    private void initializeASMSettings() {
        asm.group_id = ISOC_CESendGridEmailService1.ASM_GROUP_ID;
        asm.groups_to_display = new List<Integer>{ ISOC_CESendGridEmailService1.ASM_GROUP_ID };
    }

    private void initializeMailSettings() {
        mailSettings.sandbox_mode = new ISOC_CESendGridPayload.SandboxMode();
    mailSettings.sandbox_mode.enable = ISOC_CESendGridEmailService1.SANDBOX_MODE_ENABLED;
    }

    private Long getSendAtTimestamp() {
        return emailBatch.ISOC_Scheduled_Date_Time__c != null ? 
            emailBatch.ISOC_Scheduled_Date_Time__c.getTime() / 1000 : null;
    }

    private String getChapterGroupName() {
        return [SELECT ISOC_Community_Group_Member__r.PagesApi__Community_Group__r.Name 
               FROM ISOC_Chapter_Email_Template_Content__c 
               WHERE ISOC_Community_Group_Member__r.PagesApi__User__c = :UserInfo.getUserId()
               LIMIT 1]?.ISOC_Community_Group_Member__r.PagesApi__Community_Group__r.Name;
    }

  
  public static List<ISOC_CESendGridPayload.EmailAttachment> getEmailAttachments(String linkedEntityId) {
        List<ISOC_CESendGridPayload.EmailAttachment> emailAttachments = new List<ISOC_CESendGridPayload.EmailAttachment>();

        // Query to get the ContentDocumentId associated with the LinkedEntityId
        ContentDocumentLink[] contentLinks = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :linkedEntityId];

        if (contentLinks.isEmpty()) {
            System.debug('No files found for the specified LinkedEntityId.');
            return emailAttachments; // Return empty list if no files found
        }

        // Iterate over ContentDocumentLinks to retrieve file content
        for (ContentDocumentLink contentLink : contentLinks) {
            String contentDocumentId = contentLink.ContentDocumentId;

            // Query to get the ContentVersion and the file content
            ContentVersion contentVersion = [SELECT VersionData, Title, PathOnClient FROM ContentVersion WHERE ContentDocumentId = :contentDocumentId LIMIT 1];

            // Get the file content as a Blob
            Blob fileContent = contentVersion.VersionData;

            // Convert the Blob to a Base64-encoded string
            String base64FileContent = EncodingUtil.base64Encode(fileContent);
            // Get the filename (if PathOnClient is full path, we extract the filename part)
            String filename = contentVersion.Title != null ? contentVersion.Title : contentVersion.PathOnClient.substringAfterLast('/');
            // Create an EmailAttachment object
            ISOC_CESendGridPayload.EmailAttachment attachment = new ISOC_CESendGridPayload.EmailAttachment(
                base64FileContent, // Base64-encoded file content
                filename, // Filename from the ContentVersion
                'application/octet-stream', // MIME type (adjust based on file type)
                'attachment' // Disposition type (set to 'attachment')
            );

            // Add the attachment to the list
            emailAttachments.add(attachment);
        }

        return emailAttachments; // Return the populated list of attachments
    }
}