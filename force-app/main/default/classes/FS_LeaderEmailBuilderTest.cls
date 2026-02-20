@IsTest
private without sharing class FS_LeaderEmailBuilderTest {

    @IsTest
    private static void sendErrorEmail_Error_SendEmail() {
        Test.startTest();
        
        // 10/18/2024: Additions of second string in list by Tolu McCary 
        FS_LeaderEmailBuilder.sendErrorEmail(new List<String> { 'Error Message', 'Error Message TM' });
        Integer emailInvocations =  Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(1, emailInvocations);
    }

}