/**
* @File Name : ISOC_CEOutreachEmailBatchHandler.cls
* @Description :
* @Author :
* @Last Modified By : Tolu McCary
* @Last Modified On : Oct 7, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | February 5, 2025 |   | Initial Version
**/

// tm added without sharing until permissions are resolved
public without sharing class ISOC_CEOutreachEmailBatchHandler {
    
    @AuraEnabled(cacheable=true)
    public static Map<String,Object> getChapterLeaderInfo(Integer pageSize,String emailBatchId) {
        Map<String,Object> chapterLeaderMap = new Map<String,Object>();
        try {
            
            System.debug('User Id: '+UserInfo.getUserId());
            // Retrieve your chapter email settings custom metadata record 
            ISOC_Chapter_Email_Settings__mdt emailSetting = ISOC_Chapter_Email_Settings__mdt.getInstance('Chapter_Email_Setting');

            PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
            System.debug('chapterLeader: '+chapterLeader);
            chapterLeaderMap.put('Name',chapterLeader.PagesApi__Display_Name__c);           
            String fromEmail = null;
            if (emailSetting != null) {
                fromEmail = emailSetting.From_Email__c;
            }
            chapterLeaderMap.put('Email',fromEmail);
            chapterLeaderMap.put('chapterGroupName',chapterLeader.PagesApi__Community_Group__r.Name);
            chapterLeaderMap.put('communityGroupId',chapterLeader.PagesApi__Community_Group__c);            
            chapterLeaderMap.put('Position',chapterLeader.FS_Positions__c);
            chapterLeaderMap.put('Role',chapterLeader.PagesApi__Role__c); 
            
            // 10.23.25 tm added the below to define chapter leader email as back up for Reply To
            chapterLeaderMap.put('LeaderEmail',chapterLeader.PagesApi__Email__c);

            String chapterEmailStatus = 'NEW';
            List<ISOC_Chapter_Email__c> emailBatches = null;
            if( emailBatchId != null ) {
                emailBatches = [select ISOC_Status__c,ISOC_Email_Type__c,ISOC_From_Email__c,ISOC_From_Name__c,ISOC_Reply_To__c,ISOC_Subject__c,ISOC_Body__c,ISOC_Is_RTL__c,ISOC_Is_Preview__c,ISOC_Body_Draft__c
                from ISOC_Chapter_Email__c where Id=:emailBatchId ] ;
                chapterEmailStatus = emailBatches.get(0).ISOC_Status__c;
                System.debug('chapterEmailStatus'+chapterEmailStatus);
            }            
            
            System.debug('emailBatchId: '+emailBatchId+' and chapterEmailStatus: '+chapterEmailStatus + ' and chapterLeader.PagesApi__Community_Group__c: '+chapterLeader.PagesApi__Community_Group__c);
            if( chapterEmailStatus != null && chapterEmailStatus != 'NEW'  ) {                
                if( emailBatches != null && emailBatches.size() > 0 ){
                    chapterLeaderMap.put('Subject',emailBatches.get(0).ISOC_Subject__c); 
                    chapterLeaderMap.put('ReplyTo',emailBatches.get(0).ISOC_Reply_To__c); 
                    chapterLeaderMap.put('EmailType',emailBatches.get(0).ISOC_Email_Type__c); 
                    String bodyToLoad = emailBatches.get(0).ISOC_Body_Draft__c;
                    if(String.isBlank(bodyToLoad)){
                        bodyToLoad = emailBatches.get(0).ISOC_Body__c;
                    }
                    chapterLeaderMap.put('emailTemplate', bodyToLoad);
                    chapterLeaderMap.put('fileDetails', getFilesByLinkedEntityId(emailBatchId));
                    chapterLeaderMap.put('Name',emailBatches.get(0).ISOC_From_Name__c);
                    chapterLeaderMap.put('isRTL',emailBatches.get(0).ISOC_Is_RTL__c);
                    chapterLeaderMap.put('isPreview', emailBatches.get(0).ISOC_Is_Preview__c);
                    chapterLeaderMap.put('status', emailBatches.get(0).ISOC_Status__c);
                }
            }else{
                chapterLeaderMap.put('emailTemplate',getEmailTemplate(chapterLeader.PagesApi__Community_Group__c,null));
                chapterLeaderMap.put('ReplyTo',chapterLeader.PagesApi__Community_Group__r.PagesApi__Email__c); 
            }
            chapterLeaderMap.put('totalOptOutMembers',fetchOptOutCommunityGroupMembersCount(chapterLeader.PagesApi__Community_Group__r.Name)); 
            //List<ISOC_CEOutreachEmailBatchHandler.PersonWrapper> members =  fetchCommunityGroupMembers(pageSize,1,chapterLeader.PagesApi__Community_Group__r.Name,null);
            //chapterLeaderMap.put('contacts', members );  
            //chapterLeaderMap.put('totalRecords',fetchCommunityGroupMembersCount(chapterLeader.PagesApi__Community_Group__r.Name));  
            
            
            //List<ISOC_OutreachEmailBatchHandler.PersonWrapper> applicants =  fetchApplicants(pageSize,1,chapterLeader.PagesApi__Community_Group__r.Name,null);
            //chapterLeaderMap.put('applicants', applicants);  
            chapterLeaderMap.put('totalMemberRecords',fetchCommunityGroupMembersCount(chapterLeader.PagesApi__Community_Group__r.Name));  
            chapterLeaderMap.put('totalApplicantRecords',fetchApplicantsCount(chapterLeader.PagesApi__Community_Group__r.Name));  

            // added by tm 10.24.25
            chapterLeaderMap.put('totalActiveMemberCount',getActiveCommunityGroupMembersCount(chapterLeader.PagesApi__Community_Group__r.Name)); 

                      
            
            return chapterLeaderMap;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage()+ ' Line: '+e.getLineNumber() + ' and Trace: '+e.getStackTraceString());
        }
    }

    
    @AuraEnabled
    public static List<ISOC_CEOutreachEmailBatchHandler.PersonWrapper> fetchCommunityGroupMembers(Integer pageSize, Integer pageNumber,String chapterGroupName,String searchTerm, String emailType, String sortBy, String sortDirection, String roleFilter) {
        try {
            System.debug('pageSize: '+pageSize);
            System.debug('emailType: '+emailType);

            // Default to Promotional if null
            if (String.isBlank(emailType)) {
                emailType = 'Promotional';
            }

            Integer offset = (pageNumber - 1) * pageSize;
            Id currentUserId = UserInfo.getUserId();
            String baseQuery = 'SELECT Id, PagesApi__Display_Name__c, PagesApi__Email__c,PagesApi__Role__c,FS_Start_Date__c,FS_Grace_Period_End_Date__c,ISOC_Promotional_Email_Opt_Out__c, FS_End_Date__c FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Is_Active__c = true AND PagesApi__Community_Group__r.Name = :chapterGroupName';

            // Add opt-out filter only for Promotional emails
            if (emailType == 'Promotional') {
                baseQuery += ' AND ISOC_Promotional_Email_Opt_Out__c = false';
            }

            // Add search condition if provided
            if (String.isNotBlank(searchTerm)) {
                String searchCondition = '%' + searchTerm + '%';
                baseQuery += ' AND (PagesApi__Display_Name__c LIKE :searchCondition OR PagesApi__Email__c LIKE :searchCondition)';
            }

            // Filter to non-Member roles (officers) if requested
            if (roleFilter == 'officers') {
                baseQuery += ' AND PagesApi__Role__c != \'Member\'';
            }
            
            String orderField = 'PagesApi__Display_Name__c';
            if (sortBy == 'email') {
                orderField = 'PagesApi__Email__c';
            } else if (sortBy == 'role') {
                orderField = 'PagesApi__Role__c';
            } else if (sortBy == 'gracePeriod') {
                orderField = 'FS_Grace_Period_End_Date__c';
            } else if (sortBy == 'startDate') {
                orderField = 'FS_Start_Date__c';
            } else if (sortBy == 'termDate') {
                orderField = 'FS_End_Date__c';
            }
            String orderDir = (String.isNotBlank(sortDirection) && sortDirection.toLowerCase() == 'desc') ? 'DESC' : 'ASC';
            baseQuery += ' ORDER BY ' + orderField + ' ' + orderDir + ' NULLS LAST LIMIT :pageSize OFFSET :offset';
            
            return buildResponse(Database.query(baseQuery));
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage()+ ' Line: '+e.getLineNumber() + ' and Trace: '+e.getStackTraceString());
        }
    }

     @AuraEnabled
    public static List<ISOC_CEOutreachEmailBatchHandler.PersonWrapper> fetchApplicants(Integer pageSize, Integer pageNumber,String chapterGroupName,String searchTerm, String sortBy, String sortDirection) {
        try {
            System.debug('pageSize: '+pageSize);
            Integer offset = (pageNumber - 1) * pageSize;
            String baseQuery = 'SELECT Id,ISOC_Contact__r.HasOptedOutOfEmail, ISOC_Contact__c,ISOC_Contact__r.Role__c,ISOC_Contact__r.Name, ISOC_Contact__r.Email, ISOC_Term_Grace_Period_End_Date__c,ISOC_Term_End_Date__c FROM ISOC_Group_Application__c where ISOC_Declined_Date__c = null and ISOC_Community_Group__r.Name=:chapterGroupName and ISOC_Status__c=\'Pending\'';
            if (searchTerm != null) {
                String searchCondition = '%'+searchTerm+'%';
                baseQuery += ' and (ISOC_Contact__r.Name like :searchCondition OR ISOC_Contact__r.Email LIKE :searchCondition)';
            }
            String orderField = 'ISOC_Contact__r.Name';
            if (sortBy == 'email') {
                orderField = 'ISOC_Contact__r.Email';
            } else if (sortBy == 'role') {
                orderField = 'ISOC_Contact__r.Role__c';
            } else if (sortBy == 'gracePeriod') {
                orderField = 'ISOC_Term_Grace_Period_End_Date__c';
            } else if (sortBy == 'termDate') {
                orderField = 'ISOC_Term_End_Date__c';
            }
            String orderDir = (String.isNotBlank(sortDirection) && sortDirection.toLowerCase() == 'desc') ? 'DESC' : 'ASC';
            baseQuery += ' ORDER BY ' + orderField + ' ' + orderDir + ' NULLS LAST LIMIT :pageSize OFFSET :offset';
            List<ISOC_Group_Application__c> groupApplications = Database.query(baseQuery);
                                   
            return buildResponse(groupApplications);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage()+ ' Line: '+e.getLineNumber() + ' and Trace: '+e.getStackTraceString());
        }
    }

    /*@AuraEnabled(cacheable=true)
    public static List<Contact> fetchContacts(Integer pageSize, Integer pageNumber) {
        Integer offset = (pageNumber - 1) * pageSize;
        return [SELECT Id, FirstName,LastName, Email FROM Contact ORDER BY Name LIMIT :pageSize OFFSET :offset];
    }*/

    @AuraEnabled(cacheable=true)
    public static Integer fetchCommunityGroupMembersCount(String chapterGroupName) {
        return [SELECT count() FROM PagesApi__Community_Group_Member__c
        where PagesApi__Is_Active__c = true and PagesApi__Community_Group__r.Name=:chapterGroupName
         ];
    }

    @AuraEnabled
    public static Integer fetchFilteredMembersCount(String chapterGroupName, String searchTerm, String emailType, String roleFilter) {
        String baseQuery = 'SELECT count() FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Is_Active__c = true AND PagesApi__Community_Group__r.Name = :chapterGroupName';
        if (String.isNotBlank(emailType) && emailType == 'Promotional') {
            baseQuery += ' AND ISOC_Promotional_Email_Opt_Out__c = false';
        }
        if (String.isNotBlank(searchTerm)) {
            String searchCondition = '%' + searchTerm + '%';
            baseQuery += ' AND (PagesApi__Display_Name__c LIKE :searchCondition OR PagesApi__Email__c LIKE :searchCondition)';
        }
        if (roleFilter == 'officers') {
            baseQuery += ' AND PagesApi__Role__c != \'Member\'';
        }
        return Database.countQuery(baseQuery);
    }

    @AuraEnabled(cacheable=true)
    public static Integer fetchOptOutCommunityGroupMembersCount(String chapterGroupName) {
        return [SELECT count() FROM PagesApi__Community_Group_Member__c 
        where PagesApi__Is_Active__c = true and ISOC_Promotional_Email_Opt_Out__c = true and PagesApi__Community_Group__r.Name=:chapterGroupName ];
    }

    @AuraEnabled(cacheable=true)
    public static Integer fetchApplicantsCount(String chapterGroupName) {
        return [SELECT count() FROM ISOC_Group_Application__c
            where ISOC_Declined_Date__c = null and ISOC_Community_Group__r.Name=:chapterGroupName and  ISOC_Status__c='Pending'  ];
    }

    @AuraEnabled
    public static Integer fetchFilteredApplicantsCount(String chapterGroupName, String searchTerm) {
        String baseQuery = 'SELECT count() FROM ISOC_Group_Application__c WHERE ISOC_Declined_Date__c = null AND ISOC_Community_Group__r.Name = :chapterGroupName AND ISOC_Status__c = \'Pending\'';
        if (String.isNotBlank(searchTerm)) {
            String searchCondition = '%' + searchTerm + '%';
            baseQuery += ' AND (ISOC_Contact__r.Name LIKE :searchCondition OR ISOC_Contact__r.Email LIKE :searchCondition)';
        }
        return Database.countQuery(baseQuery);
    }

    // added by tm 10.24.25 to define total active cgm count
    @AuraEnabled(cacheable=true)
    public static Integer getActiveCommunityGroupMembersCount(String chapterGroupName) {
        return [SELECT count() FROM PagesApi__Community_Group_Member__c 
        where PagesApi__Is_Active__c = true and PagesApi__Community_Group__r.Name=:chapterGroupName
         ];
    }

    private static void deleteEmailBatchRecepients(String batchId) {

        // Delete child recipients first
        List<ISOC_Chapter_Email_Recipient__c> recipients = [
            SELECT Id
            FROM ISOC_Chapter_Email_Recipient__c
            WHERE ISOC_Chapter_Email__c = :batchId
        ];
        
        if(!recipients.isEmpty()) {
            delete recipients;
        }

    }
    @AuraEnabled
    public static String deleteEmailBatchAndRelated(String batchId) {
        // Delete child recipients first
        deleteEmailBatchRecepients(batchId);

        // Delete related files
        List<ContentDocumentLink> cdLinks = [
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :batchId
        ];

        Set<Id> contentDocumentIds = new Set<Id>();
        for(ContentDocumentLink cdl : cdLinks) {
            contentDocumentIds.add(cdl.ContentDocumentId);
        }

        if(!contentDocumentIds.isEmpty()) {
            List<ContentDocument> filesToDelete = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN :contentDocumentIds
            ];
            delete filesToDelete;
        }

        // Finally delete the parent batch
        ISOC_Chapter_Email__c batchToDelete = [
            SELECT Id
            FROM ISOC_Chapter_Email__c
            WHERE Id = :batchId
        ];
        delete batchToDelete;

        return 'success';

    }

    @AuraEnabled
    public static string sendEmail(Map<String,Object> emailData ){
        String responseString = JSON.serialize(emailData);
        try {  

            String emailBatchId = insertOutreachEmailBatch(emailData); 
            System.debug('Status: '+convertToString(emailData.get('status')));            
            
            Boolean isTestSend = Boolean.valueOf(emailData.get('isTestSend'));
            
            if( !(convertToString(emailData.get('status')) == 'Draft') ){
                //ISOC_CESendGridEmailService.sendPersonalizedEmail(emailBatchId);           
                //ISOC_CESendGridEmailService1.sendPersonalizedEmail(emailBatchId);  
                //ISOC_CEMailgunEmailSender.sendEmailBatch(emailBatchId); 
                String chapterName = (String) emailData.get('chapterName');
                sendBulkEmailRequestToMailgun(emailBatchId,chapterName); 
                
            } else if (isTestSend) {
                 // For Test Send: Use existing clone functionality (handles OneDrive)
                 ISOC_Chapter_Email__c clonedBatch = cloneEmailBatch(emailBatchId);
                 
                 // Update Clone to be Processed/Test
                 clonedBatch.ISOC_Status__c = 'Processed';
                 clonedBatch.ISOC_Is_Preview__c = true;
                 clonedBatch.Parent_Chapter_Email__c = emailBatchId; // Link validation to parent
                 update clonedBatch;

                 // Generate Test Recipient(s) for the Clone (Since we skipped inserting on Draft)
                 String audience = convertToString(emailData.get('audience'));
                 if('applicants'.equals(audience)) {
                        List<ISOC_Group_Application__c> applications = getApplicantRecipients(emailData, clonedBatch);
                        if(applications.size() > 0) {
                            insertApplicantRecipients(applications, clonedBatch);
                        }
                 } else {
                        List<PagesApi__Community_Group_Member__c> contacts = getMemberRecipients(emailData, clonedBatch);
                        if(contacts.size() > 0) {
                            insertRecipients(contacts, clonedBatch, emailData);
                        }
                 }



                 String chapterName = (String) emailData.get('chapterName');
                 
                 // Send the CLONED batch ASYNC (Copy Files -> Send Email)
                 // sendBulkEmailRequestToMailgun(clonedBatch.Id, chapterName);
                 System.enqueueJob(new ISOC_CEAsyncTestSend(emailBatchId, clonedBatch.Id, chapterName));
                 
                 // Return the ORIGINAL batch ID so UI stays on draft
                 // No change to responseString needed as it contains original data
            }

        } catch (Exception e) {
            System.debug(e.getMessage() + ' ' + e.getLineNumber() + ' ' + e.getCause() + ' ' + e.getStackTraceString());
            throw new AuraHandledException(e.getMessage() + ' ' + e.getLineNumber() + ' ' + e.getCause() + ' ' + e.getStackTraceString());
        }
        return responseString;
    }

    @Future(Callout=true)
    private static void sendBulkEmailRequestToMailgun(String emailBatchId, String chapterGroupName) {
        sendBulkEmailRequestToMailgunSync(emailBatchId, chapterGroupName);
    }
    
    private static void sendBulkEmailRequestToMailgunSync(String emailBatchId, String chapterGroupName) {
        // Construct JSON payload
        Map<String, Object> payload = new Map<String, Object>{
            'emailBatchId' => emailBatchId,
            'chapterGroupName' => chapterGroupName
        };
        String requestBody = JSON.serialize(payload);
        ISOC_Chapter_Email_Settings__mdt emailSetting = ISOC_Chapter_Email_Settings__mdt.getInstance('Chapter_Email_Setting');
        // Initialize the HTTP request
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:ISOC_CE_Muleosft_Mailgun_API_NC/email/outreach/api/send/email?sfEnv='+emailSetting.env__c);
        req.setMethod('POST');
        req.setTimeout(120000);
        req.setHeader('Content-Type', 'application/json');
        req.setBody(requestBody);

        // Send the request and handle response
        Http http = new Http();
        HTTPResponse res;
        String responseBody;

        try {
            res = http.send(req);
            Integer statusCode = res.getStatusCode();

            if (statusCode >= 200 && statusCode < 300) {
                responseBody = res.getBody();
                System.debug('✅ Mailgun request successful. Response: ' + responseBody);
            } else {
                System.debug('⚠️ Mailgun request failed. Status: ' + statusCode + ' | Body: ' + res.getBody());
                // Optionally throw an exception or handle retry
                throw new CalloutException('Mailgun request failed with status ' + statusCode);
            }
        } catch (Exception e) {
            System.debug('❌ Error sending Mailgun request: ' + e.getMessage());
            throw e; // Or handle gracefully
        }
    }


    private static String insertOutreachEmailBatch(Map<String,Object> emailData){
        System.debug(emailData);

        ISOC_Chapter_Email__c outreachEmail = createOrUpdateEmail(emailData);

        String audience = convertToString(emailData.get('audience'));

        if(!Boolean.valueOf(emailData.get('isTestSend'))) {
            if('applicants'.equals(audience)) {
                List<ISOC_Group_Application__c> applications = getApplicantRecipients(emailData, outreachEmail);
                System.debug('Number of applicant recipients: '+applications.size());
                if(applications.size() > 0) {
                    insertApplicantRecipients(applications, outreachEmail);
                }
            } else {
                List<PagesApi__Community_Group_Member__c> contacts = getMemberRecipients(emailData, outreachEmail);
                System.debug('Number of member recipients: '+contacts.size());
                if(contacts.size() > 0) {
                    insertRecipients(contacts, outreachEmail, emailData);
                }
            }
        }
        
        //handleFiles(emailData, outreachEmail.Id);

        // Step 4: Handle inline images from HTML body
        //handleInlineImages(emailData, outreachEmail.Id);
        
        return outreachEmail.Id;
    }

    @TestVisible
    private static void handleInlineImages(Map<String, Object> emailData, Id parentId) {
        if (!emailData.containsKey('inlineImages')) {
            System.debug('No inline images found.');
            return;
        }

        List<Object> inlineImages = (List<Object>) emailData.get('inlineImages');
        if (inlineImages.isEmpty()) {
            System.debug('Inline images list is empty.');
            return;
        }

        System.debug('Processing ' + inlineImages.size() + ' inline images...');

        for (Object imgObj : inlineImages) {
            Map<String, Object> img = (Map<String, Object>) imgObj;

            String fileName = (String) img.get('name');
            String base64Data = (String) img.get('base64Data');
            String contentType = (String) img.get('contentType');

            System.debug('Uploading inline image: ' + fileName + ' (' + contentType + ')');

            try {
                
                // Calculate size as Long safely
                Long totalSize = (Long) Integer.valueOf(base64Data.length());

                // Call your upload method
                ISOC_CEUploadChunkResponse response = ISOC_CECloudStorageController.uploadChunk(
                    null,
                    base64Data,
                    0,                  // startByte
                    base64Data.length(), // endByte
                    totalSize,
                    'ISOC_Chapter_Email__c',
                    parentId,
                    fileName
                );

                System.debug('Inline image uploaded successfully: ' + JSON.serialize(response));
            } catch (Exception e) {
                System.debug('❌ Error uploading inline image ' + fileName + ': ' + e.getMessage());
            }
        }
    }


   
    @AuraEnabled
    public static String createNewChapterEmailRecord() {
        ISOC_Chapter_Email__c email = new ISOC_Chapter_Email__c();
        email.ISOC_Status__c='New';

        // List<PagesApi__Community_Group_Member__c> chapterLeaders = [SELECT PagesApi__Community_Group__c FROM PagesApi__Community_Group_Member__c where 
        //     PagesApi__Is_Active__c = true and PagesApi__User__c = :UserInfo.getUserId() limit 1];            
        //     if( chapterLeaders.isEmpty()) {
        //         System.debug('Community group member record not fount  for user: '+UserInfo.getUserId());                
        //     }else {
        //         email.ISOC_Community_Group__c = chapterLeaders.get(0).PagesApi__Community_Group__c;
        //     }
        email.ISOC_Community_Group__c = getCommunityGroupId();

        insert email;
        return email.Id;
    } 

    private static ISOC_Chapter_Email__c createOrUpdateEmail(Map<String,Object> emailData){
        ISOC_Chapter_Email__c email = new ISOC_Chapter_Email__c();
        String emailBatchId = convertToString(emailData.get('emailBatchId'));
        if(emailBatchId != null) email.Id = emailBatchId;

        email.ISOC_Subject__c = convertToString(emailData.get('subject'));
        email.ISOC_Email_Type__c = convertToString(emailData.get('emailType'));
        String chapterName = convertToString(emailData.get('chapterName'));
        String emailBody = convertToString(emailData.get('htmlBody'));
        
        System.debug('emailBody: '+emailBody );
        Boolean isTestSendAction = Boolean.valueOf(emailData.get('isTestSend'));
        email.ISOC_Body__c = (convertToString(emailData.get('status')) == 'Draft' && !isTestSendAction)
            ? emailBody
            : includeHeaderAndFooterInEmail(emailBody, chapterName, email.ISOC_Email_Type__c);
        email.ISOC_Body_Draft__c = emailBody;
        
        email.ISOC_From_Email__c = convertToString(emailData.get('fromEmail'));
        email.ISOC_From_Name__c = convertToString(emailData.get('fromName'));
        email.ISOC_Reply_To__c = convertToString(emailData.get('replyTo'));
        email.ISOC_Status__c = convertToString(emailData.get('status'));
        email.ISOC_Is_Preview__c = (convertToString(emailData.get('isPreview')) == 'true') && !isTestSendAction;
        email.ISOC_Is_RTL__c = emailData.get('isRTL') == true || convertToString(emailData.get('isRTL')) == 'true';

        // added by tm 10.24.25
        email.ISOC_Submitted_By__c = UserInfo.getUserId();

        // Set the submitted timestamp for non-draft emails so they appear correctly sorted in history
        if(convertToString(emailData.get('status')) != 'Draft') {
            email.ISOC_Submitted_On__c = Datetime.now();
        }

        // Send to Self are saved as Processed and displayed in history
        if(email.ISOC_Is_Preview__c && email.ISOC_Status__c != 'Draft') {
            email.ISOC_Status__c = 'Processed';
        }
        
        //handleScheduledDateTime(email, emailData);
        System.debug('Email to be inserted: '+email);
        if(email.Id != null){
            update email;
        } else {
            insert email;
        }
        
        return email;
    }

    @TestVisible
    private static void handleScheduledDateTime(ISOC_Chapter_Email__c email, Map<String,Object> emailData){
        if(emailData.get('isScheduled') != null && (boolean)emailData.get('isScheduled')){
            try {
                String sendDateStr = (String) emailData.get('scheduledDate');
                String sendTimeStr = (String) emailData.get('scheduledTime');             
                if(sendDateStr != null && sendTimeStr != null){
                    email.ISOC_Scheduled_Date_Time__c = DateTime.valueOf(sendDateStr + ' ' + sendTimeStr);
                }
            } catch (Exception e) {
                System.debug('Error creating DateTime: ' + e.getMessage());
            }
        }
    }

    private static List<PagesApi__Community_Group_Member__c> getMemberRecipients(Map<String,Object> emailData, ISOC_Chapter_Email__c email){
        String recipientOptions = convertToString(emailData.get('recipientOptions'));
        String chapterName = convertToString(emailData.get('chapterName'));
        String roleFilter = convertToString(emailData.get('roleFilter'));
        List<PagesApi__Community_Group_Member__c> contacts = new List<PagesApi__Community_Group_Member__c>();

        Boolean isTestSendAction = Boolean.valueOf(emailData.get('isTestSend'));
        // 1. Extract the list of Unselected IDs from the payload
        List<Object> unselectedObj = (List<Object>) emailData.get('unselectedRows');
        Set<String> unselectedIds = new Set<String>();
        if(unselectedObj != null && !unselectedObj.isEmpty()){
            for(Object obj : unselectedObj) {
                unselectedIds.add(obj.toString());
            }
        }

        if(isTestSendAction){
             contacts = [SELECT Id, PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Email__c
                        FROM PagesApi__Community_Group_Member__c
                        WHERE PagesApi__Is_Active__c = true
                        AND PagesApi__Community_Group__r.Name=:chapterName AND PagesApi__User__c= :UserInfo.getUserId()
                        limit 1 ];
            return contacts;
        }

        if(recipientOptions == 'all'){
            String memberQuery = 'SELECT Id, PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Email__c ' +
                'FROM PagesApi__Community_Group_Member__c ' +
                'WHERE PagesApi__Is_Active__c = true AND PagesApi__Community_Group__r.Name = :chapterName';
            if (email.ISOC_Email_Type__c != 'Transactional') {
                memberQuery += ' AND ISOC_Promotional_Email_Opt_Out__c = false';
            }
            if (roleFilter == 'officers') {
                memberQuery += ' AND PagesApi__Role__c != \'Member\'';
            }
            if (!unselectedIds.isEmpty()) {
                memberQuery += ' AND Id NOT IN :unselectedIds';
            }
            contacts = Database.query(memberQuery);

        } else if(emailData.get('recipients') != null){
            contacts = fetchFilteredRecipients(emailData);
        }

        System.debug('getMemberRecipients - Final contacts count: ' + contacts.size());
        return contacts;
    }

    /**
     * @description Retrieves applicant recipients based on email data and type
     * @param emailData The email data containing recipient options and chapter info
     * @param email The email record containing email type information
     * @return List of ISOC_Group_Application__c for applicants
     */
    private static List<ISOC_Group_Application__c> getApplicantRecipients(Map<String,Object> emailData, ISOC_Chapter_Email__c email) {
        String recipientOptions = convertToString(emailData.get('recipientOptions'));
        String chapterName = convertToString(emailData.get('chapterName'));
        List<ISOC_Group_Application__c> applications = new List<ISOC_Group_Application__c>();
        Boolean isTestSendAction = Boolean.valueOf(emailData.get('isTestSend'));
        System.debug('getApplicantRecipients - recipientOptions: ' + recipientOptions + ', emailType: ' + email.ISOC_Email_Type__c);

        try {
            if(isTestSendAction){
                applications = [SELECT Id, ISOC_Contact__c, ISOC_Contact__r.Name, ISOC_Contact__r.Email,
                              ISOC_Contact__r.FirstName, ISOC_Contact__r.LastName, ISOC_Contact__r.HasOptedOutOfEmail
                              FROM ISOC_Group_Application__c
                              WHERE ISOC_Declined_Date__c = null
                              AND ISOC_Community_Group__r.Name = :chapterName
                              AND ISOC_Status__c = 'Pending'
                              AND ISOC_Contact__r.Email != null
                              LIMIT 1];
                return applications;
            }

            if(recipientOptions == 'all'){
                applications = [SELECT Id, ISOC_Contact__c, ISOC_Contact__r.Name, ISOC_Contact__r.Email,
                    ISOC_Contact__r.FirstName, ISOC_Contact__r.LastName, ISOC_Contact__r.HasOptedOutOfEmail
                    FROM ISOC_Group_Application__c
                    WHERE ISOC_Declined_Date__c = null
                    AND ISOC_Community_Group__r.Name = :chapterName
                    AND ISOC_Status__c = 'Pending'
                    AND ISOC_Contact__r.Email != null];
            } else if(emailData.get('recipients') != null){
                applications = fetchFilteredApplicantRecipients(emailData);
            }

        } catch(Exception e) {
            System.debug('Error in getApplicantRecipients: ' + e.getMessage() + ' Line: ' + e.getLineNumber());
            throw new AuraHandledException('Error fetching applicant recipients: ' + e.getMessage());
        }

        System.debug('getApplicantRecipients - Final applications count: ' + applications.size());
        return applications;
    }

    /**
     * @description Inserts applicant email recipients
     * @param applications List of ISOC_Group_Application__c records
     * @param email The email record
     */
    private static void insertApplicantRecipients(List<ISOC_Group_Application__c> applications, ISOC_Chapter_Email__c email) {
        deleteEmailBatchRecepients(String.valueOf(email.Id));

        List<ISOC_Chapter_Email_Recipient__c> recipientEmails = new List<ISOC_Chapter_Email_Recipient__c>();
        for(ISOC_Group_Application__c application : applications){
            recipientEmails.add(new ISOC_Chapter_Email_Recipient__c(
                ISOC_Chapter_Email__c = email.Id,
                ISOC_Email__c = application.ISOC_Contact__r.Email,
                ISOC_First_Name__c = application.ISOC_Contact__r.FirstName,
                ISOC_Last_Name__c = application.ISOC_Contact__r.LastName
                // TODO: Add ISOC_Application__c field reference if needed in the future
            ));
        }
        System.debug('insertApplicantRecipients - recipientEmails to be inserted: '+recipientEmails.size());
        if(!recipientEmails.isEmpty()){
            insert recipientEmails;
        }
    }

    /**
     * @description Fetches filtered applicant recipients based on manually selected recipients
     * @param emailData The email data containing selected and unselected recipients
     * @return List of ISOC_Group_Application__c records
     */
    private static List<ISOC_Group_Application__c> fetchFilteredApplicantRecipients(Map<String,Object> emailData) {
        List<Object> toAddressObj = (List<Object>) emailData.get('recipients');
        List<String> toAddress = new List<String>();
        for(Object obj : toAddressObj) toAddress.add(obj.toString());
        System.debug('fetchFilteredApplicantRecipients - Initial toAddress from UI: '+ toAddress);

        List<Object> toAddressRemovedObj = (List<Object>) emailData.get('unselectedRows');
        if(toAddressRemovedObj != null && !toAddressRemovedObj.isEmpty()){
            Set<String> toAddressRemovedSet = new Set<String>();
            for(Object obj : toAddressRemovedObj) toAddressRemovedSet.add(obj.toString());

            List<String> filteredToAddress = new List<String>();
            for(String email : toAddress){
                if(!toAddressRemovedSet.contains(email)){
                    filteredToAddress.add(email);
                }
            }
            toAddress = filteredToAddress;
        }

        System.debug('fetchFilteredApplicantRecipients - Final filtered toAddress: ' + toAddress);

        String chapterName = convertToString(emailData.get('chapterName'));

        // Check if this is a "Complete List + unselectedRows" scenario
        // If recipients list is small (page size) and we have unselectedRows, query ALL applicants
        if(toAddress.size() <= 10 && (toAddressRemovedObj != null && !toAddressRemovedObj.isEmpty())){
            Set<String> toAddressRemovedSet = new Set<String>();
            for(Object obj : toAddressRemovedObj) toAddressRemovedSet.add(obj.toString());

            // Query ALL applicants and filter out unselected
            List<ISOC_Group_Application__c> allApplications = [SELECT Id, ISOC_Contact__c, ISOC_Contact__r.Name, ISOC_Contact__r.Email,
                ISOC_Contact__r.FirstName, ISOC_Contact__r.LastName, ISOC_Contact__r.HasOptedOutOfEmail
                FROM ISOC_Group_Application__c
                WHERE ISOC_Declined_Date__c = null
                AND ISOC_Community_Group__r.Name = :chapterName
                AND ISOC_Status__c = 'Pending'];

            List<ISOC_Group_Application__c> filteredApplications = new List<ISOC_Group_Application__c>();
            for(ISOC_Group_Application__c app : allApplications){
                if(!toAddressRemovedSet.contains(app.Id)){
                    filteredApplications.add(app);
                }
            }

            System.debug('fetchFilteredApplicantRecipients - Complete List scenario: Total applicants=' + allApplications.size() +
                        ', Unselected=' + toAddressRemovedSet.size() + ', Final count=' + filteredApplications.size());
            return filteredApplications;
        } else {
            // Regular filtered selection - query only provided IDs
            return [SELECT Id, ISOC_Contact__c, ISOC_Contact__r.Name, ISOC_Contact__r.Email,
                ISOC_Contact__r.FirstName, ISOC_Contact__r.LastName, ISOC_Contact__r.HasOptedOutOfEmail
                FROM ISOC_Group_Application__c
                WHERE Id IN :toAddress
                AND ISOC_Declined_Date__c = null
                AND ISOC_Community_Group__r.Name = :chapterName
                AND ISOC_Status__c = 'Pending'];
        }
    }

    private static List<PagesApi__Community_Group_Member__c> fetchFilteredRecipients(Map<String,Object> emailData){
        List<Object> toAddressObj = (List<Object>) emailData.get('recipients');
        List<String> toAddress = new List<String>();
        for(Object obj : toAddressObj) toAddress.add(obj.toString());
        System.debug('Initial toAddress from UI: '+ toAddress);
        List<Object> toAddressRemovedObj = (List<Object>) emailData.get('unselectedRows');
        if(toAddressRemovedObj != null && !toAddressRemovedObj.isEmpty()){
            Set<String> toAddressRemovedSet = new Set<String>();
            for(Object obj : toAddressRemovedObj) toAddressRemovedSet.add(obj.toString());
            
            // Filter manually
            List<String> filteredToAddress = new List<String>();
            for(String email : toAddress){
                if(!toAddressRemovedSet.contains(email)){
                    filteredToAddress.add(email);
                }
            }
            toAddress = filteredToAddress;
        }

        // add leader email if it is transactional
        /*if( convertToString(emailData.get('emailType')) == 'Promotional') {
            return [SELECT Id, PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Email__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id IN :toAddress or PagesApi__Email__c =: UserInfo.getUserEmail()];
        } else {
            return [SELECT Id, PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Email__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id IN :toAddress  ];
        }*/

        return [SELECT Id, PagesApi__Contact__r.FirstName, PagesApi__Contact__r.LastName, PagesApi__Email__c
                FROM PagesApi__Community_Group_Member__c
                WHERE Id IN :toAddress ];
        
    }


    private static void insertRecipients(List<PagesApi__Community_Group_Member__c> contacts, ISOC_Chapter_Email__c email, Map<String,Object> emailData){
        deleteEmailBatchRecepients(email.Id);
        
        List<ISOC_Chapter_Email_Recipient__c> recipientEmails = new List<ISOC_Chapter_Email_Recipient__c>();
        for(PagesApi__Community_Group_Member__c con : contacts){
            recipientEmails.add(new ISOC_Chapter_Email_Recipient__c(
                ISOC_Chapter_Email__c = email.Id,
                ISOC_Email__c = con.PagesApi__Email__c,
                ISOC_First_Name__c = con.PagesApi__Contact__r.FirstName,
                ISOC_Last_Name__c = con.PagesApi__Contact__r.LastName
            ));
        }
        System.debug('recipientEmails to be inserted: '+recipientEmails.size());
        if(!recipientEmails.isEmpty()){
            insert recipientEmails;
        }
    }

    /*private static void handleFiles(Map<String,Object> emailData, Id emailId){
        if(emailData.get('files') != null) {
            saveFiles(emailData.get('files'), emailId);
        } 
        if(emailData.get('documentIds') != null) {
            saveFiles((List<Object>) emailData.get('documentIds'), emailId);
        }        

    }*/

    @AuraEnabled
    public static void deleteContentDocument(Id contentDocumentId,Id linkedEntityId) {
        try {
            System.debug('DocumentId: '+contentDocumentId +' and linkedEntityId:'+linkedEntityId);
            // Delete all visible links
            List<ContentDocumentLink> links = [
                SELECT Id 
                FROM ContentDocumentLink 
                WHERE ContentDocumentId = :contentDocumentId AND LinkedEntityId = :linkedEntityId
            ];

            if (!links.isEmpty()) {
                delete links;
                System.debug('Files deleted');
            }

            // Check again — if there are still links (e.g., hidden to user), skip document delete
            /*
            Integer remainingLinks = [
                SELECT Count() 
                FROM ContentDocumentLink 
                WHERE ContentDocumentId = :contentDocumentId
            ];

            if (remainingLinks == 0) {
                // Safe to delete document now
                delete [SELECT Id FROM ContentDocument WHERE Id = :contentDocumentId LIMIT 1];
            } else {
                throw new AuraHandledException('File could not be fully deleted because it is still linked to one or more records.');
            }*/

        } catch (Exception ex) {
            throw new AuraHandledException('Failed to delete file: ' + ex.getMessage());
        }
    }



    /*
    private static void saveFiles(List<Object> documentIds, String emailBatchId) {
        System.debug('documentIds: ' + documentIds);
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();

        for (Object documentIdObj : documentIds) {
            String documentId = (String) documentIdObj;
            System.debug('documentId: ' + documentId);
            ContentDocumentLink link = new ContentDocumentLink();
            link.ContentDocumentId = documentId;
            link.LinkedEntityId = emailBatchId; // The Id of your custom object or record
            link.ShareType = 'I'; // 'I' means Inferred permission (inherits from parent)
            link.Visibility = 'AllUsers'; // Options: 'AllUsers', 'InternalUsers', 'SharedUsers'
            links.add(link);
        }
        System.debug('ContentDocumentLinks: ' + links);

        try {
            if (!links.isEmpty()) {
                insert links;
            }
        } catch (DmlException e) {
            System.debug(e.getStackTraceString());
            throw new AuraHandledException('Failed to link documents: ' + e.getMessage());
        }
    } 

    private static void saveFiles(List<Object> documentIds, String emailBatchId) {
        System.debug('documentIds: ' + documentIds);

        Set<Id> docIdSet = new Set<Id>();
        for (Object docIdObj : documentIds) {
            docIdSet.add((String) docIdObj);
        }

        // Query for existing links to avoid duplicates
        Map<Id, Set<Id>> existingLinksMap = new Map<Id, Set<Id>>();
        for (ContentDocumentLink link : [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :docIdSet AND LinkedEntityId = :emailBatchId
        ]) {
            if (!existingLinksMap.containsKey(link.LinkedEntityId)) {
                existingLinksMap.put(link.LinkedEntityId, new Set<Id>());
            }
            existingLinksMap.get(link.LinkedEntityId).add(link.ContentDocumentId);
        }

        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        for (Id documentId : docIdSet) {
            if (!existingLinksMap.containsKey(emailBatchId) || 
                !existingLinksMap.get(emailBatchId).contains(documentId)) {

                ContentDocumentLink link = new ContentDocumentLink();
                link.ContentDocumentId = documentId;
                link.LinkedEntityId = emailBatchId;
                link.ShareType = 'I';
                link.Visibility = 'AllUsers';
                linksToInsert.add(link);
            }
        }

        System.debug('ContentDocumentLinks to insert: ' + linksToInsert);

        try {
            if (!linksToInsert.isEmpty()) {
                insert linksToInsert;
            }
        } catch (DmlException e) {
            System.debug(e.getStackTraceString());
            throw new AuraHandledException('Failed to link documents: ' + e.getMessage());
        }
    } */

    /**
     * Creates multiple ISOC_Chapter_Email_Attachments__c records from a list of maps.
     * @param files List of maps, each containing File_Name, File_Size, Cloud_Storage_Link
     * @return List of created record IDs
     */
     /*
    @AuraEnabled
    public static List<Id> createChapterEmailAttachments(List<Map<String, Object>> files) {
        if (files == null || files.isEmpty()) {
            throw new AuraHandledException('No files provided.');
        }

        List<ISOC_Chapter_Email_Attachments__c> attachmentsToInsert = new List<ISOC_Chapter_Email_Attachments__c>();

        for (Map<String, Object> f : files) {
            attachmentsToInsert.add(new ISOC_Chapter_Email_Attachments__c(
                File_Name__c = (String) f.get('File_Name'),
                File_Size__c = f.get('File_Size') != null 
                    ? Long.valueOf(String.valueOf(f.get('File_Size'))) 
                    : 0,
                Cloud_Storage_Link__c = (String) f.get('Cloud_Storage_Link')
            ));
        }

        insert attachmentsToInsert;

        // Return all created record IDs
        List<Id> recordIds = new List<Id>();
        for (ISOC_Chapter_Email_Attachments__c att : attachmentsToInsert) {
            recordIds.add(att.Id);
        }

        return recordIds;
    } */

    /**
     * Links multiple ISOC_Chapter_Email_Attachments__c records to a Chapter_Email__c
     * @param attachmentIds List of attachment record IDs to update
     * @param emailBatchId Id of the Chapter_Email__c record to link to
     */ 
     /*   
    private static void linkChapterEmailToAttachments(List<Object> documentIds, Id emailBatchId) {

        System.debug('documentIds: ' + documentIds);

        Set<Id> docIdSet = new Set<Id>();
        for (Object docIdObj : documentIds) {
            docIdSet.add((String) docIdObj);
        }

        if (docIdSet == null || docIdSet.isEmpty()) {
            throw new AuraHandledException('No attachment IDs provided.');
        }
        if (emailBatchId == null) {
            throw new AuraHandledException('Chapter Email ID is required.');
        }

        // Query all attachments that match the provided IDs
        List<ISOC_Chapter_Email_Attachments__c> attachmentsToUpdate = [
            SELECT Id, Chapter_Email__c
            FROM ISOC_Chapter_Email_Attachments__c
            WHERE Id IN :docIdSet
        ];

        if (attachmentsToUpdate.isEmpty()) {
            throw new AuraHandledException('No matching attachments found.');
        }

        // Update each attachment to link it to the Chapter Email
        for (ISOC_Chapter_Email_Attachments__c att : attachmentsToUpdate) {
            att.Chapter_Email__c = emailBatchId;
        }

        update attachmentsToUpdate;
    } */


    /*
    private static void saveFiles(Object incomingFilesObj, String emailBatchId) {
        List<ContentVersion> contentVersions = new List<ContentVersion>();        
     
        System.debug(incomingFilesObj);
        for (Object incomingFile : (List<Object>) incomingFilesObj ) {
            // Safely convert from Map<ANY, ANY> to Map<String, Object>
            Map<Object, Object> file = (Map<Object, Object>)incomingFile;
            System.debug(file);
            String fileName = (String)file.get('name');
            String contentType = (String)file.get('contentType');
            String base64Data = (String)file.get('base64Data');

            System.debug('File Name: ' + fileName);
            System.debug('Content Type: ' + contentType);
            System.debug('Base64 Data Length: ' + base64Data.length());

            try {
                ContentVersion cv = new ContentVersion();
                cv.Title = (String) file.get('name');
                cv.PathOnClient = (String) file.get('name');
                cv.VersionData = EncodingUtil.base64Decode((String) file.get('base64Data'));
                cv.FirstPublishLocationId = emailBatchId; // Linking directly to ISOC_Chapter_Email__c if it’s a recordId
                //cv.FileExtension = getFileExtension((String) file.get('name'));
                //cv.ContentType = (String) file.get('contentType');
                
                contentVersions.add(cv);
            } catch (Exception e) {
                System.debug('Error processing file: ' + e.getMessage());
            }
        }

       if (!contentVersions.isEmpty()) {
            insert contentVersions;            
        }  
    } 

    private static String getFileExtension(String fileName) {
        if (String.isBlank(fileName) || !fileName.contains('.')) return '';
        return fileName.substring(fileName.lastIndexOf('.') + 1);
    }
     
    @AuraEnabled(cacheable=true)
    public static Map<String,Object> getAllEmailBatchByStatus() {
        Map<String,Object> chapterLeaderMap = new Map<String,Object>();
        try {            
            chapterLeaderMap.put('draftEmailBatches',getDraftEmailBatches(5,1,getCommunityGroupId()));  
            chapterLeaderMap.put('totalRecords',[SELECT COUNT() FROM ISOC_Chapter_Email__c WHERE ISOC_Status__c = 'Draft'  ]);  
            return chapterLeaderMap;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage());
        }
    }*/

    private static String getCommunityGroupId() {
        Id acntId = [SELECT Id, AccountId FROM User WHERE Id = :UserInfo.getUserId()].AccountId;
        List<PagesApi__Community_Group_Member__c> chapterLeaders = [SELECT PagesApi__Community_Group__c 
        FROM PagesApi__Community_Group_Member__c WHERE
            PagesApi__Is_Active__c = true AND PagesApi__User__c = :UserInfo.getUserId()  AND
            PagesApi__Community_Group__r.ISOC_Account__c = :acntId
            LIMIT 1];            
            if( chapterLeaders.isEmpty()) {
                System.debug('Community group member record not fount  for user: '+UserInfo.getUserId());
                return null;
            }else {
                return chapterLeaders.get(0).PagesApi__Community_Group__c;
            }        
    }

    @AuraEnabled
    public static Map<String,Object> getDraftEmailBatchesInfo(Integer pageSize, Integer pageNumber) {
        Map<String,Object> chapterLeaderMap = new Map<String,Object>();
        try {            
            String communityGroupId = getCommunityGroupId();
            System.debug('communityGroupId: '+communityGroupId);
            chapterLeaderMap.put('draftEmailBatches',getDraftEmailBatches(pageSize,pageNumber,communityGroupId));  
            chapterLeaderMap.put('totalRecords',[SELECT COUNT() FROM ISOC_Chapter_Email__c WHERE ISOC_Community_Group__c=:communityGroupId AND
             ISOC_Status__c = 'Draft'  ]);  
            return chapterLeaderMap;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage());
        }
    }

    private static List<ISOC_Chapter_Email__c> getDraftEmailBatches(Integer pageSize, Integer pageNumber,String communityGroupId ) {
        Integer offsetValue = (pageNumber - 1) * pageSize;
        return [SELECT Id, LastModifiedDate, LastModifiedBy.Name, ISOC_Subject__c, ISOC_Status__c,CreatedDate
        ,CreatedBy.Name,ISOC_Email_Type__c  
                FROM ISOC_Chapter_Email__c 
                WHERE ISOC_Status__c = 'Draft'  and ISOC_Community_Group__c=:communityGroupId
                ORDER BY LastModifiedDate DESC 
                LIMIT :pageSize OFFSET :offsetValue];
    }
   

    @AuraEnabled
    public static Map<String,Object> getHistoryEmailBatchesInfo(Integer pageSize, Integer pageNumber) {
        Map<String,Object> chapterLeaderMap = new Map<String,Object>();

        try {           
            String communityGroupId = getCommunityGroupId(); 
            System.debug('communityGroupId: '+communityGroupId);
            chapterLeaderMap.put('historyEmailBatches',getSentEmailBatches(pageSize,pageNumber,communityGroupId));  
            // original version (commented below) modified by tm 10.24.25 to filter out Emails in New Status
            // chapterLeaderMap.put('totalRecords',[SELECT COUNT() FROM ISOC_Chapter_Email__c WHERE ISOC_Status__c != 'Draft' and ISOC_Is_Preview__c=false ]);  
            chapterLeaderMap.put('totalRecords',[SELECT COUNT() FROM ISOC_Chapter_Email__c WHERE (ISOC_Status__c = 'Processed' OR ISOC_Status__c = 'Delivered') and ISOC_Community_Group__c= :communityGroupId and ISOC_Is_Preview__c=false ]);  
            return chapterLeaderMap;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching records: ' + e.getMessage());
        }
    }
 
    @AuraEnabled
    public static List<ISOC_Chapter_Email__c> getSentEmailBatches(Integer pageSize, Integer pageNumber,String communityGroupId) {
        Integer offsetValue = (pageNumber - 1) * pageSize;
        // tm modified 10.24.25: WHERE ISOC_Status__c != 'Draft'
        // tm modified 11.9.25: ORDER BY CreatedDate 
        // UAT: Added ISOC_Total_Delivered_Count__c, ISOC_Total_Open_Count__c for rate formatting
        return [SELECT Id, ISOC_Submitted_On__c, ISOC_Submitted_By__c, ISOC_Subject__c, ISOC_Email_Type__c,ISOC_Recipient_Count__c,ISOC_Open_Rate__c,ISOC_Delivery_Rate__c,
                ISOC_Total_Delivered_Count__c, ISOC_Total_Open_Count__c,ISOC_Is_Preview__c,
                CreatedDate,CreatedBy.Name,ISOC_Submitted_By__r.Name,LastModifiedDate, LastModifiedBy.Name  FROM ISOC_Chapter_Email__c 
                WHERE (ISOC_Status__c = 'Processed' OR ISOC_Status__c = 'Delivered') and ISOC_Community_Group__c= :communityGroupId AND ISOC_Is_Preview__c = false
                ORDER BY ISOC_Submitted_On__c DESC NULLS LAST   LIMIT :pageSize OFFSET :offsetValue];
    }

    @AuraEnabled(cacheable=true)
    public static Integer getSentEmailCount() {
        // tm modified 10.24.25: WHERE ISOC_Status__c != 'Draft'];
        return [SELECT COUNT() FROM ISOC_Chapter_Email__c WHERE (ISOC_Status__c = 'Processed' OR ISOC_Status__c = 'Delivered')];
    }

    @AuraEnabled
    public static Id cloneRecord(Id recordId) {
        ISOC_Chapter_Email__c originalRecord = [SELECT ISOC_Subject__c, ISOC_Status__c, ISOC_Body_Draft__c FROM ISOC_Chapter_Email__c WHERE Id = :recordId];
        ISOC_Chapter_Email__c clonedRecord = originalRecord.clone(false);
        PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
        clonedRecord.ISOC_Body__c = getEmailTemplate(chapterLeader.PagesApi__Community_Group__c,null);
        clonedRecord.ISOC_Body__c = originalRecord.ISOC_Body_Draft__c;
        insert clonedRecord;
        return clonedRecord.Id;
    }

    private static PagesApi__Community_Group_Member__c getChapterLeaderRecord() {
        return  [SELECT PagesApi__Display_Name__c,
            PagesApi__Email__c,FS_Positions__c,PagesApi__Role__c,PagesApi__Community_Group__c,
            PagesApi__Community_Group__r.Name,PagesApi__Community_Group__r.PagesApi__Email__c FROM PagesApi__Community_Group_Member__c where 
            PagesApi__Is_Active__c = true and PagesApi__Role__c != 'Member'
            and FS_Positions__c != null and PagesApi__User__c = :UserInfo.getUserId() limit 1];
    }

    @AuraEnabled
    public static ISOC_Chapter_Email__c cloneEmailBatch(String batchId) {
        return cloneEmailBatch(batchId, false);
    }
    
    public static ISOC_Chapter_Email__c cloneEmailBatch(String batchId, Boolean skipCopy) {
        // Query the original record to get field values
        ISOC_Chapter_Email__c originalRecord = [
            SELECT ISOC_Subject__c, ISOC_Body__c, ISOC_From_Email__c, ISOC_From_Name__c, ISOC_Body_Draft__c, 
                   ISOC_Status__c, ISOC_Email_Type__c, ISOC_Scheduled_Date_Time__c, 
                   ISOC_Submitted_By__c, ISOC_Reply_To__c, ISOC_Is_Preview__c, ISOC_Is_RTL__c
            FROM ISOC_Chapter_Email__c 
            WHERE Id = :batchId
        ];

        PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
        
        
        // Create a new instance and copy fields
        ISOC_Chapter_Email__c clonedRecord = new ISOC_Chapter_Email__c();
        clonedRecord.ISOC_Subject__c = originalRecord.ISOC_Subject__c;
        if( originalRecord.ISOC_Status__c == 'Draft' ){
            clonedRecord.ISOC_Body__c = originalRecord.ISOC_Body__c;
        }else {
            clonedRecord.ISOC_Body__c = originalRecord.ISOC_Body_Draft__c;
        }
        
        clonedRecord.ISOC_From_Email__c = originalRecord.ISOC_From_Email__c;
        clonedRecord.ISOC_From_Name__c = originalRecord.ISOC_From_Name__c;
        clonedRecord.ISOC_Status__c = 'Draft';
        clonedRecord.ISOC_Email_Type__c = originalRecord.ISOC_Email_Type__c;
        //clonedRecord.ISOC_Scheduled_Date_Time__c = originalRecord.ISOC_Scheduled_Date_Time__c;
        
        // original (commented below) modified by tm 10.24.25 as a different leader may clone a previously sent email
        // clonedRecord.ISOC_Submitted_By__c = originalRecord.ISOC_Submitted_By__c;
        clonedRecord.ISOC_Submitted_By__c = UserInfo.getUserId();
        clonedRecord.ISOC_Community_Group__c = chapterLeader.PagesApi__Community_Group__c;
        clonedRecord.ISOC_Reply_To__c = originalRecord.ISOC_Reply_To__c;
        //clonedRecord.ISOC_Is_Preview__c = originalRecord.ISOC_Is_Preview__c;
        clonedRecord.ISOC_Is_RTL__c = originalRecord.ISOC_Is_RTL__c;
        // Insert the cloned record
        insert clonedRecord;
        if(!skipCopy) {
            copyOneDriveFiles(batchId, clonedRecord.Id);
        }
        return clonedRecord;
    }

    @Future(callout=true)
    private static void copyOneDriveFiles(Id sourceEmailId, Id destEmailId) {
        copyOneDriveFilesSync(sourceEmailId, destEmailId);
    }

    public static void copyOneDriveFilesSync(Id sourceEmailId, Id destEmailId) {
        try {
            // 1. Get Mapping
            ISOC_CECloudStorage_Mapping__mdt mapping = ISOC_CECloudStorageController.getMappingConfig('ISOC_Chapter_Email__c');
            if(mapping == null || !mapping.Active__c) {
                System.debug('OneDrive mapping not found or inactive for ISOC_Chapter_Email__c');
                return;
            }

            // 2. Build Folder Paths
            String sourceFolderPath = ISOC_CECloudStorageController.buildFolderPath(mapping.Folder_Template__c, 'ISOC_Chapter_Email__c', sourceEmailId);
            String destFolderPath = ISOC_CECloudStorageController.buildFolderPath(mapping.Folder_Template__c, 'ISOC_Chapter_Email__c', destEmailId);

            System.debug('Copying files from: ' + sourceFolderPath + ' to: ' + destFolderPath);

            // 3. List files in source
            ISOC_CECloudStorageFolderResponse sourceFiles = ISOC_CECloudStorageService.listFiles(sourceFolderPath, 1000, null);
            if(!sourceFiles.success || sourceFiles.files == null || sourceFiles.files.isEmpty()) {
                System.debug('No files found in source folder or error listing files: ' + sourceFiles.errorMessage);
                return;
            }

            // 4. Ensure destination folder exists
            // We can resolve the ID by ensuring the folder exists (creates if missing) and then getting its ID
            // Ideally ensureFolderExists returns boolean, and we need the ID.
            // Let's use getFolderIdByPath, but we might need to create it first.
            // ISOC_CECloudStorageService.ensureFolderExists(destFolderPath) is private in Service but public in Controller?
            // Wait, ensureFolderExists in Service is private.
            // Controller doesn't expose ensureFolderExists.
            // Service.createFolder is public. Service.ensureFolderExists is private.
            // However, listFiles calls ensureFolderExists internally? No.
            // Service.simpleUpload calls ensureFolderExists.
            // Let's try to get the folder ID. If null, try to create it, then get ID.

            String destFolderId = ISOC_CECloudStorageService.getFolderIdByPath(destFolderPath);
            if(destFolderId == null) {
                boolean created = ISOC_CECloudStorageService.createFolder(destFolderPath);
                if(created) {
                     destFolderId = ISOC_CECloudStorageService.getFolderIdByPath(destFolderPath);
                } else {
                    System.debug('Failed to create destination folder: ' + destFolderPath);
                    return;
                }
            }

            if(destFolderId == null) {
                 System.debug('Could not resolve destination folder ID for: ' + destFolderPath);
                 return;
            }

            // 5. Copy each file
            for(ISOC_CECloudStorageFileDTO file : sourceFiles.files) {
                if(!file.isFolder) { // Only copy files, not subfolders
                     boolean success = ISOC_CECloudStorageService.copyFile(file.id, destFolderId, file.name);
                     System.debug('Copy file ' + file.name + ' success: ' + success);
                }
            }


        } catch (Exception e) {
            System.debug('Error in copyOneDriveFiles: ' + e.getMessage() + ' ' + e.getStackTraceString());
        }
    }

    public class ISOC_CEAsyncTestSend implements Queueable, Database.AllowsCallouts {
        private String sourceId;
        private String destId;
        private String chapterName;
        
        public ISOC_CEAsyncTestSend(String sourceId, String destId, String chapterName) {
            this.sourceId = sourceId;
            this.destId = destId;
            this.chapterName = chapterName;
        }
        
        public void execute(QueueableContext context) {
            // 1. Copy Files synchronously
            ISOC_CEOutreachEmailBatchHandler.copyOneDriveFilesSync(this.sourceId, this.destId);
            
            // 2. Send Email synchronously
            ISOC_CEOutreachEmailBatchHandler.sendBulkEmailRequestToMailgunSync(this.destId, this.chapterName);
        }
    }

    @AuraEnabled
    public static void deleteRecord(Id recordId) {
        try {
            delete [SELECT Id FROM ISOC_Chapter_Email__c WHERE Id = :recordId];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static String convertToString(Object valueObj)
    {
        String valueString = '';
        if(valueString != null)
        {
            valueString = String.valueOf(valueObj);
        }
        return valueString;
    }

    public static String includeHeaderAndFooterInEmail(String emailBody,String chapterName,String emailType){
        String emailWithHeaderAndFooter = '';
        PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
        List<ISOC_Chapter_Email_Template_Content__c> chapterEmailBatchContents =  [SELECT ISOC_Template_Footer_Promotional__c,
         ISOC_Template_Header__c, ISOC_Template_Footer_Transactional__c, ISOC_Template_Default_Body__c FROM 
         ISOC_Chapter_Email_Template_Content__c where 
         ISOC_Community_Group__c = :chapterLeader.PagesApi__Community_Group__c
        ];
        System.debug('chapterEmailBatchContents: '+chapterEmailBatchContents);
        if( chapterEmailBatchContents.size() > 0 ) {
            ISOC_Chapter_Email_Template_Content__c emailBatchContent = chapterEmailBatchContents.get(0); 
            if( emailType == null || emailType == 'Promotional') {
                emailWithHeaderAndFooter =  emailBatchContent.ISOC_Template_Header__c.replace('EMAILBODYCONTENTHERE',emailBody) + emailBatchContent.ISOC_Template_Footer_Promotional__c;
            } else {
                emailWithHeaderAndFooter =  emailBatchContent.ISOC_Template_Header__c.replace('EMAILBODYCONTENTHERE',emailBody) + emailBatchContent.ISOC_Template_Footer_Transactional__c;
            }                              
        }

        return emailWithHeaderAndFooter;
    }

    // UAT: New method to get rendered email preview with header and footer
    @AuraEnabled
    public static String getRenderedEmailPreview(String emailBody, String emailType) {
        try {
            PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
            return includeHeaderAndFooterInEmail(emailBody, chapterLeader.PagesApi__Community_Group__r.Name, emailType);
        } catch (Exception e) {
            throw new AuraHandledException('Error generating email preview: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String getEmailTemplate(String communityGroupId,String emailType) {
        System.debug('communityGroupId: '+communityGroupId);
        PagesApi__Community_Group_Member__c chapterLeader = getChapterLeaderRecord();
        //String emailHeader = '<table class="contentbuilderBaseColumnRow" style="align-items: flex-start; width: 100%;" role="presentation" width="100%" cellpadding="0" cellspacing="0"><tr valign="top"><td width="100%" class="columnCell" style="vertical-align: top; display: inline-block; float: left;"><table cellpadding="0" cellspacing="0" style="width: 100%; border-collapse: collapse; word-break: break-word;"><tr><td><table style="width: 100%; border-collapse: collapse; word-break: break-word;" id="contentRegion" role="presentation" cellspacing="0" cellpadding="0" locked="0"><tr><td align="center"><img style="width: 100%; display: block; border: none; max-width: 30%; object-fit: fill;" src="https://internetsociety--poc--c.sandbox.vf.force.com/resource/1684504650000/isoc_logo" alt="" width="180"/></td></tr></table></td></tr></table></td></tr></table>';
        List<ISOC_Chapter_Email_Template_Content__c> chapterEmailBatchContents =  [SELECT ISOC_Group_Image_URL__c, ISOC_Template_Footer_Promotional__c,
         ISOC_Template_Header__c, ISOC_Template_Footer_Transactional__c, ISOC_Template_Default_Body__c FROM ISOC_Chapter_Email_Template_Content__c where 
          ISOC_Community_Group__c=:chapterLeader.PagesApi__Community_Group__c
        ];
        System.debug('chapterEmailBatchContents: '+chapterEmailBatchContents);
        if( chapterEmailBatchContents.size() > 0 ) {
            ISOC_Chapter_Email_Template_Content__c emailBatchContent = chapterEmailBatchContents.get(0); 
            if( emailType == null || emailType == 'Promotional') {
                return emailBatchContent.ISOC_Template_Default_Body__c;
            } else {
                return emailBatchContent.ISOC_Template_Default_Body__c;
            }                              
        } 
        /*else{
            // Query the email template content
            EmailTemplate template = [
                SELECT Body 
                FROM EmailTemplate
                WHERE DeveloperName = 'Chapter_Leader_Bulk_email_New'
                LIMIT 1
            ];
            return template.Body;
        }  */

        return null;     
        
    }

    // Wrapper class to standardize data
    public class PersonWrapper {
        @AuraEnabled public String Id;
        @AuraEnabled public String name;
        @AuraEnabled public String email;
        @AuraEnabled public String role;
        @AuraEnabled public boolean optout;
        @AuraEnabled public String gracePeriod;
        @AuraEnabled public String startDate;
        @AuraEnabled public String termDate;
    }


    // Build response
    private static List<PersonWrapper> buildResponse(List<SObject> records) {
    List<PersonWrapper> wrappedRecords = new List<PersonWrapper>();
    
    for (SObject record : records) {
        PersonWrapper wrapper = new PersonWrapper();
        System.debug('record: '+record);
        String jsonOutput = JSON.serialize(record);
        System.debug(jsonOutput);
        wrapper.id = (String) record.get('Id');
        System.debug('Fields Map: '+record.getSObjectType().getDescribe().fields.getMap());
        // Safely handle Display Name
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('PagesApi__Display_Name__c') && record.get('PagesApi__Display_Name__c') != null) {
            wrapper.name = (String) record.get('PagesApi__Display_Name__c');
        } else {
            wrapper.name = '';
        }       

        // Safely handle Email
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('PagesApi__Email__c') && record.get('PagesApi__Email__c') != null) {
            wrapper.email = (String) record.get('PagesApi__Email__c');
        } else {
            wrapper.email = '';
        }

        // Safely handle Role
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('PagesApi__Role__c') && record.get('PagesApi__Role__c') != null) {
            wrapper.role = (String) record.get('PagesApi__Role__c');
        } else {
            wrapper.role = '';
        }

        // Safely handle Grace Period End Date
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('FS_Grace_Period_End_Date__c') && record.get('FS_Grace_Period_End_Date__c') != null) {
            wrapper.gracePeriod = formatDateToMMDDYYYY(record.get('FS_Grace_Period_End_Date__c'));
        }

        // Safely handle Start Date
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('FS_Start_Date__c') && record.get('FS_Start_Date__c') != null) {
            wrapper.startDate = formatDateToMMDDYYYY(record.get('FS_Start_Date__c'));
        }

        // Safely handle Term Date
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('FS_End_Date__c') && record.get('FS_End_Date__c') != null) {
            wrapper.termDate = formatDateToMMDDYYYY(record.get('FS_End_Date__c'));
        }

        // Safely handle Opt-Out
        if (record.getSObjectType().getDescribe().fields.getMap().containsKey('ISOC_PromotionalEmailOptOut__c') && record.get('ISOC_PromotionalEmailOptOut__c') != null) {
            wrapper.optout = (Boolean) record.get('ISOC_PromotionalEmailOptOut__c');
        }

        if(  record.getSObjectType().getDescribe().fields.getMap().containsKey('ISOC_Contact__c') ) {
            ISOC_Group_Application__c groupApplication = (ISOC_Group_Application__c) record;
            if( groupApplication.ISOC_Contact__r != null ) {
                wrapper.name = groupApplication.ISOC_Contact__r.Name;
                wrapper.email = groupApplication.ISOC_Contact__r.Email;
                wrapper.role = groupApplication.ISOC_Contact__r.Role__c;
                wrapper.gracePeriod = formatDateToMMDDYYYY(groupApplication.ISOC_Term_Grace_Period_End_Date__c);
                wrapper.termDate = formatDateToMMDDYYYY(groupApplication.ISOC_Term_End_Date__c);
                wrapper.optout = groupApplication.ISOC_Contact__r.HasOptedOutOfEmail;
                
            }
            
        }

        wrappedRecords.add(wrapper);
    }
    
    return wrappedRecords;
}


    public static String formatDateToMMDDYYYY(Object  inputDateObj) {
        if (inputDateObj == null) {
            return null; // Handle null date safely
        }
        Datetime inputDate = (Datetime)inputDateObj;
        try {
            String formattedDate = inputDate.format('MM/dd/yyyy');
            return formattedDate;
        } catch (Exception e) {
            System.debug('Error formatting date: ' + e.getMessage());
            return null; // Fallback in case of unexpected error
        }
    }

    private static List<Map<String, String>> getFilesByLinkedEntityId(Id linkedEntityId) {
        try {
            List<ContentDocumentLink> contentDocumentLinks = [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :linkedEntityId
            ];

            if (contentDocumentLinks.isEmpty()) {
                return new List<Map<String, String>>();
            }

            Set<Id> contentDocumentIds = new Set<Id>();
            for (ContentDocumentLink link : contentDocumentLinks) {
                contentDocumentIds.add(link.ContentDocumentId);
            }

            List<ContentVersion> contentVersions = [
                SELECT Id, Title, ContentDocumentId, FileExtension 
                FROM ContentVersion
                WHERE ContentDocumentId IN :contentDocumentIds
                AND IsLatest = TRUE
            ];

            List<Map<String, String>> fileDetails = new List<Map<String, String>>();
            for (ContentVersion version : contentVersions) {
                Map<String, String> fileDetail = new Map<String, String>();
                fileDetail.put('name', version.Title);
                fileDetail.put('documentId', version.ContentDocumentId);
                fileDetails.add(fileDetail);
            }

            return fileDetails;

        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving files: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Map<String, Boolean> checkAndDeleteLargeFiles(List<String> documentIds) {
        Map<String, Boolean> resultMap = new Map<String, Boolean>();
        ISOC_Chapter_Email_Settings__mdt emailSetting = ISOC_Chapter_Email_Settings__mdt.getInstance('Chapter_Email_Setting');
        try {
            // Query ContentVersion to get file sizes
            List<ContentVersion> versions = [
                SELECT Id, ContentDocumentId, Title, ContentSize 
                FROM ContentVersion 
                WHERE ContentDocumentId IN :documentIds
            ];

            List<ContentDocument> filesToDelete = new List<ContentDocument>();
            Decimal maxFileSize = 5242880;
            if (emailSetting != null) {
                maxFileSize = emailSetting.Max_Allowed_File_Size__c;
            }
            for (ContentVersion version : versions) {
                if (version.ContentSize > maxFileSize ) { // 5MB in bytes
                    filesToDelete.add(new ContentDocument(Id = version.ContentDocumentId));
                    resultMap.put(version.Title, true); // Mark file as deleted
                } else {
                    resultMap.put(version.Title, false); // File is valid
                }
            }

            if (!filesToDelete.isEmpty()) {
                delete filesToDelete;
            }

        } catch (Exception e) {
            throw new AuraHandledException('Error checking/deleting files: ' + e.getMessage());
        }

        return resultMap;
    }

    @AuraEnabled
    public static void saveRecipientList(String listName, String description, List<Id> memberIds, Id communityGroupId) {
        try {
            if (String.isBlank(listName)) {
                throw new AuraHandledException('List Name is required.');
            }
            if (memberIds == null || memberIds.isEmpty()) {
                throw new AuraHandledException('No members selected to save.');
            }

            Map<Id, Id> memberToContactMap = new Map<Id, Id>();
            for(PagesApi__Community_Group_Member__c mem : [
                SELECT Id, PagesApi__Contact__c 
                FROM PagesApi__Community_Group_Member__c 
                WHERE Id IN :memberIds
            ]) {
                memberToContactMap.put(mem.Id, mem.PagesApi__Contact__c);
            }

            ISOC_Recipient_List__c newList = new ISOC_Recipient_List__c(
                Name = listName,
                ISOC_Description__c = description,
                ISOC_Community_Group__c = communityGroupId,
                OwnerId = UserInfo.getUserId()
            );
            insert newList;
            List<ISOC_Recipient_List_Member__c> listMembers = new List<ISOC_Recipient_List_Member__c>();
            for (Id memberId : memberIds) {
                listMembers.add(new ISOC_Recipient_List_Member__c(
                    ISOC_Recipient_List__c = newList.Id,
                    ISOC_Community_Group_Member__c = memberId,
                    ISOC_Contact__c = memberToContactMap.get(memberId)
                ));
            }
            insert listMembers;
        } catch (Exception e) {
            throw new AuraHandledException('Error saving recipient list: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveCompleteRecipientList(String listName, String description, Id communityGroupId, String chapterGroupName, String emailType, List<Id> unselectedMemberIds, String searchTerm, String roleFilter) {
        if (String.isBlank(listName)) {
            AuraHandledException e = new AuraHandledException('List Name is required.');
            e.setMessage('List Name is required.');
            throw e;
        }
        if (String.isBlank(chapterGroupName)) {
            AuraHandledException e = new AuraHandledException('Chapter group name is required.');
            e.setMessage('Chapter group name is required.');
            throw e;
        }

        String searchCondition = null;
        String baseQuery = 'SELECT Id FROM PagesApi__Community_Group_Member__c WHERE PagesApi__Is_Active__c = true AND PagesApi__Community_Group__r.Name = :chapterGroupName';
        if (String.isNotBlank(emailType) && emailType == 'Promotional') {
            baseQuery += ' AND ISOC_Promotional_Email_Opt_Out__c = false';
        }
        if (String.isNotBlank(searchTerm)) {
            searchCondition = '%' + searchTerm + '%';
            baseQuery += ' AND PagesApi__Display_Name__c LIKE :searchCondition';
        }
        if (roleFilter == 'officers') {
            baseQuery += ' AND PagesApi__Role__c != \'Member\'';
        }

        List<PagesApi__Community_Group_Member__c> allMembers = Database.query(baseQuery);

        Set<Id> unselectedSet = new Set<Id>();
        if (unselectedMemberIds != null && !unselectedMemberIds.isEmpty()) {
            unselectedSet.addAll(unselectedMemberIds);
        }

        List<Id> finalMemberIds = new List<Id>();
        for (PagesApi__Community_Group_Member__c m : allMembers) {
            if (!unselectedSet.contains(m.Id)) {
                finalMemberIds.add(m.Id);
            }
        }

        if (finalMemberIds.isEmpty()) {
            AuraHandledException e = new AuraHandledException('No members found to save.');
            e.setMessage('No members found to save.');
            throw e;
        }

        try {
            ISOC_Recipient_List__c newList = new ISOC_Recipient_List__c(
                Name = listName,
                ISOC_Description__c = description,
                ISOC_Community_Group__c = communityGroupId,
                OwnerId = UserInfo.getUserId()
            );
            insert newList;

            List<ISOC_Recipient_List_Member__c> listMembers = new List<ISOC_Recipient_List_Member__c>();
            for (Id memberId : finalMemberIds) {
                listMembers.add(new ISOC_Recipient_List_Member__c(
                    ISOC_Recipient_List__c = newList.Id,
                    ISOC_Community_Group_Member__c = memberId
                ));
            }
            insert listMembers;
        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException('Error saving recipient list: ' + e.getMessage());
            ahe.setMessage('Error saving recipient list: ' + e.getMessage());
            throw ahe;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<ISOC_Recipient_List__c> getSavedRecipientLists(Id communityGroupId) {
        try {
            return [
                SELECT Id, Name, ISOC_Description__c, CreatedDate, CreatedBy.Name, 
                       (SELECT Id FROM ISOC_Recipient_List_Members__r) 
                FROM ISOC_Recipient_List__c 
                WHERE ISOC_Community_Group__c = :communityGroupId 
                ORDER BY CreatedDate DESC
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching recipient lists: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Id> getRecipientListMembers(Id listId) {
        try {
            List<ISOC_Recipient_List_Member__c> members = [
                SELECT ISOC_Community_Group_Member__c 
                FROM ISOC_Recipient_List_Member__c 
                WHERE ISOC_Recipient_List__c = :listId
            ];
            
            List<Id> memberIds = new List<Id>();
            for(ISOC_Recipient_List_Member__c m : members) {
                memberIds.add(m.ISOC_Community_Group_Member__c);
            }
            return memberIds;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching list members: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<PersonWrapper> getRecipientListMemberDetails(Id listId) {
        try {
            List<ISOC_Recipient_List_Member__c> members = [
                SELECT ISOC_Community_Group_Member__c 
                FROM ISOC_Recipient_List_Member__c 
                WHERE ISOC_Recipient_List__c = :listId
            ];
            
            Set<Id> memberIds = new Set<Id>();
            for(ISOC_Recipient_List_Member__c m : members) {
                memberIds.add(m.ISOC_Community_Group_Member__c);
            }

            if(memberIds.isEmpty()) {
                return new List<PersonWrapper>();
            }

            List<PagesApi__Community_Group_Member__c> memberRecords = [
                SELECT Id, PagesApi__Display_Name__c, PagesApi__Email__c, PagesApi__Role__c, FS_Start_Date__c, FS_Grace_Period_End_Date__c, ISOC_Promotional_Email_Opt_Out__c, FS_End_Date__c 
                FROM PagesApi__Community_Group_Member__c 
                WHERE Id IN :memberIds
            ];

            return buildResponse(memberRecords);

        } catch (Exception e) {
            throw new AuraHandledException('Error fetching list member details: ' + e.getMessage());
        }
    }
}