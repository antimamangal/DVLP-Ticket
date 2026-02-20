@IsTest
private without sharing class FS_FlowFaultEmailInvocableTest {

    @IsTest
    private static void sendFaultErrorEmail_EmailMessage_ExpectEmailSent() {
        FS_FlowFaultEmailInvocable.ORG_WIDE_EMAIL = 'Organization Wide Email Address';
        // 10/18/24: the below was commented out by Tolu McCary
		//FS_FlowFaultEmailInvocable.ERROR_EMAIL_RECIPIENTS = 'test@test.off.invalid';

        Test.startTest();
        FS_FlowFaultEmailInvocable.sendFaultErrorEmail(new List<String> { 'test' });
        Integer emailSent = Limits.getEmailInvocations();
        Test.stopTest();

        System.assert(emailSent > 0);
    }

}