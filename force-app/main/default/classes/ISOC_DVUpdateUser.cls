public class ISOC_DVUpdateUser {
    
    public static Integer updateData (Integer a) {

        Integer b = a + 1;
        
        System.debug('Hello World and addition is' + b);
        
        return b;
    }
    
 /*   TM Commented out 12/8/23 as the file is marked for deletion and no longer needed

    @InvocableMethod (Label='Update User in Data Vault')
    public static void updateData (List<String> ids) {

        Boolean ISOC_Global_Member = true;
		List<User> userList = [Select Id, FirstName, LastName, Email, Username, FederationIdentifier, IsActive FROM User WHERE Id = :ids];
        
        for (User u : userList) {
            if (u.IsActive == false) {
                System.debug('***User record IsActive = False for: ' + u.Email);
            }
            else {
                if (u.FederationIdentifier == null || u.FederationIdentifier == '') {
                    System.debug('***User Federation Id is not set for: ' + u.Email);
                }
                else {
                    if(System.isFuture() || System.isBatch()){
                        ISOC_DVUpdateUserCallout.makeCallOut(u.FirstName, u.LastName, u.Email, ISOC_Global_Member, u.FederationIdentifier, 200);
                    } else {
                        if(Limits.getFutureCalls() < Limits.getLimitFutureCalls()) {
                            makeFutureCallOut(u.FirstName, u.LastName, u.Email, ISOC_Global_Member, u.FederationIdentifier, 200);
                        } else {
                            System.debug('***@future call was denied for ' + u.Email);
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
*/
}