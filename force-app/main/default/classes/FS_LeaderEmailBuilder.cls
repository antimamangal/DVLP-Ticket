public with sharing class FS_LeaderEmailBuilder {

    private static final String LEADER_UPGRADE_DOWNGRADE_ERROR_EMAIL = FS_Constants__mdt.getInstance('FS_Leader_Upgrade_Downgrade_Error_Email').FS_Text_Value__c;

    public static void sendErrorEmail(List<String> errorList) {
        Messaging.reserveSingleEmailCapacity(1);

        Messaging.SingleEmailMessage errorMail = new Messaging.SingleEmailMessage();
        String[] toAddresses = LEADER_UPGRADE_DOWNGRADE_ERROR_EMAIL.split(',');
        errorMail.setToAddresses(toAddresses);
        errorMail.setSenderDisplayName(Label.FS_Leader_Error_Message_Sender_Display_Name);
        errorMail.setSubject(String.format(Label.FS_Leader_Error_Message_Subject, new List<String> {
                String.valueOf(errorList.size())
        }));
        
        // 10/18/2024: Additions of SF Enviroment info by Tolu McCary 
        System.Domain dom = System.DomainParser.parse(URL.getOrgDomainUrl());
        String environmentInfo = 'Sandbox Name: ' + dom.getSandboxName() + '<br/>Org ID: ' + UserInfo.getOrganizationId() + '<br/>Org URL: ' + URL.getOrgDomainUrl().toExternalForm() + '<br/><br/>';
        
        // 10/18/2024: TM added environmentInfo to message body so we can determine enviroment error was generated from
        errorMail.setHtmlBody(environmentInfo + String.format(Label.FS_Leader_Error_Message, new List<String> {
                String.join(errorList, '<br/>')
        }));
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { errorMail });
    }
}