@IsTest
public class ISOC_UpdateMissionRelatedCounter_Test {

    @IsTest
    static void testBatchResetsMissionRelatedCounter() {
        // Arrange: create test Community Groups
        List<PagesApi__Community_Group__c> groups = new List<PagesApi__Community_Group__c>();
        
        for (Integer i = 0; i < 5; i++) {
            groups.add(new PagesApi__Community_Group__c(
                Name = 'Test Group ' + i,
                ISOC_Current_FY_Mission_Related_Activity__c = 10
            ));
        }
        insert groups;

        // Act: run the batch
        Test.startTest();
        ISOC_UpdateMissionRelatedCounter batchJob = new ISOC_UpdateMissionRelatedCounter();
        Database.executeBatch(batchJob, 200);
        Test.stopTest();
        
        
        String cronExp = '0 0 3 1 1 ? *';
		System.schedule(
    'Reset Mission Related Counter - Yearly',
    cronExp,
    new ISOC_UpdateMissionRelatedCounter()
);


        // Assert: verify field is reset to 0
        List<PagesApi__Community_Group__c> updatedGroups =
            [SELECT ISOC_Current_FY_Mission_Related_Activity__c
             FROM PagesApi__Community_Group__c];

        for (PagesApi__Community_Group__c grp : updatedGroups) {
            System.assertEquals(
                0,
                grp.ISOC_Current_FY_Mission_Related_Activity__c,
                'Mission Related Activity counter should be reset to 0'
            );
        }
    }
}