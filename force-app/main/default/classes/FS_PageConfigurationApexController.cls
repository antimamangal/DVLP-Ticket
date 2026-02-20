/**
 * Created by karan on 2/22/18.
 */

/**
 * @description Functionality for Fonteva Visualforce page builder.
 */
@SuppressWarnings('PMD.ApexDoc')
public without sharing class FS_PageConfigurationApexController {

    @AuraEnabled
    public static List<String> getSites() {
        List<String> siteNames = new List<String>();

        List<PagesApi__Site__c> sites = [SELECT Name FROM PagesApi__Site__c WITH SECURITY_ENFORCED LIMIT 1000];

        if (Schema.SObjectType.PagesApi__Site__c.fields.Name.isAccessible()) {
            for (PagesApi__Site__c currSite : sites) {
                siteNames.add(currSite.Name);
            }
        }
        return siteNames;
    }

    @AuraEnabled
    public static String updateSites(String pageName, String sitesJson) {
        pageName = pageName.replace(' ', '_');
        List<String> siteNames;
        JSONParser p = JSON.createParser(sitesJson);

        while (p.nextToken() != null) {
            if (p.getCurrentToken() == JSONToken.START_ARRAY) {
                siteNames = (List<String>) p.readValueAs(List<String>.class);
            }
        }

        List<PagesApi__Site__c> sites = [
                SELECT Name, Id, PagesApi__Site_URL__c, PagesApi__Profile_Page_URL__c,
                        PagesApi__Login_Redirect_URL__c
                FROM PagesApi__Site__c
                WHERE Name IN :siteNames WITH SECURITY_ENFORCED
        ];

        for (PagesApi__Site__c currSite : sites) {
            currSite.PagesApi__Profile_Page_URL__c = currSite.PagesApi__Site_URL__c + '/' +
                    pageName + '?site=' + currSite.Id;
            currSite.PagesApi__Login_Redirect_URL__c = currSite.PagesApi__Site_URL__c + '/' +
                    pageName + '?site=' + currSite.Id;
        }

        if(Schema.SObjectType.PagesApi__Site__c.isUpdateable() &&
                Schema.SObjectType.PagesApi__Site__c.fields.PagesApi__Profile_Page_URL__c.isUpdateable() &&
                Schema.SObjectType.PagesApi__Site__c.fields.PagesApi__Login_Redirect_URL__c.isUpdateable()){
            update sites; //NOPMD
            return Label.FS_Page_Config_Site_Update_Success;
        } else {
            return Label.FS_Page_Config_Sites_No_Permissions;
        }
    }

    @AuraEnabled
    public static String buildPage(String menuItemsJSON) {
        JSONParser p = JSON.createParser(menuItemsJSON);

        String header = '<apex:page showHeader="false" ' +
                'standardStylesheets="false" ' +
                'docType="html-5.0" applyHtmlTag="false"  ' +
                'applyBodyTag="false"> ' +
                '<apex:composition template="CPBase__profile"> ' +
                '<apex:define name="customProfilePageLinks">';

        String pageLinks = '';
        String pageComponents = '';
        String footer = '</apex:define> <apex:define name="pageScripts"> ' +
                '<script>$("#em-profile").addClass("active in");' +
                '$("#em-profile-tab").addClass("active"); $(function() { if ( $( "#em-subscriptions-tab" ).length )' +
                '{$(\'#em-subscriptions-tab\').addClass(\'hidden\');}}); </script> ' +
                '</apex:define> </apex:composition> </apex:page>';

        while (p.nextToken() != null) {
            if (p.getCurrentToken() == JSONToken.START_OBJECT) {
                FS_MenuItemWrapper m = (FS_MenuItemWrapper) p.readValueAs(FS_MenuItemWrapper.class);
                pageLinks = pageLinks + buildPageLink(m.label, 'fs' + m.component);
                pageComponents = pageComponents + buildPageComponent('fs' + m.component, m.namespace, m.component);

                p.skipChildren();
            }
        }

        String page = header + pageLinks + '</apex:define> <apex:define name="customProfilePage">' +
                pageComponents + footer;
        return page;
    }


    private static String buildPageLink(String label, String tabId) {
        return '<li id="em-' + tabId + '-tab"> <a data-toggle="tab" href="#em-' + tabId + '">' + label + '</a></li>';
    }

    private static String buildPageComponent(String tabId, String namespace, String componentApi) {
        return '<div role="tabpanel" class="tab-pane" id="em-' + tabId + '"><' + namespace + ':' + componentApi + '/></div>';
    }

    //TODO: Commented out because they aren't used in V1. Will be used in V2
    /*
    @AuraEnabled
    public static String createPage(String pageName, String menuItemsJSON) {

        String pageMarkup = buildPage(menuItemsJSON);

        MetadataService.ApexPage apexPage = new MetadataService.ApexPage();

        apexPage.fullName = pageName.replace(' ', '_');
        apexPage.content = EncodingUtil.base64Encode(Blob.valueOf(pageMarkup));
        apexPage.label = pageName;
        apexPage.apiVersion = 42.0;


        MetadataService.MetadataPort service = new MetadataService.MetadataPort();
        service.SessionHeader = new MetadataService.SessionHeader_element();
        //service.SessionHeader.sessionId = UserInfo.getSessionId();
        service.SessionHeader.sessionId = Utils.getSessionIdFromVFPage(Page.SessionId);


        List<MetadataService.Metadata> metadataList = new List<MetadataService.Metadata>();

        metadataList.add(apexPage);


        MetadataService.UpsertResult[] results = service.upsertMetadata(metadataList);
        MetadataService.UpsertResult serviceResult = results[0];


        if (serviceResult.success == true) {
            createPageObjects(pageName, menuItemsJSON);
            return serviceResult.created ? 'Your new page has been created' : 'Your page has been updated';
        } else {
            return 'Creating your page failed: ' + serviceResult.errors[0].message;
        }


    }

    //TODO version 2: page builder needs to be able to read/write from Profile_Page_Configuration__c object
    private static void createPageObjects(String pageName, String menuItemsJSON) {

        JSONParser p = JSON.createParser(menuItemsJSON);

        Profile_Page_Configuration__c pageConfig;

        try {
            pageConfig = [SELECT Id, Name FROM Profile_Page_Configuration__c WHERE Name = :pageName];

        } catch (Exception e) {
            pageConfig = new Profile_Page_Configuration__c();
            pageConfig.Name = pageName;
            insert new List<Profile_Page_Configuration__c>{
                    pageConfig
            };
        }


        List<Profile_Page_Configuration_Item__c> itemList = new List<Profile_Page_Configuration_Item__c>();

        while (p.nextToken() != null) {
            if (p.getCurrentToken() == JSONToken.START_OBJECT) {
                MenuItemWrapper m = (MenuItemWrapper) p.readValueAs(MenuItemWrapper.class);
                Profile_Page_Configuration_Item__c newPageConfigItem;
                try {
                    newPageConfigItem = [
                            SELECT Id, Name, Component__c, Profile_Page_Configuration__c
                            FROM Profile_Page_Configuration_Item__c
                            WHERE Name = :m.label AND Profile_Page_Configuration__c = :pageConfig.Id
                    ];

                    newPageConfigItem.Component__c = m.component;

                } catch (Exception e) {

                    newPageConfigItem = new Profile_Page_Configuration_Item__c();
                    newPageConfigItem.Name = m.label;
                    newPageConfigItem.Component__c = m.component;
                    newPageConfigItem.Profile_Page_Configuration__c = pageConfig.Id;

                }

                itemList.add(newPageConfigItem);

                p.skipChildren();

            }
        }

        upsert itemList;


    }

    @AuraEnabled
    public static String overrideCommunityPage(String communityName, String pageName) {
        List<String> communityNameList = new List<String>();
        communityNameList.add(communityName);

        MetadataService.MetadataPort service = new MetadataService.MetadataPort();
        service.SessionHeader = new MetadataService.SessionHeader_element();
        //service.SessionHeader.sessionId = UserInfo.getSessionId();
        service.SessionHeader.sessionId = Utils.getSessionIdFromVFPage(Page.SessionId);


        MetadataService.IReadResult result = service.readMetadata('CustomSite', communityNameList);
        MetadataService.CustomSite siteResult = (MetadataService.CustomSite) result.getRecords()[0];

        if (siteResult.fullName != null) {

            siteResult.indexPage = pageName;
            List<MetadataService.Metadata> metadataList = new List<MetadataService.Metadata>();
            metadataList.add(siteResult);

            MetadataService.SaveResult[] results = service.updateMetadata(metadataList);
            MetadataService.SaveResult serviceResult = results[0];

            if (serviceResult.success == true) {
                // TODO It is better to return a status object here and let the front end determine what label it wants to use to display
                return 'Your Community has been updated';
            } else {
                // TODO It is  better to return a status object here and let the front end determine what label it wants to use to display
                return 'Updating your Community failed: ' + serviceResult.errors[0].message;
            }

        } else {
            // TODO It is better to return a status object here and let the front end determine what label it wants to use to display
            return 'Not a valid Community Name';
        }

    }
    */
}