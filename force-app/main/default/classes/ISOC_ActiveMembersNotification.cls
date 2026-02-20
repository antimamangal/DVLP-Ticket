global class ISOC_ActiveMembersNotification implements Database.Batchable<SObject>, Database.Stateful, Schedulable  {
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new ISOC_ActiveMembersNotification(), 200);
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {

        String query = 'SELECT Id, Name, ISOC_Active_Members__c, ISOC_Account__r.ISOC_Engagement_Manager__r.Email FROM PagesApi__Community_Group__c WHERE PagesApi__Type__c = \'Chapter\' AND ISOC_Status__c = \'Full\' AND ISOC_Active_Members__c < 25 AND ISOC_Account__r.ISOC_Engagement_Manager__r.Email != NULL';

        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {

        OrgWideEmailAddress owea = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = 'noreply@isoc.org'
            LIMIT 1
        ];
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (PagesApi__Community_Group__c chapter :
             (List<PagesApi__Community_Group__c>) scope) {

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{
                chapter.ISOC_Account__r.ISOC_Engagement_Manager__r.Email
            });

            mail.setOrgWideEmailAddressId(owea.Id);
                 
            mail.setSubject('Low Active Members Alert – ' + chapter.Name);

            mail.setPlainTextBody(
                'Hello,\n\n' +
                'The chapter "' + chapter.Name + '" has ' +
                chapter.ISOC_Active_Members__c +
                ' active members, which is below 25.\n\n' +
                'Please take necessary action.\n\n' +
                'Regards,\nISOC Team'
            );

            emails.add(mail);
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }

    global void finish(Database.BatchableContext bc) {
        // Optional post-processing
    }
}