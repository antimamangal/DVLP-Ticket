public without sharing class FS_FlowFaultEmailInvocable {

    @TestVisible
    private static String ORG_WIDE_EMAIL = FS_Constants__mdt.getInstance('FS_Org_Wide_Email_Address_Display_Name').FS_Text_Value__c;
    @TestVisible
    private static String ERROR_EMAIL_RECIPIENTS = FS_Constants__mdt.getInstance('FS_Error_Email_Recipients').FS_Text_Value__c;



    @InvocableMethod(
            Label = 'Send Fault Email'
            Description = 'Sends an email to metadata-predefined email addresses'
    )
    public static void sendFaultErrorEmail(List<String> errorString) {
        OrgWideEmailAddress emailAddress = [SELECT Id FROM OrgWideEmailAddress WHERE DisplayName = :ORG_WIDE_EMAIL];
        
        // 10/18/2024: splitter changed from ; to , by Tolu McCary
        List<String> recipientEmailAddressList = ERROR_EMAIL_RECIPIENTS.split(',');

        Messaging.reserveSingleEmailCapacity(1);
        Messaging.SingleEmailMessage emailMessage = new Messaging.SingleEmailMessage();
        emailMessage.setSubject('There has been an error');
        
        // 10/18/2024: Additions of SF Enviroment info by Tolu McCary 
        System.Domain dom = System.DomainParser.parse(URL.getOrgDomainUrl());
        String environmentInfo = 'Sandbox Name: ' + dom.getSandboxName() + '<br/>Org ID: ' + UserInfo.getOrganizationId() + '<br/>Org URL: ' + URL.getOrgDomainUrl().toExternalForm() + '<br/><br/>';
        
        // 10/18/2024: TM added environmentInfo to message body so we can determine enviroment error was generated from
        emailMessage.setHtmlBody(environmentInfo + errorString.get(0));
        emailMessage.setOrgWideEmailAddressId(emailAddress.Id);
        emailMessage.setToAddresses(recipientEmailAddressList);
        Messaging.sendEmail(new List<Messaging.Email> { emailMessage });
    }

}