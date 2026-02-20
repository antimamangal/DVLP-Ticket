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

public without sharing class FS_FoldersWithFilesController {

    @AuraEnabled
    public static List<PagesApi__Media_Asset_Collection__c> getListOfMediaCollectionsWithMediaAssetsApex(Id collaborationGroupId) {

        if (collaborationGroupId!= null && verifyUserApex(collaborationGroupId)) {

            //get related community groups
            List<PagesApi__Community_Group__c> communityGroups = [
                    SELECT Id, Name, (
                            SELECT Id, Name, FS_Media_Collection__c, FS_Media_Collection__r.Name
                            FROM Community_Group_to_Media_Libraries__r
                    )
                    FROM PagesApi__Community_Group__c
                    WHERE PagesApi__Chatter_Group_Id__c = :collaborationGroupId
                    LIMIT 1
            ];

            //create list of media collection ids
            List<Id> mediaCollectionIds = new List<Id>();

            if (communityGroups.size() > 0) {
                for (FS_Community_Group_to_Media_Library__c junctionObject : communityGroups[0].Community_Group_to_Media_Libraries__r) {
                    mediaCollectionIds.add(junctionObject.FS_Media_Collection__c);
                }
            }

            //get media asset data
            List<PagesApi__Media_Asset_Collection__c> mediaAssets = [
                    SELECT Id, Name, (SELECT Id, Name, PagesApi__Title__c, PagesApi__Short_Description__c, PagesApi__Path__c FROM PagesApi__Media_Assets__r ORDER BY PagesApi__Title__c ASC)
                    FROM PagesApi__Media_Asset_Collection__c
                    WHERE Id IN :mediaCollectionIds
                    ORDER BY Name ASC
            ];

            return mediaAssets;
        } else {
            return new List<PagesApi__Media_Asset_Collection__c>();
        }
    }

    @AuraEnabled
    //checks if user is valid member of collaboration group
    public static Boolean verifyUserApex(Id collaborationGroupId) {
        Boolean isVerify;

        List<CollaborationGroupMember> members = [
                SELECT Id
                FROM CollaborationGroupMember
                WHERE MemberId = :UserInfo.getUserId() AND CollaborationGroupId = :collaborationGroupId
                LIMIT 1
        ];

        if (members.isEmpty()) {
            return false;
        }

        List<PagesApi__Community_Group_Member__c> cgmList = [
                SELECT Id,PagesApi__Status__c,PagesApi__Chatter_Group_Member_Id__c
                FROM PagesApi__Community_Group_Member__c
                WHERE PagesApi__Chatter_Group_Member_Id__c = :members[0].Id AND PagesApi__Status__c = 'Active' LIMIT 1
        ];

        if (!cgmList.isEmpty()) {
            isVerify = true;
        } else {
            isVerify = false;
        }
         return isVerify;
    }
    
    @AuraEnabled
    public static String getCommunitySiteURL(String communitySite) {
        String communityURL ='';
        if (String.isNotBlank(communitySite)) {
            Network myNetwork = [SELECT Id,Name FROM Network WHERE Name =:communitySite];
            ConnectApi.Community  myCommunity = ConnectApi.Communities.getCommunity(myNetwork.id);
            communityURL= myCommunity.siteUrl;
        } else {
            return '';
        }
        return communityURL;
    }

}