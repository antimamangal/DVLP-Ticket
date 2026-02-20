global class ISOC_ElectionsOverdueNotification implements Database.Batchable<SObject>, Database.Stateful, Schedulable{
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new ISOC_ElectionsOverdueNotification(), 200);
    }
    
	global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name,  ISOC_Status__c, ISOC_Account__r.ISOC_Engagement_Manager__r.Email, ISOC_Next_Election_Date__c FROM PagesApi__Community_Group__c WHERE ISOC_Status__c != \'Closed\' AND ISOC_Next_Election_Date__c < TODAY AND ISOC_Account__r.ISOC_Engagement_Manager__c != NULL';
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<PagesApi__Community_Group__c> scope) {

        OrgWideEmailAddress owea = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = 'noreply@isoc.org'
            LIMIT 1
        ];
        
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (PagesApi__Community_Group__c groupRec : scope) {

            if (groupRec.ISOC_Account__r != null &&
                groupRec.ISOC_Account__r.ISOC_Engagement_Manager__r != null &&
                groupRec.ISOC_Account__r.ISOC_Engagement_Manager__r.Email != null) {

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

                mail.setToAddresses(new List<String>{
                    groupRec.ISOC_Account__r.ISOC_Engagement_Manager__r.Email
                });

                mail.setSubject('Election Overdue - ' + groupRec.Name);

                mail.setPlainTextBody(
                    'Dear Engagement Manager,\n\n' +
                    'The Community Group "' + groupRec.Name + 
                    '" has an overdue election.\n\n' +
                    'Next Election Date: ' + 
                    String.valueOf(groupRec.ISOC_Next_Election_Date__c) + '\n\n' +
                    'Please take necessary action.\n\n' +
                    'Regards,\nISOC Team'
                );

                mail.setOrgWideEmailAddressId(owea.Id);

                emails.add(mail);
            }
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }

    global void finish(Database.BatchableContext bc) {
        // Optional post-processing
    }
}