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
 * @description Helper class for RosterComponentController. Contains one method addContactsAndUsers
 * this class is set to without sharing in order to enable the creation of users
 */
public without sharing class RosterComponentControllerHelper {

    public static Boolean addContactsAndUsers(SObject sObj, Boolean generateUser, String profileOfUsers) {
        try {
            Database.SaveResult sr = Database.insert(sObj);

            if (sr.isSuccess()) {
                if (generateUser) {

                    Profile p = [SELECT Id, Name FROM Profile WHERE Name = :profileOfUsers WITH SECURITY_ENFORCED ];

                    //add rollback if a user can't be inserted but contact can?
                    User u = new User();
                    u.ContactId = sObj.Id;

                    u.ProfileId = p.Id;

                    u.FirstName = (String) sObj.get('FirstName');

                    u.LastName = (String) sObj.get('LastName');
                    u.Email = (String) sObj.get('Email');
                    u.Alias = ((String) sObj.get('FirstName')).substring(0,2) + (''+sObj.Id).substring(9,15);
                    u.Username = (String) sObj.get('Email');

                    String nickname = (String) sObj.get('FirstName');
                    nickname += '.';
                    nickname += (String) sObj.get('LastName');
                    u.CommunityNickname = nickname;

                    u.TimeZoneSidKey = 'America/New_York';
                    u.LocaleSidKey = 'en_US';
                    u.EmailEncodingKey = 'UTF-8';
                    u.LanguageLocaleKey = 'en_US';

                    u.IsActive = true;


                    try {
                        Database.SaveResult sr1 = Database.insert(u);

                        if (sr1.isSuccess()) {
                            return true;
                        }
                    } catch (Exception e) {
                        throw new AuraHandledException('Something went wrong: '
                                + e.getMessage());
                    }
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException('Something went wrong: '
            + e.getMessage());
        }

        // no unhandled exceptions were thrown
        return true;
    }

}