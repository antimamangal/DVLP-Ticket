public with sharing class WelcomeMatHelper {
  @AuraEnabled(cacheable=true)
  public static List<Welcome_Mat_Step__mdt> loadSteps() {
    List<Welcome_Mat_Step__mdt> steps = [
      SELECT
        Label,
        DeveloperName,
        QualifiedApiName,
        MasterLabel,
        SLDS_Icon__c,
        Order__c,
        Description__c,
        Link__c,
        IsVisible__c
      FROM Welcome_Mat_Step__mdt
      WHERE IsVisible__c = TRUE
      WITH SECURITY_ENFORCED
      ORDER BY Order__c ASC
      LIMIT 100
    ];
    return steps;
  }

  @AuraEnabled(cacheable=true)
  public static List<Welcome_Mat_Step__mdt> loadAllSteps() {
    List<Welcome_Mat_Step__mdt> steps = [
      SELECT
        DeveloperName,
        QualifiedApiName,
        MasterLabel,
        Label,
        SLDS_Icon__c,
        Order__c,
        Description__c,
        Link__c,
        IsVisible__c
      FROM Welcome_Mat_Step__mdt
      WITH SECURITY_ENFORCED
      ORDER BY Order__c ASC
      LIMIT 100
    ];
    return steps;
  }

  @AuraEnabled(cacheable=true)
  public static OrgStatus loadStatus() {
    OrgStatus stat = new OrgStatus();
    Organization org = [
      SELECT TrialExpirationDate
      FROM Organization
      WITH SECURITY_ENFORCED
    ];
    if (org != null) {
      if (org.TrialExpirationDate != null) {
        stat.expireDate = org.TrialExpirationDate;
      }
    }
    return stat;
  }

  public class OrgStatus {
    @AuraEnabled
    public DateTime expireDate;
  }
}