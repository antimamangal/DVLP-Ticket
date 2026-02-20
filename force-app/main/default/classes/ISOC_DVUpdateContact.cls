public class ISOC_DVUpdateContact {
    
    @InvocableMethod (Label='Update Contact Data in Data Vault')
    public static void updateData (List<String> ids) { //(List <Contact> contactList) {
      
        List<Contact> conList = [SELECT Id, FirstName, LastName, Email, ISOC_Global_Member__c, ISOC_Active_User__r.FederationIdentifier, ISOC_Active_User__r.IsActive FROM Contact WHERE Id IN :ids];
        
        for (Contact c : conList) {
            if (c.ISOC_Active_User__r.IsActive == false) {
                System.debug('***The Contact with email address: ' + c.Email + ' does not have a User record, or the Active User is not stamped to the Contact record');
            }
            else {
                if (c.ISOC_Active_User__r.FederationIdentifier == null || c.ISOC_Active_User__r.FederationIdentifier == '') {
                    System.debug('***The Federation Id is not set for the Contact with email address: ' + c.Email);
                }
                else {
                    if(System.isFuture() || System.isBatch()){
                        ISOC_DVUpdateUserCallout.makeCallOut(c.FirstName, c.LastName, c.Email, c.ISOC_Global_Member__c, c.ISOC_Active_User__r.FederationIdentifier, 200);
                    } else {
                        if(Limits.getFutureCalls() < Limits.getLimitFutureCalls()) {
                            makeFutureCallOut(c.FirstName, c.LastName, c.Email, c.ISOC_Global_Member__c, c.ISOC_Active_User__r.FederationIdentifier, 200);
                        } else {
                            System.debug('***@future call was denied for ' + c.Email);
                        }
                    }
            	}
            }
        }
    }
    
    @future (callout=true)
    public Static void makeFutureCallOut (String FirstName, String LastName, String Email, Boolean GlobalMember, String FederationIdentifier, Integer anticipatedSuccessCode) {
       ISOC_DVUpdateUserCallout.makeCallOut(FirstName, LastName, Email, GlobalMember, FederationIdentifier, 200);
    }
        
        
        
        
        /* String cid = contactList.get(0).ID;

		Contact c = [Select Id, Email, FirstName, LastName, ISOC_Global_Member__c FROM Contact WHERE Id = :cid];
		List<User> userList = [Select Id, FederationIdentifier, Email, Username FROM User WHERE Username = :c.Email LIMIT 1];

        if (userList.size() > 0) {
            User u = userList[0];

            System.debug('********Parameter values***********');    
            System.debug('***SFDC: contactList id: ' + c.Id);
            System.debug('***SFDC: contactList fname: ' + c.FirstName);
            System.debug('***SFDC: contactList lname: ' + c.LastName);
            System.debug('***SFDC: contactList email: ' + c.Email);
            System.debug('***SFDC: contactList ismember: ' + c.ISOC_Global_Member__c);
            System.debug('***SFDC: contactList fedid: ' + u.FederationIdentifier);
           
            Boolean GlobalMember = c.ISOC_Global_Member__c;
            ISOC_DVUpdateUserCallout.makeCallOut(c.FirstName, c.LastName, u.Email, GlobalMember, u.FederationIdentifier, 200);
        }
        else {
            System.debug('***SFDC: no user record');
        }*/
        
        
    //} 
}