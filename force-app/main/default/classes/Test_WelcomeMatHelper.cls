@isTest
public inherited sharing class Test_WelcomeMatHelper {
  @IsTest
  public static void testShouldLoadActiveSteps() {
    Welcome_Mat_Step__mdt metaRecord = new Welcome_Mat_Step__mdt(
      MasterLabel = 'test cmdt record one',
      DeveloperName = 'test_cmdt_record_one',
      Link__c = 'https://lool.com',
      Order__c = 69.0,
      SLDS_Icon__c = 'standard:team_member',
      IsVisible__c = true
    );
    Test.startTest();
    List<Welcome_Mat_Step__mdt> steps = WelcomeMatHelper.loadSteps();
    Test.stopTest();
    system.assertNotEquals(null, steps, 'no steps found');
  }

  @IsTest
  public static void testShouldLoadAllSteps() {
    Welcome_Mat_Step__mdt metaRecord = new Welcome_Mat_Step__mdt(
      MasterLabel = 'test cmdt record one',
      DeveloperName = 'test_cmdt_record_one',
      Link__c = 'https://lool.com',
      Order__c = 69.0,
      SLDS_Icon__c = 'standard:team_member',
      IsVisible__c = false
    );
    Test.startTest();
    List<Welcome_Mat_Step__mdt> steps = WelcomeMatHelper.loadAllSteps();
    Test.stopTest();
    system.assertNotEquals(null, steps, 'no steps found');
  }

  @isTest
  static void testShouldLoadOrgExpirey() {
    Test.startTest();
    WelcomeMatHelper.OrgStatus stat = new WelcomeMatHelper.OrgStatus();
    stat = WelcomeMatHelper.loadStatus();
    Test.stopTest();
    System.assertNotEquals(stat, null, 'no org stat found');
  }
}