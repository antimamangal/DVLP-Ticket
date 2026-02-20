global class ISOC_ACRepresentativeNotification implements Database.Batchable<SObject>, Database.Stateful, Schedulable{
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new ISOC_ACRepresentativeNotification(), 200);
    }
    
	global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name, ISOC_Chapter_Evaluation__r.ISOC_Chapter_AC_Representative_Selected__c, ISOC_Account__r.ISOC_Engagement_Manager__r.Email FROM PagesApi__Community_Group__c WHERE ISOC_Chapter_Evaluation__r.ISOC_Chapter_AC_Representative_Selected__c = false AND ISOC_Status__c != \'Closed\' AND ISOC_Account__r.ISOC_Engagement_Manager__c != null ';
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (SObject obj : scope) {

            PagesApi__Community_Group__c groupComm = (PagesApi__Community_Group__c) obj;

            String managerEmail = groupComm.ISOC_Account__r.ISOC_Engagement_Manager__r.Email;

            if (managerEmail != null) {

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(new List<String>{ managerEmail });
                mail.setSubject('No AC Representative Selected for Community Group');
                
                mail.setPlainTextBody(
                    'Hello,' + '\n\n' +
                    'No AC Representative has been selected for the Community Group: ' + group.Name + '.' + '\n\n' +
                    'Please take the necessary action.' + '\n\n' +
                    'Regards,' + '\n' +
                    'ISOC Team'
                );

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