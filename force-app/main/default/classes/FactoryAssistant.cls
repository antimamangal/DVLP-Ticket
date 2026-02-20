public with sharing class FactoryAssistant {
  public class FlowInput {
    @InvocableVariable(label='Action Name')
    public String actionName;

    @InvocableVariable(label='Proxy Email')
    public String proxyEmail;

    @InvocableVariable(label='First Name')
    public String firstName;

    @InvocableVariable(label='Last Name')
    public String lastName;
  }
  public class FlowOutput {
    public FlowOutput() {
      this.isSuccess = true;
      this.Message = 'SUCCESS';
    }

    @InvocableVariable(
      label='Is Success'
      description='Was Utility enqueued successfully?'
    )
    public Boolean isSuccess;
    @InvocableVariable(
      label='Status Message'
      description='"SUCCESS" when isSuccess is true, otherwise the encountered error message'
    )
    public String message;
  }
  @InvocableMethod(
    category='Org Factory'
    label='Factory Assistant'
    description='Org Factory User Setup Assistant'
  )
  public static List<FlowOutput> helper(List<FlowInput> flowInputs) {
    List<FlowOutput> flowOutputs = new List<FlowOutput>();

    for (FlowInput flowInput : flowInputs) {
      FlowOutput flowOutput = new flowOutput();
      User sObj = new User();
      if (flowInput.proxyEmail != null && flowInput.proxyEmail.length() > 0) {
        if (
          flowInput.firstName != null &&
          flowInput.lastName != null &&
          flowInput.firstName.length() > 0 &&
          flowInput.lastName.length() > 0
        ) {
          sObj = setup(
            flowInput.proxyEmail,
            flowInput.firstName,
            flowInput.lastName
          );
        } else {
          sObj = setup(flowInput.proxyEmail, null, null);
        }
      } else {
        sObj = setup(null, null, null);
      }

      if (sObj.Id == null) {
        flowOutput.isSuccess = false;
      }
      flowOutputs.add(flowOutput);
    }
    return flowOutputs;
  }

  @SuppressWarnings('PMD.ApexCRUDViolation')
  private static User setup(String proxy, String proxyFirst, String proxyLast) {
    User copySobj = [
      SELECT
        Id,
        Username,
        Email,
        LocaleSidKey,
        LanguageLocaleKey,
        EmailEncodingKey,
        ProfileId,
        UserRoleId
      FROM User
      WHERE Id = :userInfo.getUserId()
      LIMIT 1
    ];
    User sObj = new User();
    if (copySobj != null) {
      Database.DMLOptions dmlOptions = new Database.DMLOptions();
      dmlOptions.EmailHeader.TriggerUserEmail = true;

      String myName;
      if (proxy != null && proxy.length() > 0) {
        myName = proxy;
        sObj.Email = proxy;
      } else {
        myName = copySobj.Username;
        sObj.Email = copySobj.Email;
      }
      String orgName = copySobj.Username;
      myName = myName.subStringBefore('@');
      orgName = orgName.substringAfter('@');
      String usrName = myName + '.assisted@' + orgName;
      sObj.Username = usrName;
      if (proxyFirst != null && proxyLast != null) {
        sObj.FirstName = proxyFirst;
        sObj.LastName = proxyLast;
      } else {
        sObj.FirstName = 'Helga';
        sObj.LastName = 'Finkle';
      }
      sObj.Alias = 'atFinkle';
      sObj.TimeZoneSidKey = 'America/New_York';
      sObj.LocaleSidKey = copySobj.LocaleSidKey;
      sObj.LanguageLocaleKey = copySobj.LanguageLocaleKey;
      sObj.EmailEncodingKey = copySobj.EmailEncodingKey;
      sObj.ProfileId = copySobj.ProfileId;
      sObj.UserRoleId = copySobj.UserRoleId;
      sObj.IsActive = true;
      sObj.Foo_Completed__c = true;

      sObj.setOptions(dmlOptions);
      try {
        insert sObj;
      } catch (DmlException e) {
        System.debug(LoggingLevel.INFO, 'err ' + e.getMessage());
      }
    }
    return sObj;
  }
}