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

@IsTest
private class FS_AccountingBatchesClosingJobTest {

    private static final String COMPANY_BUSINESS_GROUP_STRING = 'Test Company';
    private static final String FOUNDATION_BUSINESS_GROUP_STRING = 'Test Foundation';

    private enum TEST_BATCH {
        OPEN,
        CLOSE
    }

    @TestSetup
    private static void install() {
        List<OrderApi__Business_Group__c> bsGroupsList = new List<OrderApi__Business_Group__c>();
        OrderApi__Business_Group__c busGroupCOMPANY = new OrderApi__Business_Group__c(Name = COMPANY_BUSINESS_GROUP_STRING);
        bsGroupsList.add(busGroupCOMPANY);
        OrderApi__Business_Group__c busGroupFOUNDATION = new OrderApi__Business_Group__c(Name = FOUNDATION_BUSINESS_GROUP_STRING);
        bsGroupsList.add(busGroupFOUNDATION);
        insert bsGroupsList;
    }

    @IsTest
    private static void closingBatch_AfterCutoff_ExpectBatchClosed(){
        OrderApi__Business_Group__c busGroup = [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name =: FOUNDATION_BUSINESS_GROUP_STRING];

        String todayMMDDYY = System.now().addDays(-1).formatGmt('MMddYY');
        OrderApi__Batch__c batch = createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +
                ' ' + todayMMDDYY, busGroup.Id);
        insert batch;


        FS_Accounting_Batch_Settings__mdt setting = new FS_Accounting_Batch_Settings__mdt();
        setting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        setting.MasterLabel = busGroup.Name;
        setting.FS_Business_Group_Id__c = busGroup.Id;
        setting.FS_Cutoff_Time__c =  '22:00';
        setting.FS_Timezone__c = 'GMT';

        Test.startTest();
        // fake the job running at 11 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(23,0,0,0));
        Database.executeBatch(new FS_AccountingBatchesClosingJob(new List<FS_Accounting_Batch_Settings__mdt> {setting}));
        Test.stopTest();
        
