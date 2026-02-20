@isTest
public inherited sharing class Test_FactoryAssistant {
  @TestSetup
  static void setup() {
    Profile prof = [
      SELECT Id, Name
      FROM Profile
      WHERE Name = 'System Administrator'
      LIMIT 1
    ];

    User tstUser = new User();
    tstUser.Username = 'test42@academy.testey';
    tstUser.Email = 'test42@academy.testey';
    tstUser.FirstName = 'TestFirst';
    tstUser.LastName = 'TestLast';
    tstUser.Alias = 'tstusr';
    tstUser.TimeZoneSidKey = 'America/New_York';
    tstUser.LocaleSidKey = 'en_US';
    tstUser.LanguageLocaleKey = 'en_US';
    tstUser.EmailEncodingKey = 'ISO-8859-1';
    tstUser.IsActive = true;
    tstUser.ProfileId = prof.Id;
    insert tstUser;
  }

  @isTest
  static void factoryAssistantShouldRun() {
    User tstUsr = [
      SELECT Id, Username, Email
      FROM User
      WHERE Username = 'test42@academy.testey'
      LIMIT 1
    ];
    System.runAs(tstUsr) {
      Test.startTest();
      String pxy = 'integrationuser@fonteva.com';
      FactoryAssistant.FlowInput curRequest = new FactoryAssistant.FlowInput();
      List<FactoryAssistant.FlowInput> curRequests = new List<FactoryAssistant.FlowInput>();
      curRequest.proxyEmail = pxy;
      curRequests.add(curRequest);
      List<FactoryAssistant.FlowOutput> curResponses = FactoryAssistant.helper(
        curRequests
      );
      Test.stopTest();

      System.assertEquals(
        curResponses[0].isSuccess,
        true,
        'assistant should have run'
      );
    }
  }

  @isTest
  static void factoryAssistantShouldRunDetailed() {
    User tstUsr = [
      SELECT Id, Username, Email
      FROM User
      WHERE Username = 'test42@academy.testey'
      LIMIT 1
    ];
    System.runAs(tstUsr) {
      Test.startTest();
      String pxy = 'academyteser@fonteva.academy';
      String pxyFirst = 'Testey';
      String pxyLast = 'Person';
      FactoryAssistant.FlowInput curRequest = new FactoryAssistant.FlowInput();
      List<FactoryAssistant.FlowInput> curRequests = new List<FactoryAssistant.FlowInput>();
      curRequest.proxyEmail = pxy;
      curRequest.firstName = pxyFirst;
      curRequest.lastName = pxyLast;
      curRequests.add(curRequest);
      List<FactoryAssistant.FlowOutput> curResponses = FactoryAssistant.helper(
        curRequests
      );
      Test.stopTest();

      System.assertNotEquals(
        curResponses[0].isSuccess,
        false,
        'assistant should have run'
      );
    }
  }

  @isTest
  static void testAssistantNoParams() {
    User tstUsr = [
      SELECT Id, Username, Email
      FROM User
      WHERE Username = 'test42@academy.testey'
      LIMIT 1
    ];
    System.runAs(tstUsr) {
      Test.startTest();
      FactoryAssistant.FlowInput curRequest = new FactoryAssistant.FlowInput();
      List<FactoryAssistant.FlowInput> curRequests = new List<FactoryAssistant.FlowInput>();
      curRequests.add(curRequest);
      List<FactoryAssistant.FlowOutput> curResponses = FactoryAssistant.helper(
        curRequests
      );
      Test.stopTest();

      System.assertEquals(
        curResponses[0].isSuccess,
        true,
        'assistant not initialized'
      );
    }
  }

  @isTest
  static void testAssistantShouldFail() {
    User tstUsr = [
      SELECT Id, Username, Email
      FROM User
      WHERE Username = 'test42@academy.testey'
      LIMIT 1
    ];
    System.runAs(tstUsr) {
      Test.startTest();
      String broke = '696969';
      FactoryAssistant.FlowInput curRequest = new FactoryAssistant.FlowInput();
      List<FactoryAssistant.FlowInput> curRequests = new List<FactoryAssistant.FlowInput>();
      curRequest.proxyEmail = broke;
      curRequests.add(curRequest);
      List<FactoryAssistant.FlowOutput> curResponses = FactoryAssistant.helper(
        curRequests
      );
      Test.stopTest();

      System.assertEquals(
        curResponses[0].isSuccess,
        false,
        'assistant should have failed'
      );
    }
  }
}