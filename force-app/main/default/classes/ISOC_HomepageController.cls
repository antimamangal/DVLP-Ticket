public with sharing class ISOC_HomepageController {

    private static final String ISOC_DEFAULT_IMAGE_URL = '/resource/ISOC_Default_Homepage_Image';

    @TestVisible
    private static Id testContactId;

    @AuraEnabled(Cacheable = true)
    public static HomepageResponse getUser() {
        Id userId = UserInfo.getUserId();

        User user = [SELECT Contact.Name, FullPhotoUrl FROM User WHERE Id = :userId];
        Contact contact = Test.isRunningTest() ? [SELECT Name, PhotoUrl FROM Contact WHERE Id = :testContactId] :
                user.Contact;

        return new HomepageResponse(contact, user.FullPhotoUrl);
    }

    public class HomepageResponse {
        @AuraEnabled
        public String Name { get; set; }
        @AuraEnabled
        public String ImageURL { get; set; }

        public HomepageResponse(Contact contact, String photoUrl) {
            this.Name = contact.Name;
            this.ImageURL = photoUrl != null ? photoUrl : ISOC_DEFAULT_IMAGE_URL;
        }
    }

}