        List<OrderApi__Batch__c> batches = [SELECT Id, Name, OrderApi__Actual_Count__c, OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c WHERE OrderApi__Business_Group__c = :busGroup.Id AND OrderApi__Is_Closed__c = TRUE];
        System.assertNotEquals(batches, null);
        System.assertEquals(1, batches.size());
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ todayMMDDYY, batches[0].Name);
        System.assertEquals(2, batches[0].OrderApi__Actual_Count__c);
        System.assertEquals(367.12, batches[0].OrderApi__Actual_Amount__c);
        System.assertEquals(batches[0].OrderApi__Expected_Amount__c, batches[0].OrderApi__Actual_Amount__c);
        System.assertEquals(batches[0].OrderApi__Expected_Count__c, batches[0].OrderApi__Actual_Count__c);
    }

    @IsTest
    private static void closingBatch_BeforeCutoff_ExpectBatchNotClosed(){
        OrderApi__Business_Group__c busGroup= [SELECT Id, Name FROM OrderApi__Business_Group__c WHERE Name =: FOUNDATION_BUSINESS_GROUP_STRING];

        String todayMMDDYYDate = System.now().addDays(-1).formatGmt('MMddYY');

        OrderApi__Batch__c batch = createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ todayMMDDYYDate, busGroup.Id);
        insert batch;

        FS_Accounting_Batch_Settings__mdt setting = new FS_Accounting_Batch_Settings__mdt();
        setting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        setting.MasterLabel = busGroup.Name;
        setting.FS_Business_Group_Id__c = busGroup.Id;
        setting.FS_Cutoff_Time__c =  '20:00';
        setting.FS_Timezone__c = 'GMT';

        Test.startTest();
        // fake the job running at 6 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(18,0,0,0));
        Database.executeBatch(new FS_AccountingBatchesClosingJob(new List<FS_Accounting_Batch_Settings__mdt> {setting}));
        Test.stopTest();

        List<OrderApi__Batch__c> batches = [SELECT Id, Name, OrderApi__Actual_Count__c, OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
                WHERE OrderApi__Business_Group__c = :busGroup.Id AND OrderApi__Is_Closed__c = FALSE];
        System.assertNotEquals(batches, null);
        System.assertEquals(1, batches.size());
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ todayMMDDYYDate, batches[0].Name);
        System.assertEquals(batches[0].OrderApi__Actual_Count__c, 2);
        System.assertEquals(batches[0].OrderApi__Actual_Amount__c, 367.12);
    }

    private static OrderApi__Batch__c createBatch(String name, Id busGroupId){
        OrderApi__Batch__c batch = new OrderApi__Batch__c();
        batch.Name = name;
        batch.OrderApi__Expected_Count__c = null;
        batch.OrderApi__Expected_Amount__c = null;
        batch.OrderApi__Business_Group__c = busGroupId;
        batch.OrderApi__Entity__c = 'Contact';
        batch.OrderApi__Payment_Type__c = 'Credit Card';
        batch.OrderApi__Actual_Count__c = 2;
        batch.OrderApi__Actual_Amount__c = 367.12;

        return batch;
    }

    @IsTest
    private static void closeMultipleBatches_BothExpired_BothClosed() {
        OrderApi__Business_Group__c fBusinessGroup,
                cBusinessGroup;

        OrderApi__Business_Group__c foundBusinessGroup = foundBusinessGroup(fBusinessGroup);
        OrderApi__Business_Group__c companyBusinessGroup = companyBusinessGroup(cBusinessGroup);

        String timeMMDDYY = System.now().addDays(-1).formatGmt('MMddYY');

        OrderApi__Batch__c foundBatch = 
                createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ timeMMDDYY, foundBusinessGroup.Id);
        OrderApi__Batch__c companyBatch = 
                createBatch('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ timeMMDDYY, companyBusinessGroup.Id);

        insert new List<OrderApi__Batch__c>{foundBatch, companyBatch};

        FS_Accounting_Batch_Settings__mdt foundSetting = new FS_Accounting_Batch_Settings__mdt();
        foundSetting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        foundSetting.MasterLabel = foundBusinessGroup.Name;
        foundSetting.FS_Business_Group_Id__c = foundBusinessGroup.Id;
        foundSetting.FS_User_Profile_Id__c = UserInfo.getProfileId();
        foundSetting.FS_Cutoff_Time__c =  '20:00';
        foundSetting.FS_Timezone__c = 'GMT';

        FS_Accounting_Batch_Settings__mdt companySetting = new FS_Accounting_Batch_Settings__mdt();
        companySetting.FS_Batch_Name_Format__c = 'Portal '+ COMPANY_BUSINESS_GROUP_STRING +' MMDDYY';
        companySetting.MasterLabel = companyBusinessGroup.Name;
        companySetting.FS_Business_Group_Id__c = companyBusinessGroup.Id;
        companySetting.FS_User_Profile_Id__c = UserInfo.getProfileId();
        companySetting.FS_Cutoff_Time__c =  '16:00';
        companySetting.FS_Timezone__c = 'GMT';

        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>{
                foundSetting,
                companySetting
        };
        
        Test.startTest();
        // fake the job running at 11 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(23,0,0,0));
        Database.executeBatch(new FS_AccountingBatchesClosingJob(settings));
        Test.stopTest();

        for (OrderApi__Batch__c batch  : [SELECT Id, Name, OrderApi__Actual_Count__c, 
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
                WHERE Id = :foundBatch.Id OR Id = :companyBatch.Id]) {
            
            if (batch.Id == foundBatch.Id) {
                foundBatch = batch;
            } else if (batch.Id == companyBatch.Id) {
                companyBatch = batch;
            } else {
                System.assert(false, 'Should not hit this line');
            }
        }

        System.assertNotEquals(foundBatch, null);
        System.assert(foundBatch.OrderApi__Is_Closed__c == true);
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ timeMMDDYY, foundBatch.Name);
        System.assertEquals(2, foundBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Amount__c, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Count__c, foundBatch.OrderApi__Actual_Count__c);

        System.assertNotEquals(companyBatch, null);
        System.assert(companyBatch.OrderApi__Is_Closed__c == true);
        System.assertEquals('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ timeMMDDYY, companyBatch.Name);
        System.assertEquals(2, companyBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, companyBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(companyBatch.OrderApi__Expected_Amount__c, companyBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(companyBatch.OrderApi__Expected_Count__c, companyBatch.OrderApi__Actual_Count__c);

    }

    @IsTest
    private static void multipleBatches_OneExpired_ExpectOneClosedOtherNotClosed() {
        OrderApi__Business_Group__c fBusinessGroup,
                cBusinessGroup;

        OrderApi__Business_Group__c foundBusinessGroup = foundBusinessGroup(fBusinessGroup);
        OrderApi__Business_Group__c companyBusinessGroup = companyBusinessGroup(cBusinessGroup);

        String foundationSettingTimezone = 'GMT';
        Datetime foundCutoffTime = Datetime.newInstanceGmt(System.today(), Time.newInstance(10,0,0,0));
        String foundationTimeMMDDYY = foundCutoffTime.formatGmt('MMddYY'); // getCorrectCutoffDateString(foundCutoffTime, timeNow, foundationTimeMMDDYY);

        String companySettingTimeZone = 'Pacific/Pitcairn'; // GMT -8
        Datetime companyCutoffTime = Datetime.newInstanceGmt(System.today(), Time.newInstance(18,0,0,0));
        String companyTimeMMDDYY = companyCutoffTime.formatGmt('MMddYY');


        OrderApi__Batch__c foundBatch =
                createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ foundationTimeMMDDYY, foundBusinessGroup.Id);
        OrderApi__Batch__c companyBatch =
                createBatch('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ companyTimeMMDDYY, companyBusinessGroup.Id);

        insert new List<OrderApi__Batch__c>{foundBatch, companyBatch};

        String cutoffMin;

        FS_Accounting_Batch_Settings__mdt foundSetting = new FS_Accounting_Batch_Settings__mdt();
        foundSetting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        foundSetting.MasterLabel = foundBusinessGroup.Name;
        foundSetting.FS_Business_Group_Id__c = foundBusinessGroup.Id;
        foundSetting.FS_User_Profile_Id__c = UserInfo.getProfileId();

        cutoffMin = String.valueOf(foundCutoffTime.minuteGmt());

        cutoffMin = formatCutoffMin(cutoffMin);

        foundSetting.FS_Cutoff_Time__c = foundCutoffTime.hourGmt() + ':' + cutoffMin;
        foundSetting.FS_Timezone__c = foundationSettingTimezone;

        FS_Accounting_Batch_Settings__mdt companySetting = new FS_Accounting_Batch_Settings__mdt();
        companySetting.FS_Batch_Name_Format__c = 'Portal '+ COMPANY_BUSINESS_GROUP_STRING +' MMDDYY';
        companySetting.MasterLabel = companyBusinessGroup.Name;
        companySetting.FS_Business_Group_Id__c = companyBusinessGroup.Id;
        companySetting.FS_User_Profile_Id__c = UserInfo.getProfileId();

        cutoffMin = String.valueOf(companyCutoffTime.minuteGmt());

        cutoffMin = formatCutoffMin(cutoffMin);

        companySetting.FS_Cutoff_Time__c = companyCutoffTime.hourGmt() + ':' + cutoffMin;

        companySetting.FS_Timezone__c = companySettingTimeZone;

        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>{
                foundSetting,
                companySetting
        };

        Test.startTest();
        // fake the job running at 11 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(18,0,0,0)); //6pm
        Database.executeBatch(new FS_AccountingBatchesClosingJob(settings));
        Test.stopTest();

        for (OrderApi__Batch__c batch  : [SELECT Id, Name, OrderApi__Actual_Count__c,
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
        WHERE Id = :foundBatch.Id OR Id = :companyBatch.Id]) {

            if (batch.Id == foundBatch.Id) {
                foundBatch = batch;
            } else if (batch.Id == companyBatch.Id) {
                companyBatch = batch;
            } else {
                System.assert(false, 'Should not hit this line');
            }
        }

        System.assertNotEquals(foundBatch, null);
        System.assert(foundBatch.OrderApi__Is_Closed__c == true);
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ foundationTimeMMDDYY, foundBatch.Name);
        System.assertEquals(2, foundBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Amount__c, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Count__c, foundBatch.OrderApi__Actual_Count__c);


        System.assertNotEquals(companyBatch, null);
        System.assert(companyBatch.OrderApi__Is_Closed__c == false);
        System.assertEquals('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ companyTimeMMDDYY, companyBatch.Name);
        System.assertEquals(2, companyBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, companyBatch.OrderApi__Actual_Amount__c);

    }

    @IsTest
    private static void closeMultipleBatches_BothClosedDifferentTimezones_ExpectBothClosed() {
        OrderApi__Business_Group__c fBusinessGroup,
                cBusinessGroup;

        OrderApi__Business_Group__c foundBusinessGroup = foundBusinessGroup(fBusinessGroup);
        OrderApi__Business_Group__c companyBusinessGroup = companyBusinessGroup(cBusinessGroup);

        String timeNowMMDDYY = System.now().addDays(-1).formatGmt('MMddYY');

        OrderApi__Batch__c foundBatch =
                createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ timeNowMMDDYY, foundBusinessGroup.Id);
        OrderApi__Batch__c companyBatch =
                createBatch('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ timeNowMMDDYY, companyBusinessGroup.Id);

        insert new List<OrderApi__Batch__c>{foundBatch, companyBatch};

        FS_Accounting_Batch_Settings__mdt foundSetting = new FS_Accounting_Batch_Settings__mdt();
        foundSetting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        foundSetting.MasterLabel = foundBusinessGroup.Name;
        foundSetting.FS_Business_Group_Id__c = foundBusinessGroup.Id;
        foundSetting.FS_User_Profile_Id__c = UserInfo.getProfileId();
        foundSetting.FS_Cutoff_Time__c =  '20:00';
        foundSetting.FS_Timezone__c = 'GMT';

        FS_Accounting_Batch_Settings__mdt companySetting = new FS_Accounting_Batch_Settings__mdt();
        companySetting.FS_Batch_Name_Format__c = 'Portal '+ COMPANY_BUSINESS_GROUP_STRING +' MMDDYY';
        companySetting.MasterLabel = companyBusinessGroup.Name;
        companySetting.FS_Business_Group_Id__c = companyBusinessGroup.Id;
        companySetting.FS_User_Profile_Id__c = UserInfo.getProfileId();
        companySetting.FS_Cutoff_Time__c = '6:00';
        companySetting.FS_Timezone__c = 'Pacific/Kiritimati'; // GMT +14

        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>{
                foundSetting,
                companySetting
        };

        Test.startTest();
        // fake the job running at 11 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(23,0,0,0));
        Database.executeBatch(new FS_AccountingBatchesClosingJob(settings));
        Test.stopTest();

        for (OrderApi__Batch__c batch  : [SELECT Id, Name, OrderApi__Actual_Count__c,
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
        WHERE Id = :foundBatch.Id OR Id = :companyBatch.Id]) {

            if (batch.Id == foundBatch.Id) {
                foundBatch = batch;
            } else if (batch.Id == companyBatch.Id) {
                companyBatch = batch;
            } else {
                System.assert(false, 'Should not hit this line');
            }
        }

        System.assertNotEquals(foundBatch, null);
        System.assert(foundBatch.OrderApi__Is_Closed__c == true);
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ timeNowMMDDYY, foundBatch.Name);
        System.assertEquals(2, foundBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Amount__c, foundBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(foundBatch.OrderApi__Expected_Count__c, foundBatch.OrderApi__Actual_Count__c);


        System.assertNotEquals(companyBatch, null);
        System.assert(companyBatch.OrderApi__Is_Closed__c == true);
        System.assertEquals('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ timeNowMMDDYY, companyBatch.Name);
        System.assertEquals(2, companyBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, companyBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(companyBatch.OrderApi__Expected_Amount__c, companyBatch.OrderApi__Actual_Amount__c);
        System.assertEquals(companyBatch.OrderApi__Expected_Count__c, companyBatch.OrderApi__Actual_Count__c);

    }

    @IsTest
    private static void multipleBatches_BothOpenDifferentTimezones_ExpectBothOpen() {
        OrderApi__Business_Group__c fBusinessGroup,
                cBusinessGroup;

        OrderApi__Business_Group__c foundBusinessGroup = foundBusinessGroup(fBusinessGroup);
        OrderApi__Business_Group__c companyBusinessGroup = companyBusinessGroup(cBusinessGroup);

        Datetime timeNow = Datetime.newInstanceGmt(System.today(),
                Time.newInstance(22,0,0,0)); // 10pm

        String foundationTimeMMDDYY = timeNow.formatGmt('MMddYY');

        String foundationSettingTimezone = 'Pacific/Marquesas'; // GMT -9:30
        Datetime foundCutoffTime = Datetime.newInstanceGmt(System.today(),
                Time.newInstance(23,0,0,0)); // 11 pm
        // foundationTimeMMDDYY = getCorrectCutoffDateString(foundCutoffTime, timeNow, foundationTimeMMDDYY);

        String companySettingTimeZone = 'Asia/Sakhalin'; // GMT +11
        Datetime companyCutoffTime = Datetime.newInstanceGmt(System.today(),
                Time.newInstance(21,0,0,0)); //9PM
                //convertGMTDateTimeToSpecifiedTimezone(timeNow.addHours(1), companySettingTimeZone);
        String companyTimeMMDDYY = companyCutoffTime.formatGmt('MMddYY');
        // companyTimeMMDDYY = getCorrectCutoffDateString(timeNow, companyCutoffTime, companyTimeMMDDYY);

        OrderApi__Batch__c foundBatch =
                createBatch('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ foundationTimeMMDDYY, foundBusinessGroup.Id);
        OrderApi__Batch__c companyBatch =
                createBatch('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ companyTimeMMDDYY, companyBusinessGroup.Id);

        insert new List<OrderApi__Batch__c>{foundBatch, companyBatch};

        String cutoffMin;

        FS_Accounting_Batch_Settings__mdt foundSetting = new FS_Accounting_Batch_Settings__mdt();
        foundSetting.FS_Batch_Name_Format__c = 'Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' MMDDYY';
        foundSetting.MasterLabel = foundBusinessGroup.Name;
        foundSetting.FS_Business_Group_Id__c = foundBusinessGroup.Id;
        foundSetting.FS_User_Profile_Id__c = UserInfo.getProfileId();

        cutoffMin = String.valueOf(foundCutoffTime.minuteGmt());

        cutoffMin = formatCutoffMin(cutoffMin);

        foundSetting.FS_Cutoff_Time__c = foundCutoffTime.hourGmt() + ':' + cutoffMin;
        foundSetting.FS_Timezone__c = foundationSettingTimezone;

        FS_Accounting_Batch_Settings__mdt companySetting = new FS_Accounting_Batch_Settings__mdt();
        companySetting.FS_Batch_Name_Format__c = 'Portal '+ COMPANY_BUSINESS_GROUP_STRING +' MMDDYY';
        companySetting.MasterLabel = companyBusinessGroup.Name;
        companySetting.FS_Business_Group_Id__c = companyBusinessGroup.Id;
        companySetting.FS_User_Profile_Id__c = UserInfo.getProfileId();

        cutoffMin = String.valueOf(companyCutoffTime.minuteGmt());

        cutoffMin = formatCutoffMin(cutoffMin);

        companySetting.FS_Cutoff_Time__c = companyCutoffTime.hourGmt() + ':' + cutoffMin;

        companySetting.FS_Timezone__c = companySettingTimeZone;

        List<FS_Accounting_Batch_Settings__mdt> settings = new List<FS_Accounting_Batch_Settings__mdt>{
                foundSetting,
                companySetting
        };

        Test.startTest();
        // fake the job running at 11 pm and looking for records to close on the previous day
        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(2,0,0,0)); // run job at 2am
        Database.executeBatch(new FS_AccountingBatchesClosingJob(settings));
        Test.stopTest();

        for (OrderApi__Batch__c batch  : [SELECT Id, Name, OrderApi__Actual_Count__c,
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
        WHERE Id = :foundBatch.Id OR Id = :companyBatch.Id]) {

            if (batch.Id == foundBatch.Id) {
                foundBatch = batch;
            } else if (batch.Id == companyBatch.Id) {
                companyBatch = batch;
            } else {
                System.assert(false, 'Should not hit this line');
            }
        }

        System.assertNotEquals(foundBatch, null);
        System.assert(foundBatch.OrderApi__Is_Closed__c == false);
        System.assertEquals('Portal '+ FOUNDATION_BUSINESS_GROUP_STRING +' '+ foundationTimeMMDDYY, foundBatch.Name);
        System.assertEquals(2, foundBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, foundBatch.OrderApi__Actual_Amount__c);


        System.assertNotEquals(companyBatch, null);
        System.assert(companyBatch.OrderApi__Is_Closed__c == false);
        System.assertEquals('Portal '+ COMPANY_BUSINESS_GROUP_STRING +' '+ companyTimeMMDDYY, companyBatch.Name);
        System.assertEquals(2, companyBatch.OrderApi__Actual_Count__c);
        System.assertEquals(367.12, companyBatch.OrderApi__Actual_Amount__c);

    }

    @IsTest
    private static void closingBatches_OpenTimeZonesAllHours_ExpectOpen_1_of_4() {
        Integer count = 0;
        Integer divideBy = 4;

        openBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_OpenTimeZonesAllHours_ExpectOpen_2_of_4() {
        Integer count = 1;
        Integer divideBy = 4;

        openBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_OpenTimeZonesAllHours_ExpectOpen_3_of_4() {
        Integer count = 2;
        Integer divideBy = 4;

        openBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_OpenTimeZonesAllHours_ExpectOpen_4_of_4() {
        Integer count = 3;
        Integer divideBy = 4;

        openBatchAllTimeZonesHelper(count,divideBy);
    }

    private static void openBatchAllTimeZonesHelper(Integer count, Integer division) {
        Integer chunkSize = getTimeZoneSIDs().size() / division;
        Integer startIndex = count * chunkSize;
        Integer endIndex = getTimeZoneSIDs().size() < (count + 1) * chunkSize ? getTimeZoneSIDs().size() : (count + 1) * chunkSize;


        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(0,0,0,0));
        Datetime timeNow = FS_AccountingBatchesClosingJob.batchesToCloseGMT;

        // List<String> timeZoneSIDs =  new List<String>{'Pacific/Kiritimati'}; // new List<String>();  // new List<String>{'Pacific/Kiritimati'};

        List<String> allTimeZoneSIDs = getTimeZoneSIDs();
        if(endIndex == null) {
            endIndex = allTimeZoneSIDs.size();
        }

        List<String> timeZoneSIDs = new List<String>();
        for (Integer i = startIndex; i < endIndex; i++) {
            timeZoneSIDs.add(allTimeZoneSIDs[i]);
        }

        Map<String, OrderApi__Business_Group__c> timeZoneSIDHoursToBusinessGroup = new Map<String, OrderApi__Business_Group__c>();
        Map<String, OrderApi__Batch__c> timeZoneSIDHoursToBatch = new Map<String, OrderApi__Batch__c>();
        Map<String, FS_Accounting_Batch_Settings__mdt> timeZoneSIDHoursToBatchSetting = new Map<String, FS_Accounting_Batch_Settings__mdt>();
        Map<String, String> timeZoneSIDHoursToDateMMDDYY = new Map<String, String>();
        Map<String, String> timeZoneSIDHoursToTimeZone = new Map<String, String>();
        Map<String, Integer> timeZoneSIDHoursToHours = new Map<String, Integer>();


        String businessGroupPrefix = 'BG ';

        // create a business group for each timezone and for every hour
        for (String currTimeZone : timeZoneSIDs) {
            for (Integer i = 0; i < 24 ; i++) {
                String currTimeZoneKey = businessGroupPrefix + i + ' ' + currTimeZone;
                timeZoneSIDHoursToBusinessGroup.put(currTimeZoneKey, new OrderApi__Business_Group__c(Name = businessGroupPrefix + i + ' ' + currTimeZone));
                timeZoneSIDHoursToTimeZone.put(currTimeZoneKey, currTimeZone);
                timeZoneSIDHoursToHours.put(currTimeZoneKey, i);
            }
        }

        insert timeZoneSIDHoursToBusinessGroup.values();

        // create a batch for each timezone and for every hour
        createBatchesAndSettings(timeZoneSIDHoursToBusinessGroup, timeNow, timeZoneSIDHoursToTimeZone,
                timeZoneSIDHoursToHours, timeZoneSIDHoursToBatch,
                timeZoneSIDHoursToDateMMDDYY, timeZoneSIDHoursToBatchSetting, TEST_BATCH.OPEN);

        Test.startTest();
        List<FS_Accounting_Batch_Settings__mdt> cmtSettings = timeZoneSIDHoursToBatchSetting.values();
        Database.executeBatch(new FS_AccountingBatchesClosingJob(cmtSettings), cmtSettings.size());
        Test.stopTest();

        Map<Id, OrderApi__Batch__c> batchFromDatabase = new Map<Id, OrderApi__Batch__c>(
        [SELECT Id, Name, OrderApi__Actual_Count__c,
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
        WHERE Id IN :timeZoneSIDHoursToBatch.values()]
        );

        for (String currTimeZoneKey : timeZoneSIDHoursToBatch.keySet()) {
            OrderApi__Batch__c batch = batchFromDatabase.get(timeZoneSIDHoursToBatch.get(currTimeZoneKey).Id);
            String timeMMDDYY = timeZoneSIDHoursToDateMMDDYY.get(currTimeZoneKey);
            FS_Accounting_Batch_Settings__mdt setting = timeZoneSIDHoursToBatchSetting.get(currTimeZoneKey);

            System.assertNotEquals(batch, null);
            System.assertNotEquals(batch.Id, null);
            System.assertEquals(false, batch.OrderApi__Is_Closed__c, 'Expected batch to be open.\n' +
                    'Current Timezone Key: ' + currTimeZoneKey +
                    '\nFor Batch: ' + batch.Name +
                    '\nWith settings ' + setting + '\n');
            System.assertEquals('Portal '+ currTimeZoneKey + ' ' + timeMMDDYY, batch.Name);
            System.assertEquals(2, batch.OrderApi__Actual_Count__c);
            System.assertEquals(367.12, batch.OrderApi__Actual_Amount__c);
//            System.assertEquals(batch.OrderApi__Expected_Amount__c, batch.OrderApi__Actual_Amount__c);
//            System.assertEquals(batch.OrderApi__Expected_Count__c, batch.OrderApi__Actual_Count__c);
        }
    }

    @IsTest
    private static void closingBatches_ClosedTimeZonesAllHours_ExpectClosed_1_of_4() {
        Integer count = 0;
        Integer divideBy = 4;

        closeBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_ClosedTimeZonesAllHours_ExpectClosed_2_of_4() {
        Integer count = 1;
        Integer divideBy = 4;

        closeBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_ClosedTimeZonesAllHours_ExpectClosed_3_of_4() {
        Integer count = 2;
        Integer divideBy = 4;

        closeBatchAllTimeZonesHelper(count,divideBy);
    }

    @IsTest
    private static void closingBatches_ClosedTimeZonesAllHours_ExpectClosed_4_of_4() {
        Integer count = 3;
        Integer divideBy = 4;

        closeBatchAllTimeZonesHelper(count,divideBy);
    }

    private static void closeBatchAllTimeZonesHelper(Integer count, Integer division) {
        Integer chunkSize = getTimeZoneSIDs().size() / division;
        Integer startIndex = count * chunkSize;
        Integer endIndex = getTimeZoneSIDs().size() < (count + 1) * chunkSize ? getTimeZoneSIDs().size() : (count + 1) * chunkSize;

        FS_AccountingBatchesClosingJob.batchesToCloseGMT =
                Datetime.newInstanceGmt(System.today().addDays(-1), Time.newInstance(0,0,0,0));

        // List<String> timeZoneSIDs =  new List<String>{'Pacific/Kiritimati'}; // new List<String>();  // new List<String>{'Pacific/Kiritimati'};

        List<String> allTimeZoneSIDs = getTimeZoneSIDs();
        if(endIndex == null) {
            endIndex = allTimeZoneSIDs.size();
        }

        List<String> timeZoneSIDs = new List<String>();
        for (Integer i = startIndex; i < endIndex; i++) {
            timeZoneSIDs.add(allTimeZoneSIDs[i]);
        }

        Map<String, OrderApi__Business_Group__c> timeZoneSIDHoursToBusinessGroup = new Map<String, OrderApi__Business_Group__c>();
        Map<String, OrderApi__Batch__c> timeZoneSIDHoursToBatch = new Map<String, OrderApi__Batch__c>();
        Map<String, FS_Accounting_Batch_Settings__mdt> timeZoneSIDHoursToBatchSetting = new Map<String, FS_Accounting_Batch_Settings__mdt>();
        Map<String, String> timeZoneSIDHoursToDateMMDDYY = new Map<String, String>();
        Map<String, String> timeZoneSIDHoursToTimeZone = new Map<String, String>();
        Map<String, Integer> timeZoneSIDHoursToHours = new Map<String, Integer>();

        Datetime timeNow = FS_AccountingBatchesClosingJob.batchesToCloseGMT;
        String businessGroupPrefix = 'BG ';

        // create a business group for each timezone and for every hour
        for (String currTimeZone : timeZoneSIDs) {
            for (Integer i = -1; i > -24 ; i--) {
                String currTimeZoneKey = businessGroupPrefix + i + ' ' + currTimeZone;
                timeZoneSIDHoursToBusinessGroup.put(currTimeZoneKey, new OrderApi__Business_Group__c(Name = businessGroupPrefix + i + ' ' + currTimeZone));
                timeZoneSIDHoursToTimeZone.put(currTimeZoneKey, currTimeZone);
                timeZoneSIDHoursToHours.put(currTimeZoneKey, i);
            }
        }

        insert timeZoneSIDHoursToBusinessGroup.values();

        // create a batch for each timezone and for every hour
        createBatchesAndSettings(timeZoneSIDHoursToBusinessGroup, timeNow, timeZoneSIDHoursToTimeZone,
                timeZoneSIDHoursToHours, timeZoneSIDHoursToBatch,
                timeZoneSIDHoursToDateMMDDYY, timeZoneSIDHoursToBatchSetting, TEST_BATCH.CLOSE);

        Test.startTest();
        List<FS_Accounting_Batch_Settings__mdt> cmtSettings = timeZoneSIDHoursToBatchSetting.values();
        Database.executeBatch(new FS_AccountingBatchesClosingJob(cmtSettings), cmtSettings.size());
        Test.stopTest();

        Map<Id, OrderApi__Batch__c> batchFromDatabase = new Map<Id, OrderApi__Batch__c>(
        [SELECT Id, Name, OrderApi__Actual_Count__c,
                OrderApi__Actual_Amount__c, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c,
                OrderApi__Is_Closed__c, OrderApi__Closed_Date__c FROM OrderApi__Batch__c
        WHERE Id IN :timeZoneSIDHoursToBatch.values()]
        );

        for (String currTimeZoneKey : timeZoneSIDHoursToBatch.keySet()) {
            OrderApi__Batch__c batch = batchFromDatabase.get(timeZoneSIDHoursToBatch.get(currTimeZoneKey).Id);
            String timeMMDDYY = timeZoneSIDHoursToDateMMDDYY.get(currTimeZoneKey);
            FS_Accounting_Batch_Settings__mdt setting = timeZoneSIDHoursToBatchSetting.get(currTimeZoneKey);

            System.assertNotEquals(batch, null);
            System.assertNotEquals(batch.Id, null);
            System.assertEquals(true, batch.OrderApi__Is_Closed__c, 'Expected batch to be closed.\n' +
                    'Current Timezone Key: ' + currTimeZoneKey +
                    '\nFor Batch: ' + batch.Name +
                    '\nWith settings ' + setting + '\n');
            System.assertEquals('Portal '+ currTimeZoneKey + ' ' + timeMMDDYY, batch.Name);
            System.assertEquals(2, batch.OrderApi__Actual_Count__c);
            System.assertEquals(367.12, batch.OrderApi__Actual_Amount__c);
            System.assertEquals(batch.OrderApi__Expected_Amount__c, batch.OrderApi__Actual_Amount__c);
            System.assertEquals(batch.OrderApi__Expected_Count__c, batch.OrderApi__Actual_Count__c);
        }
    }

    private static void createBatchesAndSettings(Map<String, OrderApi__Business_Group__c> timeZoneSIDHoursToBusinessGroup,
            Datetime timeNowIn, Map<String, String> timeZoneSIDHoursToTimeZone,
            Map<String, Integer> timeZoneSIDHoursToHours,
            Map<String, OrderApi__Batch__c> timeZoneSIDHoursToBatch,
            Map<String, String> timeZoneSIDHoursToDateMMDDYY,
            Map<String, FS_Accounting_Batch_Settings__mdt> timeZoneSIDHoursToBatchSetting,
            FS_AccountingBatchesClosingJobTest.TEST_BATCH testMode) {


        for (String currTimeZoneKey : timeZoneSIDHoursToBusinessGroup.keySet()) {

            String timeZone = timeZoneSIDHoursToTimeZone.get(currTimeZoneKey);
            OrderApi__Business_Group__c bg = timeZoneSIDHoursToBusinessGroup.get(currTimeZoneKey);


            Integer hoursAdj = timeZoneSIDHoursToHours.get(currTimeZoneKey);
            Datetime adjustedTimeInGMT = timeNowIn.addHours(hoursAdj);
            Datetime cutoffTimeLocalTime = convertGMTDateTimeToSpecifiedTimezone(adjustedTimeInGMT, timeZone);

            Datetime timeNow = timeNowIn; //adjustForTimezonesOver12Hours(timeNowIn, timeZone);

            Integer hoursAdjInSeconds = hoursAdj * 3600;
            Integer timeZoneOffsetInSeconds = getTimezoneOffsetFromGMT(adjustedTimeInGMT, timeZone);

            if (hoursAdjInSeconds + timeZoneOffsetInSeconds >= 0) {
                timeNow = timeNowIn.addDays(1); // to account for timezone differences pushing the date to a new day
            }

            if (testMode == TEST_BATCH.OPEN) {
                timeNow = timeNow.addDays(1); // we need to move the date one more day in the future so the batch will be left open
            }

            String timeMMDDYY = timeNow.formatGmt('MMddYY');


            OrderApi__Batch__c batchToCreate =
                    createBatch('Portal ' + currTimeZoneKey + ' ' + timeMMDDYY, bg.Id);

            timeZoneSIDHoursToBatch.put(currTimeZoneKey, batchToCreate);

            timeZoneSIDHoursToDateMMDDYY.put(currTimeZoneKey, timeMMDDYY);

            FS_Accounting_Batch_Settings__mdt setting = new FS_Accounting_Batch_Settings__mdt();
            setting.FS_Batch_Name_Format__c = 'Portal ' + currTimeZoneKey + ' MMDDYY';
            setting.MasterLabel = bg.Name;
            setting.FS_Business_Group_Id__c = bg.Id;
            setting.FS_User_Profile_Id__c = UserInfo.getProfileId();

            String cutoffMin = formatCutoffMin(String.valueOf(cutoffTimeLocalTime.minuteGmt()));

            setting.FS_Cutoff_Time__c = cutoffTimeLocalTime.hourGmt() + ':' + cutoffMin;
            setting.FS_Timezone__c = timeZone;

            timeZoneSIDHoursToBatchSetting.put(currTimeZoneKey, setting);

        }

        insert timeZoneSIDHoursToBatch.values();
    }

    private static List<String> timeZoneSIDs = null;
    private static List<String> getTimeZoneSIDs() {
        if (timeZoneSIDs == null) {

            List<PicklistEntry> picklistSIDs = Schema.SObjectType.User.fields.TimeZoneSidKey.picklistValues;
            timeZoneSIDs = new List<String>();

            for (PicklistEntry currEntry : picklistSIDs) {
                timeZoneSIDs.add(currEntry.getValue());
            }
        }

        return timeZoneSIDs;
    }

    private static OrderApi__Business_Group__c foundBusinessGroup(OrderApi__Business_Group__c foundBusinessGroup){
        for (OrderApi__Business_Group__c bg : [SELECT Id, Name FROM OrderApi__Business_Group__c]) {
            if (bg.Name == FOUNDATION_BUSINESS_GROUP_STRING) {
                foundBusinessGroup = bg;
            }
        }
        return foundBusinessGroup;
    }
    private static OrderApi__Business_Group__c companyBusinessGroup(OrderApi__Business_Group__c companyBusinessGroup){
        for (OrderApi__Business_Group__c bg : [SELECT Id, Name FROM OrderApi__Business_Group__c]) {
            if (bg.Name == COMPANY_BUSINESS_GROUP_STRING) {
                companyBusinessGroup = bg;
            }
        }
        return companyBusinessGroup;
    }
    private static String formatCutoffMin (String cutoffMin){
        if (cutoffMin.length() == 1) {
            cutoffMin = '0' + cutoffMin;
        }
        return cutoffMin;
    }


    private static Datetime convertGMTDateTimeToSpecifiedTimezone(Datetime gmtTimeToConvert, String timeZone) {
        return gmtTimeToConvert.addSeconds(getTimezoneOffsetFromGMT(gmtTimeToConvert, timeZone));
    }

    private static Integer getTimezoneOffsetFromGMT(Datetime gmtTimeToConvert, String timeZone) {
        System.TimeZone gmtTimeZone = System.TimeZone.getTimeZone('GMT');
        System.TimeZone targetTimeZone = System.TimeZone.getTimeZone(timeZone);

        Integer gmtTimeZoneOffSet = gmtTimeZone.getOffset(gmtTimeToConvert);
        System.assertEquals(0, gmtTimeZoneOffSet, 'gmtTimeToConvert param passed to method was not in GMT time');

        Integer targetTimeZoneOffset = targetTimeZone.getOffset(gmtTimeToConvert);

        Integer adjustmentInSeconds = (targetTimeZoneOffset - gmtTimeZoneOffSet) / 1000;

        return adjustmentInSeconds;
    }
}