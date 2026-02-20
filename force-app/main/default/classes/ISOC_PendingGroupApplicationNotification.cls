global class ISOC_PendingGroupApplicationNotification implements Database.Batchable<SObject>, Database.Stateful, Schedulable{
    
    // Map<CommunityGroupId, List of Applications>
    global Map<Id, List<ISOC_Group_Application__c>> groupApplications = new Map<Id, List<ISOC_Group_Application__c>>();

    // Map<CommunityGroupId, Engagement Manager Email>
    global Map<Id, String> groupManagerEmail = new Map<Id, String>();
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new ISOC_PendingGroupApplicationNotification(), 200);
    }
    
	global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name, ISOC_Community_Group__r.Name, ISOC_Community_Group__r.ISOC_Account__r.ISOC_Engagement_Manager__r.Email, ISOC_Submitted_Date__c, ISOC_Community_Group__r.ISOC_Standing_Status__c, ISOC_Status__c FROM ISOC_Group_Application__c WHERE ISOC_Status__c = \'Pending\' AND ISOC_Community_Group__r.ISOC_Standing_Status__c = \'In Good Standing\' AND ISOC_Submitted_Date__c < LAST_N_DAYS:30 AND ISOC_Community_Group__r.ISOC_Account__r.ISOC_Engagement_Manager__c != NULL';
        return Database.getQueryLocator(query);
    }
    
    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        for(ISOC_Group_Application__c app : (List<ISOC_Group_Application__c>)scope) {

            Id groupId = app.ISOC_Community_Group__c;

            if(!groupApplications.containsKey(groupId)) {
                groupApplications.put(groupId, new List<ISOC_Group_Application__c>());
                groupManagerEmail.put(
                    groupId,
                    app.ISOC_Community_Group__r
                       .ISOC_Account__r
                       .ISOC_Engagement_Manager__r
                       .Email
                );
            }

            groupApplications.get(groupId).add(app);
        }
    }
    
    global void finish(Database.BatchableContext bc) {

        String baseUrl = URL.getOrgDomainUrl().toExternalForm();
        
        // Fetch Org Wide Email Address
        OrgWideEmailAddress owea = [
            SELECT Id 
            FROM OrgWideEmailAddress 
            WHERE Address = 'noreply@isoc.org'
            LIMIT 1
        ];

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for(Id groupId : groupApplications.keySet()) {

            List<ISOC_Group_Application__c> applications = groupApplications.get(groupId);
            String managerEmail = groupManagerEmail.get(groupId);
            String groupName = applications[0].ISOC_Community_Group__r.Name;

            String body = 'Dear Engagement Manager,<br/><br/>';
            body += 'The following applications for <b>' + groupName + '</b> ';
            body += 'have been pending for more than 30 days:<br/><br/>';

            body += '<table border="1" cellpadding="5" cellspacing="0">';
            body += '<tr><th>Application Name</th><th>Submitted Date</th><th>Link</th></tr>';

            for(ISOC_Group_Application__c app : applications) {

                String recordLink = baseUrl + '/' + app.Id;

                body += '<tr>';
                body += '<td>' + app.Name + '</td>';
                body += '<td>' + String.valueOf(app.ISOC_Submitted_Date__c) + '</td>';
                body += '<td><a href="' + recordLink + '">View</a></td>';
                body += '</tr>';
            }

            body += '</table><br/><br/>';
            body += 'Kindly review them at the earliest.<br/><br/>';
            body += 'Regards,<br/>ISOC Team';

            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{managerEmail});
            mail.setSubject('Pending Applications - ' + groupName);
            mail.setHtmlBody(body);
			mail.setOrgWideEmailAddressId(owea.Id);
            emails.add(mail);
        }

        if(!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
    }
}