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
 * 
 * Custom modifications have been made to the below on behalf of ISOC by Alex Carstairs, Slalom and Tolu McCary
 */
/**
 * @description FS_NewUserRegistrationController
 * Controller class for FS_NewUserReg component, handles user creation and validation of data.
 * It covers 2 scenarios for new user registration
 * 1.Domain Matching 2.Account Search(Table Display / Type-Ahead)
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList')
public without sharing class FS_NewUserRegistrationController {
    private static Set<String> pickListFields;

    private static List<FS_New_User_Reg_Settings__mdt> testSettings;

    @TestVisible
    private static void setTestSettings(List<FS_New_User_Reg_Settings__mdt> testSettingsIn) {
        testSettings = testSettingsIn;
    }

    /**
     * @description Retrieves the custom metadata setting based on the passed in label
     * @param settingLabel - passed in label
     *
     * @return A custom metadata record matching the name passed in
     */
    public static FS_New_User_Reg_Settings__mdt getCustomMetaDataSetting(String settingLabel) {
        if(Test.isRunningTest() && testSettings != null) {
            return testSettings.get(0);
        } else {
            for (FS_New_User_Reg_Settings__mdt currentSetting : FS_New_User_Reg_Settings__mdt.getAll().values()) {
                if (currentSetting.Label == settingLabel) {
                    return currentSetting;
                }
            }
        }

        return null;
    }

    /**
     * @description returns whether or not the user is a guest user in a map.
     * If the user type is Guest, then it add the following entry to the map
     * isGuestUser => true
     * Otherwise it adds isGuestUser => false
     * @return a map with the key isGuestUser filed out to true or false
     */
    @AuraEnabled
    public static Map<String, Object> getUserStatus() {
        Map<String, Object> result = new Map<String, Object>();
        result.put('isGuestUser', UserInfo.getUserType() == 'Guest');
        return result;
    }

    /**
     * @description sets the appropriate variables for the aura component so that it can
     * render the correct new user registration page
     * @param settingName - a map containing the new user registration settings to be used by the aura component
     *
     * @return
     */
    @AuraEnabled
    public static Map<String, Object> newUserRegSetup(String settingName) {
        FS_New_User_Reg_Settings__mdt setting = getCustomMetaDataSetting(settingName);
        Boolean recaptchaEnabled = setting?.FS_Enable_reCaptcha__c;

        if(recaptchaEnabled == null) {
            recaptchaEnabled = true;
        }

        Map<String, Object> result = new Map<String, Object>();
        try {
            result.put('isGuestUser', UserInfo.getUserType() == 'Guest');
            result.put('userId', UserInfo.getUserId());
            result.put('recaptchaEnabled', recaptchaEnabled);
            result.put('bucketAccountId', setting?.FS_Self_Registration_Bucket_Account__c);
            result.put('requiresAccountOnSave', !setting?.FS_Save_Without_Account__c);
            result.put('allowAccountCreation', setting?.FS_Allow_Account_Creation__c);
            result.put('newAccountFieldSet', setting?.FS_Create_Account_Field_Set__c);
            result.put('newContactFieldSet', setting?.FS_Create_Contact_Field_Set__c);
            result.put('setPassword', setting?.FS_Set_Password__c);
            result.put('emailFieldApiName', setting?.FS_Verify_Email_Field__c != null ? setting?.FS_Verify_Email_Field__c : 'Email');

            if (String.isNotBlank(setting?.FS_Company_Search_Columns_Field_Set__c)) {
                result.put('accountColumnsFSet', FS_OrganizationSearchController.getFieldSets('Account', setting?.FS_Company_Search_Columns_Field_Set__c, false, false));
            }
            result.put('companySearchColumns', setting?.FS_Company_Search_Columns_Field_Set__c);

            if (String.isNotBlank(setting?.FS_Company_Search_Field_Set__c)) {
                result.put('accountSearchFSet', FS_OrganizationSearchController.getFieldSets('Account', setting?.FS_Company_Search_Field_Set__c, false, true));
            }

            result.put('companySearchFields', setting?.FS_Company_Search_Field_Set__c);
            result.put('fieldSetNewAccount', FS_OrganizationSearchController.getFieldSets('Account', setting?.FS_Create_Account_Field_Set__c, true, false));

            List<Map<String,Object>> mainFieldSet = getFieldSets('Contact', setting?.FS_Create_Contact_Field_Set__c);
            result.put('fieldSetNewContact', mainFieldSet);

            if (String.isNotBlank(setting?.FS_Self_Registration_Contact_Fieldset__c)) {
                List<Map<String,Object>> additionalFieldSet = getFieldSets('Contact', setting?.FS_Self_Registration_Contact_Fieldset__c);
                result.put('selfRegAdditionalQuestions', escapeDuplicatedFields(additionalFieldSet,mainFieldSet));
            }
            if(String.isNotBlank(setting?.FS_Ind_Additional_Questions_Fieldset__c)){
                List<Map<String,Object>> additionalIndFieldSet = getFieldSets('Contact', setting?.FS_Ind_Additional_Questions_Fieldset__c);
                result.put('individualAccountAdditionalQuestions', escapeDuplicatedFields(additionalIndFieldSet,mainFieldSet));
            }

        } catch (Exception e) {
            throw new AuraHandledException('An error occurred: ' +  e.getMessage() + '; '
                    + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
        }
        return result;
    }

    /**
     * Called by the Aura component to verify the email submitted from the Verify Email page
     * ensures that captcha is correct if enabled.
     *
     * @param emailAddress - the user's email
     * @param validationTokenString - recaptcha string to verify
     * @param isDomainMatching - true if domain matching is set
     * @param settingName - the custom metadata setting to use
     *
     * @return A map with one of the following values:
     * Error => the error message
     * CaptchaVerifyFailed => this key is inserted and is set to true when rechaptcha check fails
     * Banned Email => this key is inserted and is set to true when the email domain matches a banned domain
     * User Exists => this key is inserted and is set to true when there is an active user with this email address
     * Contact Exists => this key is inserted and is set to true when contact email match is true and there is an active a contact with this email, but no active user record
     * Not Exists => this key is inserted and is set to true when there is no contact or user with that email
     * Create New Account => Used in domain matching. This key is inserted and is set to true when a new account needs to be created
     * Account List => Used in domain matching. This key is inserted and is set to true there are one or more accounts to pick from
     * Matched Bucket Account => Used in domain matching. This key is inserted and is set to true if the users email matches the bucket account
     *
     */
    @AuraEnabled
    public static Map<String, Object> checkEmail(String emailAddress, String validationTokenString,
                                                    Boolean isDomainMatching, String settingName) {

        Map<String, Object> result = new Map<String, Object>();
        FS_New_User_Reg_Settings__mdt setting = getCustomMetaDataSetting(settingName);
        String ownerId = setting?.FS_Admin_Id__c;
        Boolean reCaptchaEnableValue = (setting?.FS_Enable_reCaptcha__c == null) ? true : setting.FS_Enable_reCaptcha__c;
        String whereQueryString = setting?.FS_Accounts_To_Display__c;
        String bannedEmailsString = setting?.FS_Banned_Email_Domains__c;
        Boolean isContactEmailMatch = setting?.FS_Contact_Email_Match__c;
        String bucketAccount = setting?.FS_Self_Registration_Bucket_Account__c;
        String selfRegDomainMatchingEmailDomains = setting?.FS_Self_Registration_Email_Domains__c;
        String emailFieldApiName = setting?.FS_Verify_Email_Field__c != null ? setting?.FS_Verify_Email_Field__c : 'Email';

        if (String.isBlank(ownerId)) {
            //This error message will be logged in console and not displayed to the user
            result.put('Error', 'AdminId was not set');
            return result;
        }

        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            result.put('CaptchaVerifyFailed', true);
            return result;
        }

        Savepoint sp = Database.setSavepoint();
        try {
            if(String.isNotBlank(bannedEmailsString) && bannedEmailsString.contains(emailAddress.substringAfter('@').toLowerCase())){
                result.put('Banned Email', true);
                return result;
            }

            List<User> users = [SELECT Id FROM User WHERE Username = :emailAddress];//NOPMD
            if (!users.isEmpty()) {
                result.put('User Exists', true);
                return result;
            } else {
                List<Contact> contacts = new List<Contact>();
                if(isContactEmailMatch){
                    contacts = checkAndUpdateContactBasedOnOrgType(emailAddress, emailFieldApiName);
                }
                if (!contacts.isEmpty() && isContactEmailMatch) {
                    List<User> tempUsers = [SELECT Id FROM User WHERE ContactId = :contacts[0].Id];//NOPMD
                    if (tempUsers.isEmpty()) {
                        Account tempAccount = new Account(Id = contacts[0].AccountId, OwnerId = ownerId);
                        update tempAccount; //NOPMD

                        User user = new User(
                                LastName = contacts[0].LastName,
                                FirstName = contacts[0].FirstName,
                                Alias = contacts[0].FirstName == null ? contacts[0].LastName.left(8) : (contacts[0].FirstName.substring(0, 1) + contacts[0].LastName).left(8),
                                Email = emailAddress,
                                Username = emailAddress,
                                IsActive = true,
                                TimeZoneSidKey = getOrgDefaultTimeZone(),
                                LanguageLocaleKey = 'en_US',
                                EmailEncodingKey = 'UTF-8',
                                LocaleSidKey = 'en_US',
                                ContactId = contacts[0].Id,
                                CommunityNickname = ((emailAddress.substringBefore('@')).left(20) + '.' + String.valueOf(Math.abs(Crypto.getRandomLong()))).left(40)
                        );
                        if(Test.isRunningTest()) {
                            PermissionSet customPermissionSet = [ //NOPMD
                                    SELECT Id, ProfileId, Profile.Name
                                    FROM PermissionSet
                                    WHERE IsOwnedByProfile = TRUE
                                    AND IsCustom = TRUE
                                    AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1
                            ];
                            user.ProfileId = customPermissionSet.ProfileId;
                        }
                        // TM modification: 05/31/21, replaced Site.createExternalUser(user, tempAccount.Id); with the below
                        Id userId = Site.createExternalUser(user, tempAccount.Id); 
                		result.put('Contact Exists', true);
                        result.put('UserId', userId); // TM addition: 05/31/21
                        result.put('Success', true); // TM addition: 05/31/21
                    }else{
                        result.put('User Exists', true);
                        return result;
                    }
                } else {
                    result.put('Not Exists', true);
                    if(isDomainMatching){
                        Map<String, Object> emailDomainMatchResult
                                = getEmailDomainMatchResult(emailAddress, whereQueryString,bucketAccount, selfRegDomainMatchingEmailDomains);
                        if (emailDomainMatchResult.get('Create New Account') == true) {
                            result.put('Create New Account', true);
                        } else if (emailDomainMatchResult.get('Account List') != null) {
                            result.put('Account List', emailDomainMatchResult.get('Account List'));
                        }
                        if(emailDomainMatchResult.get('Matched Bucket Account') != null){
                            result.put('Matched Bucket Account', emailDomainMatchResult.get('Matched Bucket Account'));
                        }
                    }else{
                        result.put('Create New Account', true);
                    }
                }
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
            result.put('Error', e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
            Database.rollback(sp);
        }
        return result;
    }

    /**
     * Removes duplicates from inserted record. Only the first value seen is stored
     * @param listOfMapToEscape - list of map containing fields to de-dup
     * @param listOfExistingMap - another list of maps containing fields to de-dup
     *
     * @return list of maps of de-duped records
     */
    private static List<Map<String,Object>> escapeDuplicatedFields(List<Map<String,Object>> listOfMapToEscape, List<Map<String,Object>> listOfExistingMap) {
        List<Map<String,Object>> fieldsWithoutDuplicates = new List<Map<String,Object>>();
        for(Map<String,Object> fieldMapToEscape : listOfMapToEscape) {
            Boolean isDuplicate = false;
            for(Map<String,Object> existingMap : listOfExistingMap) {
                if(fieldMapToEscape.get('APIName') == existingMap.get('APIName')) {
                    isDuplicate = true;
                }
            }
            if(!isDuplicate) {
                fieldsWithoutDuplicates.add(fieldMapToEscape);
            }
        }
        return fieldsWithoutDuplicates;
    }

    /**
     * @description Sends a reset password to the specified address.
     * @param emailAddress - the email address to send the reset password too
     *
     * @return - A map with User Exists => true if a user with a username matching that address is found
     *  User Exists => false otherwise
     */
    @TestVisible
    private static Map<String, Object> resetPassword(String emailAddress) {
        Savepoint sp = Database.setSavepoint();
        Map<String, Object> result = new Map<String, Object>();
        try {
            List<User> users = [SELECT Id FROM User WHERE Username = :emailAddress];//NOPMD
            if (!users.isEmpty()) {
                System.resetPassword(users[0].Id, true);
                result.put('User Exists', true);
            } else {
                result.put('User Exists', false);
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
            result.put('Error', e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
            Database.rollback(sp);
        }
        return result;
    }

    /**
     * @description return the bucket account record based on the setting specified
     * @param validationTokenString - the token to validate recaptcha
     * @param settingName - the custom metadata setting
     *
     * @return A map with one of the following values:
     *  CaptchaVerifyFailed => true - if recaptcha entry is not valid
     *  NoBucketAccountId => true - if there is no bucket account for the custom metadata setting specified by settingName
     *  Account => The bucket account record
     *  NoBucketAccountFound => true if there is no account found for that bucket account id specified in the custom metadata settings
     */
    @AuraEnabled
    public static Map<String, Object> getBucketAccountRecord(String validationTokenString,
                                                                        String settingName){

        FS_New_User_Reg_Settings__mdt setting = FS_NewUserRegistrationController.getCustomMetaDataSetting(settingName);
        Boolean reCaptchaEnableValue = setting?.FS_Enable_reCaptcha__c == null ? true : setting.FS_Enable_reCaptcha__c;
        String bucketAccountId = setting?.FS_Self_Registration_Bucket_Account__c;

        Map<String, Object> result = new Map<String, Object>();

        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            result.put('CaptchaVerifyFailed', true);
        } else if(String.isBlank(bucketAccountId)) {
            result.put('NoBucketAccountId', true);
        } else {
            List<Account> aList = [SELECT Id, Name FROM Account WHERE Id = :bucketAccountId  WITH SECURITY_ENFORCED LIMIT 1];
            if(aList.size() > 0) {
                result.put('Account', aList[0]);
            } else {
                result.put('NoBucketAccountFound', true);
            }
        }

        return result;
    }

    /**
     * @description Creates a new account record or changes the owner of the one passed in to the specified user before insertion
     *
     * @param newContact - The contact to create
     * @param ownerId - the user specified in the custom metadata settings
     * @param accountSuffix - the suffix that should be added to the account name
     * @param newAccount - an account record.
     *    If null a new one is created based on contact first name, last name and account suffix
     *    Otherwise the owner field is updated to the specified user
     *
     * @return the account that was inserted
     */
    private static Account createAccountForRegistration(Contact newContact, String ownerId, String accountSuffix,Account newAccount) {
        if(newAccount == null){
            Account account = new Account(
                    Name = newContact.FirstName +  ' ' + newContact.LastName,
                    OwnerId = ownerId,
                    FS_Created_By_Customer__c = true
            );
            if(String.isNotBlank(accountSuffix)) {
                account.Name += ' ' + accountSuffix;
            }
            newAccount = account;
        } else{
            newAccount.OwnerId = ownerId;
            newAccount.FS_Created_By_Customer__c = true;
        }

        insert newAccount;
        return newAccount;
    }

    /**
     * @description Create the contact and user record as needed
     *
     * @param operation
     * @param newContactStr
     * @param newAccountStr
     * @param password
     * @param settingName
     * @param startURL
     * @param loginURL
     * @param validationTokenString
     *
     * @return a map containing the status of the creation
     */
    @AuraEnabled
    public static Map<String, Object> createContactAndUser(String operation, String newContactStr, String newAccountStr, String password,
        String settingName, String startURL, String loginURL, String validationTokenString) {

        FS_New_User_Reg_Settings__mdt settings = getCustomMetaDataSetting(settingName);

        Boolean reCaptchaEnableValue = (settings?.FS_Enable_reCaptcha__c == null) ? true : settings.FS_Enable_reCaptcha__c;
        Boolean allowSaveWithoutAccount = settings?.FS_Save_Without_Account__c;
        String newAccountContactOwnerId = settings?.FS_Admin_Id__c;
        String bucketAccountId = settings?.FS_Self_Registration_Bucket_Account__c;
        String accountSuffix = settings?.FS_Individual_Account_Suffix__c;
        String createAccountFieldSet = settings?.FS_Create_Account_Field_Set__c;
        String createContactFieldSet = settings?.FS_Create_Contact_Field_Set__c;
        String contactAdditionalQuestions = settings?.FS_Self_Registration_Contact_Fieldset__c;
        String individualAccountAdditionalQuestions = settings?.FS_Ind_Additional_Questions_Fieldset__c;
        String emailFieldApiName = settings?.FS_Verify_Email_Field__c != null ? settings?.FS_Verify_Email_Field__c : 'Email';

        Map<String, Object> result = new Map<String, Object>();
        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            result.put('CaptchaVerifyFailed', true);
            return result;
        }
        Contact newContact = (Contact)JSON.deserialize(newContactStr, Contact.class);
        Account newAccount = (Account)JSON.deserialize(newAccountStr, Account.class);

        //CRUD + FLS Check for Contact
        newContact = (Contact) checkFieldLevelSecurityForObject(createContactFieldSet,contactAdditionalQuestions,individualAccountAdditionalQuestions,newContact,'Contact');

        //CRUD + FLS Check for Account
        if(newAccount != null && operation == 'createAccount') {
            newAccount = (Account) checkFieldLevelSecurityForObject(createAccountFieldSet, '', '', newAccount, 'Account');
        }

        if(operation == 'useBucketAccount') {
            newContact.AccountId = bucketAccountId;
        }
        Savepoint sp = Database.setSavepoint();
        try {
            createNewContact(operation, newAccount, newContact, allowSaveWithoutAccount, newAccountContactOwnerId, accountSuffix, emailFieldApiName);

            String firstName = newContact.FirstName;
            if (firstName == null) {
                firstName = 'Q';
            }

            User user = new User(
                    LastName = newContact.LastName,
                    FirstName = newContact.FirstName,
                    Alias = (firstName.substring(0, 1) + newContact.LastName).left(8),
                    Email = (String)newContact.get(emailFieldApiName),
                    Username = (String)newContact.get(emailFieldApiName),
                    IsActive = true,
                    TimeZoneSidKey = getOrgDefaultTimeZone(),
                    LanguageLocaleKey = 'en_US',
                    EmailEncodingKey = 'UTF-8',
                    LocaleSidKey = 'en_US',
                    ContactId = newContact.Id,
                    CommunityNickname = ((((String)newContact.get(emailFieldApiName)).substringBefore('@')).left(20) + '.' + String.valueOf(Math.abs(Crypto.getRandomLong()))).left(40)
            );
            if(Test.isRunningTest()) {
                PermissionSet customPermissionSet = [ //NOPMD
                    SELECT Id, ProfileId, Profile.Name
                    FROM PermissionSet
                    WHERE IsOwnedByProfile = TRUE
                    AND IsCustom = TRUE
                    AND Profile.UserLicense.Name = 'Customer Community Login' LIMIT 1
                ];
                user.ProfileId = customPermissionSet.ProfileId;
            }
            if(newContact.AccountId == null) {
                newContact = [SELECT AccountId FROM Contact WHERE Id = : newContact.Id WITH SECURITY_ENFORCED ];
            }
            if(String.isNotBlank(password)){
                Site.createExternalUser(user, newContact.AccountId, password);
                String strURL = EncodingUtil.urlDecode(startURL,'UTF-8');
                if (!Test.isRunningTest()) {
                    String returnURL = Site.login(user.Username, password, strURL).getUrl();
                    result.put('ReturnURL', returnURL);
                }
                result.put('Success', true);
            } else {
                /* Original Version commented out by TM 06/06/23
                Site.createExternalUser(user, newContact.AccountId);
                result.put('ReturnURL', loginURL);
                result.put('MailSent', true);
				*/
                
                // Update 05/19/2023 - Alex Carstairs, Slalom, Site.createExternalUser(user, newContact.AccountId);
                Id userId = Site.createExternalUser(user, newContact.AccountId); 
            
                result.put('UserId', userId); // Update 05/19/2023 - Alex Carstairs, Slalom
                result.put('Success',true);
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, e.getLineNumber());
            System.debug(LoggingLevel.ERROR, e.getMessage());
            System.debug(LoggingLevel.ERROR, e.getCause());
            result.put('Error', e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
            Database.rollback(sp);
        }
        return result;
    }
    
    // Update 05/19/2023 - Alex Carstairs, Slalom
    // Added method to complete the list of callouts needed to create the Azure B2C user and send the user to the set password URL 
    // Modified 05/28/2023 - Tolu McCary - bypassed call to ISOC_NewUserRegistrationHelper to create Azure user in order to successfully save Fed Id to SF user record
    @AuraEnabled
    public static Map<String, Object> createAzureUser(String userId) {
        Map<String, Object> result = new Map<String, Object>();
        try{
            // Retrieve newly created user
            User commUser = [SELECT Id, Email, FirstName, LastName, ContactId, Contact.ISOC_Global_Member__c FROM User WHERE Id = :userId LIMIT 1];
           
            // Get AzureB2C Token
            String ACCESS_TOKEN = '';
            ACCESS_TOKEN = ISOC_SelfRegistrationCallout.getAzureB2CToken();
            
            // Create AzureB2C User
            String commUserFederationId = ISOC_SelfRegistrationCallout.createAzureB2CUser(ACCESS_TOKEN, commUser);
           
            // Save AzureB2C ID to SF User Federation ID
            if(!String.isEmpty(commUserFederationId)) {
            	result.put('commUserFederationId', commUserFederationId);
            	commUser.FederationIdentifier = commUserFederationId;
                
                // Set User's MFA in AzureB2C
            	//String updateResult = ISOC_SelfRegistrationCallout.updateAzureB2CMFA(commUser.Email, ACCESS_TOKEN, commUserFederationId);
               // result.put('MFASet', updateResult);
                
                // update SF User record
                update(commUser);
                result.put('FederationId', commUser.FederationIdentifier);
                
                // redirect user to AzureB2C Password Reset page
                // TM update on 07/18/23 to pass email parameter to function
                String emailAdd = commUser.Email;
                String setPasswordUrl = ISOC_NewUserRegistrationHelper.getPasswordUrl(emailAdd);  
                
                // String setPasswordUrl = ISOC_NewUserRegistrationHelper.createAzureB2CUser(commUser);
           		result.put('ReturnURL', setPasswordUrl);
            } 
            
            result.put('Success', true);
        }
        catch(Exception e) {
            result.put('Error', e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
        }
        return result;
    }    

    /**
     * @description Check if email entered matches self registration email domain
     * @param emailDomain the email domain entered by the user
     * @param selfRegDomainMatchingEmailDomains the domains to check against
     *
     * @return true if there is a match
     */
    private static Boolean emailMatchesSelfRegDomainEmails(String emailDomain, String selfRegDomainMatchingEmailDomains) {
        Boolean matches = true;
        if(!String.isBlank(selfRegDomainMatchingEmailDomains)) {
            matches = false;
            for (String currDomain : selfRegDomainMatchingEmailDomains.split(',')) {
                System.debug(LoggingLevel.DEBUG, 'Matching :' + emailDomain + ' to ' + currDomain);
                if(emailDomain == currDomain.trim().toLowerCase()) {
                    matches = true;
                    break;
                }
            }
        }

        return matches;
    }

    /**
     * @description Create a new contact from the user details entered
     * @param operation one of the following 'useBucketAccount', 'useExistingAccount', 'createAccount'
     * @param newAccount the account record to create or link to
     * @param newContact the contact to created
     * @param allowSaveWithoutAccount whether or not to create the contact without an account. (This assumes other customizations will fill out the account field instead)
     * @param newAccountContactOwnerId the salesforce user who should own the record
     * @param accountSuffix the suffix to add to an account name if the system needs to create one based on contact info
     * @param emailFieldApiName what field is the email being stored on, on the contact.
     */
    private static void createNewContact(String operation, Account newAccount, Contact newContact, Boolean allowSaveWithoutAccount, String newAccountContactOwnerId, String accountSuffix, String emailFieldApiName)
    {
        if (operation == 'useBucketAccount' || operation == 'useExistingAccount' || operation == 'createAccount') {
            if(newAccount != null && newAccount.Id != null && String.isNotBlank(newAccount.Id)) {
                newContact.AccountId = newAccount.Id;
            } else if(allowSaveWithoutAccount) {
                newAccount = createAccountForRegistration(newContact, newAccountContactOwnerId, accountSuffix,null);
                newContact.AccountId = newAccount.Id;
            } else if(operation == 'createAccount'){
                newAccount = createAccountForRegistration(newContact, newAccountContactOwnerId, accountSuffix,newAccount);
                newContact.AccountId = newAccount.Id;
            } else {
                throw new AuraHandledException('Invalid account creation configuration. Please check your settings.');
            }
        } else if(allowSaveWithoutAccount) {
            newAccount = createAccountForRegistration(newContact, newAccountContactOwnerId, accountSuffix,null);
            newContact.AccountId = newAccount.Id;
        }
        newContact.OwnerId = newAccountContactOwnerId;
        newContact.Email = (String)newContact.get(emailFieldApiName);

        SObjectAccessDecision securityDecision = Security.stripInaccessible(
                AccessType.CREATABLE, new List<Contact>{newContact} );
        insert securityDecision.getRecords();
        if(securityDecision.getRemovedFields().size() > 0)
        {
            throw new AuraHandledException('Cannot create field: ' + securityDecision.getRemovedFields());
        }
    }

    /**
     * @description Used in domain matching. Whether the user needs to create an account, or pick from a list
     * @param emailAddress the entered email address
     * @param whereQueryString the string to filter the accounts in the system on
     * @param bucketAccountId the bucket account id. Used if there are no matches and one is specified
     * @param selfRegDomainMatchingEmailDomains the email domains to match against to ensure a particular user
     *     can use the self registration bucket
     *
     * @return a map with one of the following keys:
     *     'Create New Account' => true
     *     'Matched Bucket Account' => true
     *     'Account List' => A list of accounts that match that email domain
     */
    private static Map<String, Object> getEmailDomainMatchResult(String emailAddress, String whereQueryString,
            String bucketAccountId, String selfRegDomainMatchingEmailDomains) {

        Map<String, Object> result = new Map<String, Object>();

        String emailDomain = emailAddress.substringAfter('@').toLowerCase();

        String emailDomainLikeQuery = '%' + emailDomain + '%';//NOPMD
        String query = 'SELECT Id, Name, FS_Email_Domain__c FROM Account WHERE FS_Email_Domain__c LIKE :emailDomainLikeQuery ';
        if(String.isNotBlank(whereQueryString)){
            query += ' AND (' + whereQueryString + ') ';
        }
        query += 'LIMIT 25';

        List<Account> accounts = new List<Account>(); 
        for (Account tempAccount : Database.query(query)) {//NOPMD
            String tempDomains = tempAccount.FS_Email_Domain__c.replaceAll('(\\s+)', ''); 
            for (String tempDomain : tempDomains.contains(';') ? tempDomains.split(';') : tempDomains.split(',')) { 
                if (tempDomain.equals(emailDomain)) {
                    accounts.add(tempAccount); 
                    break;
                }
            }
        }

        if (accounts.isEmpty()) {
            if(bucketAccountId == null || !emailMatchesSelfRegDomainEmails(emailDomain, selfRegDomainMatchingEmailDomains)) {
                result.put('Create New Account', true);
            } else {
                result.put('Matched Bucket Account', true);

                List<Account> bucketAccountInfo = [SELECT Id, Name FROM Account WHERE Id = :bucketAccountId WITH SECURITY_ENFORCED LIMIT 1];
                if(bucketAccountInfo.size() == 0) {
                    throw new AuraHandledException('No bucket account found for Self Registration Bucket Account.' +
                            ' Please contact your site admin.');
                }

                result.put('Account List', bucketAccountInfo);
            }
        } else {
            result.put('Account List', accounts);
            if(accounts[0].Id == bucketAccountId) {
                result.put('Matched Bucket Account', true);
            }
        }
        return result;
    }


    /**
     * @description get fieldSet info based on the object and fieldSetApi Name
     *
     * @param objectName the api name of the object
     * @param fieldSetAPI the api name of the fieldset
     *
     * @return a list of maps of objects for the fieldSets.
     */
    private static List<Map<String, Object>> getFieldSets(String objectName, String fieldSetAPI) {
        Schema.SObjectType objectType = Schema.getGlobalDescribe().get(objectName);
        Schema.DescribeSObjectResult objectDescribe = objectType.getDescribe();
        Map<String, FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        FieldSet fieldSet = fieldSetMap.get(fieldSetAPI);
        List<Schema.FieldSetMember> fieldSetMembers = fieldSet.getFields();
        Map<String, Schema.SObjectField> fieldsMap = objectDescribe.fields.getMap();

        pickListFields = new Set<String>();

        List<Map<String, Object>> fieldSetsList = new List<Map<String, Object>>();
        for (Schema.FieldSetMember tempFieldSetMember : fieldSetMembers) {
            String type = String.valueOf(tempFieldSetMember.getType()).toLowerCase();
            Boolean isDependentPicklist = false;
            String controllingFieldName = '';
            if (type == 'string') {
                type = 'text';
            }
            if (type == 'phone') {
                type = 'tel';
            }
            if (type == 'double') {
                type = 'number';
            }
            if ((type == 'picklist' || type == 'multipicklist') && objectName == 'Contact'){
                pickListFields.add(tempFieldSetMember.fieldPath);
            }
            if(type == 'picklist' || type == 'multipicklist'){
                Schema.DescribeFieldResult depend = fieldsMap.get(tempFieldSetMember.fieldPath).getDescribe();
                Schema.SObjectField controllingField = depend.getController();
                if (controllingField != null){
                    isDependentPicklist = true;
                    controllingFieldName = controllingField.getDescribe().getName();
                }
            }
            if (type == 'reference') {
                type = 'lookup';
            }
            Map<String, Object> tempMap;

            if (type == 'boolean') {
                tempMap = new Map<String, Object>{
                        'APIName' => tempFieldSetMember.fieldPath,
                        'Label' => tempFieldSetMember.label,
                        'Required' => tempFieldSetMember.required,
                        'DBRequired' => tempFieldSetMember.DBRequired,
                        'Type' => type,
                        'Value' => false,
                        'IsDependentPicklist' => isDependentPicklist,
                        'ControllingField' => controllingFieldName
                };
            } else {
                tempMap = new Map<String, Object>{
                        'APIName' => tempFieldSetMember.fieldPath,
                        'Label' => tempFieldSetMember.label,
                        'Required' => tempFieldSetMember.required,
                        'DBRequired' => tempFieldSetMember.DBRequired,
                        'Type' => type == 'url' ? 'text' : type,
                        'Value' => '',
                        'IsDependentPicklist' => isDependentPicklist,
                        'ControllingField' => controllingFieldName
                };
            }
            fieldSetsList.add(tempMap);
        }
        return fieldSetsList;
    }

    /**
     * @description searches for accounts based on information entered by the person registering
     *
     * @param searchKeyWord the words the person entered
     * @param validationTokenString string to check if recaptcha is enabled
     * @param settingName the custom metadata setting used
     *
     * @return a map with one of the fillowing keys:
     *      CaptchaVerifyFailed => true if the recaptcha check fails
     *      AccountSearchResults => the list af accounts that match
     */
    @AuraEnabled
    public static Map<String, Object> searchAccounts(String searchKeyWord, String validationTokenString, String settingName) {
        FS_New_User_Reg_Settings__mdt setting = FS_NewUserRegistrationController.getCustomMetaDataSetting(settingName);
        Boolean reCaptchaEnableValue = (setting?.FS_Enable_reCaptcha__c == null) ? true : setting.FS_Enable_reCaptcha__c;
        String whereQueryString = setting?.FS_Accounts_To_Display__c;

        Map<String, Object> result = new Map<String, Object>();
        if(verifyCaptcha(validationTokenString, reCaptchaEnableValue)){
            result.put('CaptchaVerifyFailed', true);
            return result;
        }

        String searchKey = String.escapeSingleQuotes(searchKeyWord) + '%';//NOPMD
        String searchQuery =  'SELECT Id, Name FROM Account WHERE Name LIKE :searchKey ';
        if(String.isNotBlank(whereQueryString)){
            searchQuery += ' AND ('+ whereQueryString + ' ) ';
        }
        searchQuery += ' ORDER BY Name ASC LIMIT 25';

        result.put('AccountSearchResults', Database.query(searchQuery));//NOPMD

        return result;
    }

    /**
     * @description Verifies that the user passed the recaptcha test
     *
     * @param validationTokenString the token sent from the front end
     * @param reCaptchaEnableValue true if the recaptcha check is enabled
     *
     * @return returns true if the recaptcha check passes
     */
    private static Boolean verifyCaptcha(String validationTokenString, Boolean reCaptchaEnableValue){
        if(reCaptchaEnableValue && String.isBlank(validationTokenString)){
            return true;
        }
        return reCaptchaEnableValue && !FS_RecaptchaController.validateToken(validationTokenString);
    }

    /**
     * @description checks if we are in fonteva or NPSP and carries out custom matching rules based on this
     *
     * @param email the email the person entered
     * @param emailFieldApiName the api name of the field on the contact where the email should be saved
     *
     * @return the contact record that should be updated
     */
    private static List<Contact> checkAndUpdateContactBasedOnOrgType(String email, String emailFieldApiName){
        if(String.isEmpty(email)){
            throw new AuraHandledException('Entered Email Id is invalid. Please check your email');
        }
        Set<String> contactAPINames = new Set<String>();
        List<Contact> updatedContactList = new List<Contact>();
        Map <String, Schema.SObjectField> fieldMap = Schema.SObjectType.Contact.fields.getMap();
            for (Schema.SObjectField field : fieldMap.values()) {
                contactAPINames.add(field.getDescribe().getName());
            }
        if(contactAPINames.contains('OrderApi__Preferred_Email__c')){
            updatedContactList = updateContactForFontevaVersion(email, emailFieldApiName);
        }else if(contactAPINames.contains('npe01__Preferred_Email__c')){
            updatedContactList = updateContactForNpeVersion(email, emailFieldApiName);
        }else {
            updatedContactList = updateContactForBaseOrgVersion(email, emailFieldApiName);
        }
        return updatedContactList;
    }

    /**
     * @description Updates the contact for orgs with Fonteva installed. We need to update the preferred email type field
     *
     * @param emailAddress the email the person entered
     * @param emailFieldApiName the api name of the field on the contact where the email should be saved
     *
     * @return the contact updated
     */
    private static List<Contact> updateContactForFontevaVersion(String emailAddress, String emailFieldApiName){
        Set<String> fieldsForQuery = new Set<String>{'Id', 'FirstName', 'LastName', 'AccountId', 'Account.OwnerId','OrderApi__Preferred_Email__c',
            'Email','OrderApi__Work_Email__c','OrderApi__Personal_Email__c','OrderApi__Other_Email__c', 'OrderApi__Preferred_Email_Type__c'};
        Set<String> conditionsForQuery = new Set<String>{'Email = :emailAddress', 'OrderApi__Personal_Email__c = :emailAddress',  
            'OrderApi__Work_Email__c = :emailAddress','OrderApi__Other_Email__c = :emailAddress'};
            fieldsForQuery.add(emailFieldApiName);
            conditionsForQuery.add(emailFieldApiName+' = :emailAddress');
        String query = 'SELECT ' + String.join(new List<String>(fieldsForQuery),', ') + ' FROM Contact WHERE ' + String.join(new List<String>(conditionsForQuery), ' OR ') + ' LIMIT 1';

        List<Contact> contactList = Database.query(query);//NOPMD
        if (!contactList.isEmpty()) {
            List<User> tempUsers = [SELECT Id FROM User WHERE ContactId = :contactList[0].Id];//NOPMD
            if (tempUsers.isEmpty() && emailAddress != contactList[0].get('OrderApi__Preferred_Email__c')) {
                if (emailAddress == contactList[0].get('OrderApi__Work_Email__c')) {
                    contactList[0].put('OrderApi__Preferred_Email_Type__c','Work');
                    update contactList[0];
                } else if (emailAddress == contactList[0].get('OrderApi__Personal_Email__c')) {
                    contactList[0].put('OrderApi__Preferred_Email_Type__c','Personal');
                    update contactList[0];
                } else if (emailAddress == contactList[0].get('OrderApi__Other_Email__c')) {
                    contactList[0].put('OrderApi__Preferred_Email_Type__c','Other');
                    update contactList[0];
                }
            }
        }
        return contactList;
    }

    /**
     * @description Updates the contact for orgs with NPSP installed. We need to update the preferred email type field
     *
     * @param emailAddress the email the person entered
     * @param emailFieldApiName the api name of the field on the contact where the email should be saved
     *
     * @return the contact updated
     */
    private static List<Contact> updateContactForNpeVersion(String emailAddress, String emailFieldApiName){
        Set<String> fieldsForQuery = new Set<String>{'Id', 'FirstName', 'LastName', 'AccountId', 'Account.OwnerId','npe01__Preferred_Email__c',
        'Email','npe01__HomeEmail__c','npe01__AlternateEmail__c','npe01__WorkEmail__c'};
        Set<String> conditionsForQuery = new Set<String>{'Email = :emailAddress', 'npe01__HomeEmail__c = :emailAddress',  
            'npe01__AlternateEmail__c = :emailAddress','npe01__WorkEmail__c = :emailAddress'};
            fieldsForQuery.add(emailFieldApiName);
            conditionsForQuery.add(emailFieldApiName+' = :emailAddress');
        String query = 'SELECT ' + String.join(new List<String>(fieldsForQuery),', ') + ' FROM Contact WHERE ' + String.join(new List<String>(conditionsForQuery), ' OR ') + ' LIMIT 1';

        List<Contact> contactList = Database.query(query);//NOPMD
        if (!contactList.isEmpty()) {
            List<User> tempUsers = [SELECT Id FROM User WHERE ContactId = :contactList[0].Id];//NOPMD
            if (tempUsers.isEmpty()) {
                if (emailAddress == contactList[0].get('npe01__WorkEmail__c')) {
                    contactList[0].put('npe01__Preferred_Email__c','Work');
                } else if (emailAddress == contactList[0].get('npe01__HomeEmail__c')) {
                    contactList[0].put('npe01__Preferred_Email__c','Personal');
                } else if (emailAddress == contactList[0].get('npe01__AlternateEmail__c')) {
                    contactList[0].put('npe01__Preferred_Email__c','Alternate');
                }
                if(emailAddress == contactList[0].get('npe01__WorkEmail__c') || emailAddress == contactList[0].get('npe01__HomeEmail__c') || emailAddress == contactList[0].get('npe01__AlternateEmail__c')){
                    update contactList[0];
                }
            }
        }
        return contactList;
    }

    /**
     * @description Updates the contact for orgs with neither Fonteva or NPSP installed.
     *
     * @param emailAddress the email the person entered
     * @param emailFieldApiName the api name of the field on the contact where the email should be saved
     *
     * @return the contact updated
     */
    public static List<Contact> updateContactForBaseOrgVersion(String emailAddress, String emailFieldApiName){
        Set<String> fieldsForQuery = new Set<String>{'Id', 'FirstName', 'LastName', 'AccountId', 'Account.OwnerId','Email'};
        Set<String> conditionsForQuery = new Set<String>{'Email = :emailAddress'};
            fieldsForQuery.add(emailFieldApiName);
            conditionsForQuery.add(emailFieldApiName+' = :emailAddress');
        String query = 'SELECT ' + String.join(new List<String>(fieldsForQuery),', ') + ' FROM Contact WHERE ' + String.join(new List<String>(conditionsForQuery), ' OR ') + ' LIMIT 1';
        List<Contact> contactList = Database.query(query); //NOPMD
        return contactList;
    }

    /**
     * @description Gets the fieldset specified from the Account object
     * @param newAccountFieldSet api name of the fieldser object
     *
     * @return return an object with the field set information
     */
    @AuraEnabled
    public static List<Object> getAccountFieldSet(String newAccountFieldSet){
        List<Object> result = new List<Object>();
        try {
            result.add(getFieldSets('Account', newAccountFieldSet));

        } catch (Exception e) {
            throw new AuraHandledException('An error occurred: ' +  e.getMessage() + '; ' + e.getStackTraceString() + '; ' + e.getLineNumber() + '; ' + e.getCause());
        }
        return result;
    }
    // To remove non-accessible, non-updatable & formula fields from the fieldsetMembers

    /**
     * @description gets the default timezone for an org
     * @return the default timezone for this org
     */
    private static String getOrgDefaultTimeZone(){
        return [SELECT Id,TimeZoneSidKey FROM Organization LIMIT 1].TimeZoneSidKey;
    }

    /**
     * @description returns a sanitized SObject by removing fields that arent a part of any fieldset.
     * @param recordToCreate the record to create
     * @param fieldSetMembers the fieldset that was displayed on the browser
     *
     * @return a sanitized sObject record
     */
    public static SObject sanitizeSObject(SObject recordToCreate, List<Schema.FieldSetMember> fieldSetMembers) {
        SObject sanitizedSObject = recordToCreate.getSObjectType().newSObject();
        for (Schema.FieldSetMember fieldSetMember : fieldSetMembers) {
            if (!fieldSetMember.SObjectField.getDescribe().isCalculated() && fieldSetMember.SObjectField.getDescribe().isAccessible()) {
                sanitizedSObject.put(fieldSetMember.SObjectField.getDescribe().getName(), recordToCreate.get(fieldSetMember.SObjectField.getDescribe().getName()));
            }
        }
        sanitizedSObject.put('Id', recordToCreate.Id);
        
        return sanitizedSObject;
    }

    /**
     * @description Checks field level security for the fieldset
     *
     * @param createObjectFieldSet create field set from custom metadata settings
     * @param additionalFieldSet additional field set from custom metadata settings
     * @param individualAdditionalQuestionsFieldSet additional questions field set from custom metadata settings
     * @param objectRecord sObject to insert. This record will be sanitized
     * @param objectName the api name of the object
     *
     * @return the sanitized sObject record.
     */
    private static SObject checkFieldLevelSecurityForObject(String createObjectFieldSet,String additionalFieldSet,
            String individualAdditionalQuestionsFieldSet, SObject objectRecord,String objectName){
        //CRUD + FLS Check

        Schema.DescribeSObjectResult objectDescribe = objectRecord.getSObjectType().getDescribe(SObjectDescribeOptions.DEFERRED);
        Map<String, Schema.FieldSet> fieldSetMap = objectDescribe.fieldSets.getMap();
        List<Schema.FieldSetMember> fieldSetMembers = fieldSetMap.get(createObjectFieldSet.trim().toLowerCase()).getFields();

        if(objectName == 'Contact'){
            List<Schema.FieldSetMember> fieldSetMembersQuestions;
            if(String.isNotBlank(additionalFieldSet)){
                fieldSetMembersQuestions = fieldSetMap.get(additionalFieldSet.trim().toLowerCase()).getFields();
                if(fieldSetMembersQuestions != null){
                    fieldSetMembers.addAll(fieldSetMembersQuestions);
                }
            }
            List<Schema.FieldSetMember> individualFieldSetMembersQuestions;
            if(String.isNotBlank(individualAdditionalQuestionsFieldSet)){
                individualFieldSetMembersQuestions = fieldSetMap.get(individualAdditionalQuestionsFieldSet.trim().toLowerCase()).getFields();
                if(individualFieldSetMembersQuestions != null){
                    fieldSetMembers.addAll(individualFieldSetMembersQuestions);
                }
            }
        }
        objectRecord = sanitizeSObject(objectRecord, fieldSetMembers);

        String[] objectType = new String[]{objectName};
        if (!Schema.getGlobalDescribe().get(objectType[0]).getDescribe().isCreateable()) {
            throw new AuraHandledException('Cannot insert object of type: ' + objectType[0]);
        }

        if (!Schema.SObjectType.Account.fields.FS_Created_By_Customer__c.isCreateable()){
            throw new AuraHandledException('Cannot update field: ' + Account.FS_Created_By_Customer__c.getDescribe().getLabel());
        }

        for (Schema.FieldSetMember fsm : fieldSetMembers) {
            if (Schema.describeSObjects(objectType)[0].fields.getMap().get(fsm.fieldPath).getDescribe().isCalculated()) {
                continue;
            }
            if (!Schema.describeSObjects(objectType)[0].fields.getMap().get(fsm.fieldPath).getDescribe().isCreateable()) {
                throw new AuraHandledException('Cannot update field: ' + fsm.fieldPath);
            }
        }
        return objectRecord;
        //
    }
}