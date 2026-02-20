/**
 * Created by karan on 2/26/18.
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class PageConfigurationApexControllerTest {
    @IsTest
    private static void testBuildPage() {
        //Test.setMock(WebServiceMock.class, new WebServiceMockImpl());

        String testJson = '[{"label":"Label1","component":"Component1","namespace":"c"}]';

        Test.startTest();
        String page = FS_PageConfigurationApexController.buildPage(testJson);

        System.assert(page.contains('c:Component1'));

        Test.stopTest();

        /*
        List<Profile_Page_Configuration__c> pages = [SELECT Name FROM Profile_Page_Configuration__c];
        System.debug(pages);
        System.assertEquals(1,pages.size());

        List<Profile_Page_Configuration_Item__c> pageItems = [SELECT Name FROM Profile_Page_Configuration_Item__c];
        System.debug(pageItems);
        System.assertEquals(2,pageItems.size());

*/
    }


    @IsTest
    private static void testSiteUpdate() {
        PagesApi__Site__c tempSite = new PagesApi__Site__c(Name = 'test Site', PagesApi__Site_URL__c ='testURL');
        insert tempSite;

        List<String> siteNames = FS_PageConfigurationApexController.getSites();
        String result = FS_PageConfigurationApexController.updateSites('test Page','["test Site"]');


        List<PagesApi__Site__c> sites = [
                SELECT Name, Id, PagesApi__Site_URL__c, PagesApi__Profile_Page_URL__c,
                        PagesApi__Login_Redirect_URL__c
                FROM PagesApi__Site__c
                WHERE Name = 'test Site'
        ];

        System.assertEquals(1,siteNames.size());
        System.assert(siteNames[0] == 'test Site');
        //TODO replace this assertsEquals with label, once the controller has this replaced with a label
        System.assertEquals('Your site(s) have been updated.',result);
        System.assert(sites[0].PagesApi__Profile_Page_URL__c.startsWith('testURL/test_Page?site='));
        System.assert(sites[0].PagesApi__Login_Redirect_URL__c.startsWith('testURL/test_Page?site='));
    }


    /*
    //TODO: OverrideCommunity not in V1. Will be in V2
    @IsTest
    static void testCommunityOverride() {

        Test.setMock(WebServiceMock.class, new WebServiceMockImpl());


        Test.startTest();
        String result = PageConfigurationApexController.overrideCommunityPage('Test Community','Test Page');

        Test.stopTest();

        System.assertEquals('Your Community has been updated',result);

    }

*/
}