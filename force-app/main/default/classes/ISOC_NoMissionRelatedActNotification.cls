global class ISOC_NoMissionRelatedActNotification implements Database.Batchable<SObject>, Database.Stateful, Schedulable{
	
    // Map<Manager Email, List of Community Groups>
    Map<String, List<PagesApi__Community_Group__c>> managerGroupMap = new Map<String, List<PagesApi__Community_Group__c>>();
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new ISOC_NoMissionRelatedActNotification(), 200);
    }
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name, ISOC_Current_FY_Mission_Related_Activity__c, ISOC_Account__r.ISOC_Engagement_Manager__r.Email FROM PagesApi__Community_Group__c WHERE ISOC_Current_FY_Mission_Related_Activity__c = 0 AND ISOC_Account__r.ISOC_Engagement_Manager__c != null ';
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        for (PagesApi__Community_Group__c groupRec : 
            (List<PagesApi__Community_Group__c>) scope) {

            String managerEmail = 
                groupRec.ISOC_Account__r.ISOC_Engagement_Manager__r.Email;

            if (String.isNotBlank(managerEmail)) {

                if (!managerGroupMap.containsKey(managerEmail)) {
                    managerGroupMap.put(managerEmail, 
                        new List<PagesApi__Community_Group__c>());
                }

                managerGroupMap.get(managerEmail).add(groupRec);
            }
        }
    }
    
    global void finish(Database.BatchableContext bc) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        
        OrgWideEmailAddress owea = [
            SELECT Id 
            FROM OrgWideEmailAddress 
            WHERE Address = 'noreply@isoc.org'
            LIMIT 1
        ];

        for (String managerEmail : managerGroupMap.keySet()) {

            String body = '<p>Hello,</p>';
            body += '<p>The following Community Groups have 0 Mission Related Activities for the current FY:</p>';
            body += '<table border="1" cellpadding="5" cellspacing="0">';
            body += '<tr><th>Community Group Name</th></tr>';

            for (PagesApi__Community_Group__c grp : 
                managerGroupMap.get(managerEmail)) {

                body += '<tr><td>' + grp.Name + '</td></tr>';
            }

            body += '</table>';
            body += '<br/><p>Regards,<br/>ISOC Team</p>';

            Messaging.SingleEmailMessage mail = 
                new Messaging.SingleEmailMessage();

            mail.setToAddresses(new List<String>{managerEmail});
            mail.setSubject('Community Groups with No Mission Related Activity');
            mail.setHtmlBody(body);
			mail.setOrgWideEmailAddressId(owea.Id);
            emails.add(mail);
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }
}