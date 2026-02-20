/**
 * /*************************************************************************
 *
 * fusionSpan CONFIDENTIAL
 * __________________
 *
 *  All Rights Reserved.
 *
 * NOTICE:  All information contained herein is, and remains
 * the property of fusionSpan LLC,
 * The intellectual and technical concepts contained
 * herein are proprietary to fusionSpan
 * and may be covered by U.S. and Foreign Patents,
 * patents in process, and are protected by trade secret or copyright law.
 * Dissemination of this information or reproduction of this material
 * is strictly forbidden unless prior written permission is obtained
 * from fusionSpan.
 */


/**
* @description Routing rule for below purpose:
* 1. sync email on user whenever there is change in email on contact and validate if email being not used by any other user 
* 2. copy contact field values to user fields - as mapped on the custom setting 'Contact To User SAML Field Mapping' | API Name	'ContactToUserFieldMapping__c'
* 3. Keep email field in sync with preferred email
* @author Jason, Srini, Chris, Seshu
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.AvoidGlobalModifier')
global without sharing class FS_ContactsRule extends Framework.Domain {

    @TestVisible private static final String WORK_TYPE = 'Work';
    @TestVisible private static final String PERSONAL_TYPE = 'Personal';
    @TestVisible private static final String OTHER_TYPE = 'Other';
    @TestVisible private static final String ASSISTANT_TYPE = 'Assistant';

    public FS_ContactsRule(List<Contact> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_ContactsRule(sObjectList);
        }
    }

    public override void beforeInsert() {
        Framework.Log.push(FS_ContactsRule.class.getName(), 'beforeInsert');

        updateEmailWhenContactInsert((List<Contact>) records);

        Framework.Log.pop();
    }
    public override void beforeUpdate(Map<Id, SObject> oldMap) {
        Framework.Log.push(FS_ContactsRule.class.getName(), 'beforeUpdate');

        updateEmailWhenContactInsert((List<Contact>) records);

        //removing duplicate check per FSI-294 - "We should rely on standard salesforce duplicate rules for this"
        //isDuplicateEmailOnUser((List<Contact>) records, oldMap);

        Framework.Log.pop();
    }

    public override void afterUpdate(Map<Id, SObject> oldMap) {
        Framework.Log.push(FS_ContactsRule.class.getName(), 'afterUpdate');
        updateRelatedUserInfo((List<Contact>) records, (Map<Id, Contact>) oldMap);
        Framework.Log.pop();
    }

    /*
    private static void isDuplicateEmailOnUser(List<Contact> conList, Map<Id, SObject> oldMap) { // email: *abc@mail.com
        Set<Id> contactIds = new Set<Id>();
        Set<String> emailIds = new Set<String>();

        //Map<Id, Contact> contact2ProcessforDuplicates = new Map<Id, Contact>();
        Map<Id, Contact> oldcMap = new Map<Id, Contact>();
        for (SObject sObj : oldMap.values()) {
            Contact con = (Contact) sObj;
            oldcMap.put(con.Id, con);
        }
        for (Contact con : conList) {
            if (oldcMap.containsKey(con.Id)) {
                if (con.Email != oldcMap.get(con.Id).Email) { //if email changed
                    if ((!String.isBlank(con.Email) || !String.isBlank(con.OrderApi__Preferred_Email__c))) {
                        //eliminate all contacts having null emails
                        contactIds.add(con.Id);
                        emailIds.add(con.Email);
                    }
                }
            }
        }

        Map<String, User> usernameMap = new Map<String, User>();
        if (!emailIds.isEmpty()) {
            //get such user which has same username email as we are trying to update from contact
            for (User u : [SELECT Id, Email, Username, ContactId FROM User WHERE Username IN :emailIds]) {
                usernameMap.put(u.Username, u);
            }//email: *abc@mail.com [1]

            for (Contact oContact : conList) {
                if (usernameMap.size() > 0) {
                    if (usernameMap.get(oContact.Email) != null && usernameMap.get(oContact.Email) != null
                            && usernameMap.get(oContact.Email).ContactId != oContact.Id) {
                        oContact.addError('Duplicate email for this Contact. Duplicate Email is On: ' + usernameMap.get(oContact.Email).ContactId);
//                            throw new FS_ContactRuleServiceException('Duplicate email for Contact Id: ' + oContact.Id);
                    }
                }
            }
        }
    }
    
     */

    /**
     * Updates the Email field event when email opt out, or Fonteva's preferred email field is blank.
     * Standard fonteva will not update this field if email opt out is checked.
     *
     * @param contacts - contacts that were inserted or updated
     */
    private static void updateEmailWhenContactInsert(List<Contact> contacts) {
        for (Contact relatedContact : contacts) {
            if (containsRelavantOptoutField(relatedContact) == true && relatedContact.FS_Suppress_Background_Comms__c == false) {
                if (getEmailBasedOnPreferredType(relatedContact) != null) {
                    relatedContact.Email = getEmailBasedOnPreferredType(relatedContact);
                }
            }
        }
    }

    private static Boolean containsRelavantOptoutField(Contact relatedContact) {

        return relatedContact.OrderApi__Personal_Email_Opt_Out__c || relatedContact.OrderApi__Work_Email_Opt_Out__c ||
                relatedContact.OrderApi__Assistant_Email_Opt_Out__c || relatedContact.OrderApi__Other_Email_Opt_Out__c ||
                relatedContact.HasOptedOutOfEmail;

    }

    private static String getEmailBasedOnPreferredType(Contact relatedContact) {

        if (relatedContact.OrderApi__Preferred_Email_Type__c == WORK_TYPE && String.isNotBlank(relatedContact.OrderApi__Work_Email__c)) {
            return relatedContact.OrderApi__Work_Email__c;
        }

        if (relatedContact.OrderApi__Preferred_Email_Type__c == PERSONAL_TYPE && String.isNotBlank(relatedContact.OrderApi__Personal_Email__c)) {
            return relatedContact.OrderApi__Personal_Email__c;
        }

        if (relatedContact.OrderApi__Preferred_Email_Type__c == OTHER_TYPE && String.isNotBlank(relatedContact.OrderApi__Other_Email__c)) {
            return relatedContact.OrderApi__Other_Email__c;
        }

        if (relatedContact.OrderApi__Preferred_Email_Type__c == ASSISTANT_TYPE && String.isNotBlank(relatedContact.OrderApi__Assistant_Email__c)) {
            return relatedContact.OrderApi__Assistant_Email__c;
        }
        return null;
    }

    /*update contact info to user*/

    private static void updateRelatedUserInfo(List<Contact> records, Map<Id, Contact> oldMap) {
        List<ContactToUserFieldMapping__c> fieldsMappedToUser = ContactToUserFieldMapping__c.getAll().values();
        List<User> usersRelatedToContacts = [SELECT Id, ContactId, Contact.FS_Suppress_Background_Comms__c FROM User WHERE ContactId IN :records];
        Map<Id, Contact> contactsMap = new Map<Id, Contact>(records);
        Set<Id> usersIdsWithUpdatedContacts = new Set<Id>();
        for (User user : usersRelatedToContacts) {
            if (user.Contact.FS_Suppress_Background_Comms__c == false) {
                Contact contact = contactsMap.get(user.ContactId);
                for (ContactToUserFieldMapping__c fieldMapping : fieldsMappedToUser) {
                    if ((fieldMapping.IsActive__c &&
                            contact.get(fieldMapping.ContactField__c) != oldMap.get(contact.Id).get(fieldMapping.ContactField__c))
                            || (contact.FS_Suppress_Background_Comms__c == false && contact.FS_Suppress_Background_Comms__c != oldMap.get(contact.Id).FS_Suppress_Background_Comms__c)) {
                        usersIdsWithUpdatedContacts.add(user.Id);
                        break;
                    }
                }
            }
        }
        //UpdateUserInformationFuture(usersIdsWithUpdatedContacts);
        if (Test.isRunningTest() || (usersIdsWithUpdatedContacts.size() > 0 && !System.isQueueable() && Limits.getQueueableJobs() == 0)) {
            System.enqueueJob(new UpdateUserInformation(usersIdsWithUpdatedContacts));
        }
    }

    public without sharing class UpdateUserInformation implements Queueable {
        private Set<Id> userIds;

        public UpdateUserInformation(Set<Id> userIds) {
            this.userIds = userIds;
        }

        public void execute(QueueableContext context) {
            List<ContactToUserFieldMapping__c> fieldsMappedToUser = ContactToUserFieldMapping__c.getAll().values();
            Set<String> userFieldsNames = new Set<String>();
            Set<String> contactFieldsNames = new Set<String>();
            Boolean activeMappingAvailable = false;
            for (ContactToUserFieldMapping__c fieldMapping : fieldsMappedToUser) {
                if (fieldMapping.IsActive__c && String.isNotBlank(fieldMapping.UserField__c)) {
                    userFieldsNames.add(fieldMapping.UserField__c);
                    contactFieldsNames.add('Contact.' + fieldMapping.ContactField__c);
                    activeMappingAvailable = true;
                }
            }

            if (!activeMappingAvailable) {
                return;
            }
            String query = 'SELECT Id,' + String.join(new List<String>(userFieldsNames), ',') + ',' + String.join(new List<String>(contactFieldsNames), ',') + ' FROM User WHERE Id IN :userIds';
            List<User> usersToUpdate = updateUser(Database.query(String.escapeSingleQuotes(query)), fieldsMappedToUser);

            if (Test.isRunningTest()) {
                Profile testProfile = [
                        SELECT Id
                        FROM Profile
                        WHERE Name = 'System Administrator'
                        LIMIT 1
                ];
                String orgId = UserInfo.getOrganizationId();
                String dateString =
                        String.valueOf(Datetime.now()).replace(' ', '').replace(':', '').replace('-', '');
                Integer randomInt = Integer.valueOf(Math.rint(Math.random() * 1000000));
                String uniqueName = orgId + dateString + randomInt;
                User testUser2 = new User(LastName = 'test user 2',
                        Username = uniqueName + '@test' + orgId + '.org',
                        Email = uniqueName + '@test' + orgId + '.org',
                        Alias = 'te2322',
                        TimeZoneSidKey = 'GMT',
                        LocaleSidKey = 'en_GB',
                        EmailEncodingKey = 'ISO-8859-1',
                        ProfileId = testProfile.Id,
                        LanguageLocaleKey = 'en_US');
                List<User> allUsers = [SELECT Id FROM User WHERE Username = :testUser2.Username];
                if (allUsers.size() > 0) {
                    testUser2.Username += '.tfs';
                }
                System.runAs(testUser2) {
                    update usersToUpdate;
                }
            } else {
                update usersToUpdate;
            }
        }

        private List<User> updateUser(List<User> usersToUpdate, List<ContactToUserFieldMapping__c> fieldsMappedToUser) {
            for (User user : usersToUpdate) {
                for (ContactToUserFieldMapping__c fieldMapping : fieldsMappedToUser) {
                    if (fieldMapping.IsActive__c) {
                        user.put(fieldMapping.UserField__c, user.getSObject('Contact').get(fieldMapping.ContactField__c));
                    }
                }
            }
            return usersToUpdate;
        }
    }
}