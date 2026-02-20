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

global without sharing class FS_AccountingBatchRoutingRule extends Framework.Domain {

    // turns out Fonteva overwrites the batch value as part of rapid order entry.
    // we need to force the value in these cases.
    private static Set<Id> receiptsToApplyBatchTo = new Set<Id>();
    private static List<FS_Accounting_Batch_Settings__mdt> testSettings;

    @TestVisible
    private static void getTestSettings(List<FS_Accounting_Batch_Settings__mdt> testSettingsIn) {
        testSettings = testSettingsIn;

    }

    public FS_AccountingBatchRoutingRule(List<OrderApi__Receipt__c> sObjectList) {
        super(sObjectList);
    }

    @TestVisible
    private static final String CONTACT_STRING = 'Contact';
    private static final String CREDIT_CARD_STRING = 'Credit Card';

    global class Constructor implements Framework.Domain.DomainConstructor {
        global Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_AccountingBatchRoutingRule(sObjectList);
        }
    }

    public override void beforeUpdate(Map<Id, SObject> oldRecords) {
        Framework.Log.push(FS_AccountingBatchRoutingRule.class.getName(), 'beforeUpdate');
        processReceiptsAndAssignToBatches(oldRecords);
        Framework.Log.pop();
    }

    private void processReceiptsAndAssignToBatches(Map<Id, SObject> oldRecords) {
        List<OrderApi__Receipt__c> receiptsToBeProcessed = new List<OrderApi__Receipt__c>();
        for (OrderApi__Receipt__c receipt : (List<OrderApi__Receipt__c>) records) {

            returnReceipts(receipt,oldRecords,receiptsToBeProcessed);

        }

        if (!receiptsToBeProcessed.isEmpty()) {
            updateBatchIdOnReceipt(receiptsToBeProcessed);
        }
    }

    private void returnReceipts(OrderApi__Receipt__c receipt,Map<Id, SObject> oldRecords,List<OrderApi__Receipt__c> receiptsToBeProcessed){
        if (receipt.OrderApi__Is_Posted__c
                && (oldRecords == null
                || oldRecords.get(receipt.Id) == null
                || !((OrderApi__Receipt__c) oldRecords.get(receipt.Id)).OrderApi__Is_Posted__c
                || receiptsToApplyBatchTo.contains(receipt.Id))
                && receipt.OrderApi__Batch__c == null) {
            receiptsToApplyBatchTo.add(receipt.Id); // need this to override Rapid order entry
            receiptsToBeProcessed.add(receipt);
        }
    }

    private static Set<String> createIdsListFromString(String idsString) {
        String validStr = String.escapeSingleQuotes(idsString);
        Set<String> result = new Set<String>();
        List<String> idsInStringFormat = validStr.split(',');
        for (String strId : idsInStringFormat) {
            try {
                Id currentId = (Id) strId.trim();
                result.add(String.valueOf(currentId));
            } catch (Exception ex) {
                result.add(strId);
                Framework.Log.debugException(ex);
            }
        }
        return result;
    }

    private static String getBatchMapKey(Id bgId, String profileId, String paymentType, String paymentGateway) {
        String resultString = bgId + ((profileId != null && profileId != '') ? '_' + profileId : '') + ((paymentType != null && paymentType != '') ? '_' + paymentType : '') + ((paymentGateway != null && paymentGateway != '') ? '_' + paymentGateway : '');
        return resultString;
    }

    private static Set<String> createPaymentTypeListFromString(String paymentTypeString) {
        String validStr = String.escapeSingleQuotes(paymentTypeString);
        Set<String> result = new Set<String>();
        List<String> paymentTypesInStringFormat = validStr.split(',');
        for (String paymentType : paymentTypesInStringFormat) {
            try {
                String currentPaymentType = paymentType.trim();
                result.add(currentPaymentType);
            } catch (Exception ex) {
                Framework.Log.debugException(ex);
            }
        }
        return result;
    }

    private static List<String> getBatchKeys(FS_Accounting_Batch_Settings__mdt setting) {
        List<String> listOfBatchKeys = new List<String>();
        List<String> profileIdsList = new List<String>();
        List<String> paymentTypeList = new List<String>();

        if (setting.FS_User_Profile_Id__c != null) {
            profileIdsList.addAll(createIdsListFromString(setting.FS_User_Profile_Id__c));
        }

        if (setting.FS_Payment_Type__c != null) {
            paymentTypeList.addAll(createPaymentTypeListFromString(setting.FS_Payment_Type__c));
        }

        if (profileIdsList.isEmpty()) {
            profileIdsList.add('');
        }

        if (paymentTypeList.isEmpty()) {
            paymentTypeList.add('');
        }

        String paymentGateway = '';
        if (String.isNotBlank(setting.FS_Payment_Gateway_Record_Id__c)) {
            try {
                paymentGateway = (Id)setting.FS_Payment_Gateway_Record_Id__c;
            } catch (Exception ex) {
                paymentGateway = setting.FS_Payment_Gateway_Record_Id__c;
                Framework.Log.debugException(ex);
            }
        }

        for (Integer i = 0; i < profileIdsList.size(); i++) {
            for (Integer j = 0; j < paymentTypeList.size(); j++) {
                listOfBatchKeys.add(getBatchMapKey(setting.FS_Business_Group_Id__c, String.valueOf(profileIdsList[i]), String.valueOf(paymentTypeList[j]), paymentGateway));
            }
        }
        return listOfBatchKeys;
    }

    private static List<String> getAllPossibleKeyStrings(String businessGroupId, String profileId, String paymentType, String paymentGateway) {
        List<String> allPossibleStringKeys = new List<String>();
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, profileId, paymentType, paymentGateway));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, profileId, paymentType, null));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, profileId, null, paymentGateway));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, null, paymentType, paymentGateway));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, null, paymentType, null));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, null, null, paymentGateway));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, profileId, null, null));
        allPossibleStringKeys.add(getBatchMapKey(businessGroupId, null, null, null));
        return allPossibleStringKeys;
    }

    private static FS_Accounting_Batch_Settings__mdt getMatchedMetadata(List<String> allPossibleStringKeys, Map<String, FS_Accounting_Batch_Settings__mdt> batchSettingsByStrings) {
        FS_Accounting_Batch_Settings__mdt matchedSetting;
        for (String bgIdProfileIdPaymentTypePaymentGatewayAsKey : allPossibleStringKeys) {
            if (batchSettingsByStrings.containsKey(bgIdProfileIdPaymentTypePaymentGatewayAsKey)) {
                matchedSetting = batchSettingsByStrings.get(bgIdProfileIdPaymentTypePaymentGatewayAsKey);
                break;
            }
        }
        return matchedSetting;
    }

    private static void updateBatchIdOnReceipt(List<OrderApi__Receipt__c> records) {
        List<FS_Accounting_Batch_Settings__mdt> batchSettings = setBatchSettings(null);

        Map<Id, FS_Accounting_Batch_Settings__mdt> accBatchSettingMap = new Map<Id, FS_Accounting_Batch_Settings__mdt>();
        Map<String, FS_Accounting_Batch_Settings__mdt> batchSettingsByStrings = buildBatchSettingMap(batchSettings);

        List<OrderApi__Receipt__c> receiptsToBeProcessed = new List<OrderApi__Receipt__c>();
        Set<Id> busGroupIds = new Set<Id>();

        //Filtering the receipts based on conditions
        for (OrderApi__Receipt__c receipt : records) {
            List<String> allPossibleKeyStrings = getAllPossibleKeyStrings(receipt.OrderApi__Business_Group__c, UserInfo.getProfileId(), receipt.OrderApi__Payment_Type__c, receipt.OrderApi__Payment_Gateway__c);
            FS_Accounting_Batch_Settings__mdt matchedSetting = getMatchedMetadata(allPossibleKeyStrings, batchSettingsByStrings);
            if (matchedSetting != null) {
                receiptsToBeProcessed.add(receipt);
                busGroupIds.add(receipt.OrderApi__Business_Group__c);
                accBatchSettingMap.put(receipt.OrderApi__Business_Group__c, matchedSetting);
                break;
            }
        }
        if (!receiptsToBeProcessed.isEmpty()) {
            Map<Id, String> batchNamesMap = new Map<Id, String>();
            Map<Id, OrderApi__Batch__c> batchesMap = new Map<Id, OrderApi__Batch__c>();
            //Getting the existing batches of today based on batch name and creating the batchesMap
            if (getBatchNamesMap(accBatchSettingMap.values(), batchNamesMap, null)) {
                for (OrderApi__Batch__c batch : [
                        SELECT Id, Name, OrderApi__Expected_Count__c, OrderApi__Expected_Amount__c, OrderApi__Payment_Gateway__c, OrderApi__Business_Group__c,
                                OrderApi__Entity__c, OrderApi__Payment_Type__c, OrderApi__Opened_Date__c
                        FROM OrderApi__Batch__c
                        WHERE Name IN :batchNamesMap.values() AND OrderApi__Is_Closed__c = FALSE
                ]) {
                    batchesMap.put(batch.OrderApi__Business_Group__c, batch);
                }

                List<OrderApi__Batch__c> batchesToBeInserted = new List<OrderApi__Batch__c>();

                for (Id busGroupId : accBatchSettingMap.keySet()) {
                    //Creating the new batch if it is not existed
                    if (batchesMap.get(busGroupId) == null && String.isNotBlank(batchNamesMap.get(busGroupId)) && busGroupIds.contains(busGroupId)) {
                        FS_Accounting_Batch_Settings__mdt setting = accBatchSettingMap.get(busGroupId);
                        OrderApi__Batch__c batch = new OrderApi__Batch__c();
                        batch.Name = batchNamesMap.get(busGroupId);
                        batch.OrderApi__Expected_Count__c = null;
                        batch.OrderApi__Expected_Amount__c = null;
                        batch.OrderApi__Business_Group__c = busGroupId;
                        batch.OrderApi__Entity__c = CONTACT_STRING;
                        batch.OrderApi__Payment_Type__c = CREDIT_CARD_STRING;
                        batch.OrderApi__Payment_Gateway__c = setting.FS_Payment_Gateway_Record_Id__c;
                        batchesToBeInserted.add(batch);
                        batchesMap.put(busGroupId, batch);
                    }
                }
                insert batchesToBeInserted;//NOPMD
                //Updating the receipt with corresponding batch Id
                receiptsRecords(batchesMap,receiptsToBeProcessed);
            }
        }
    }

    private static List<FS_Accounting_Batch_Settings__mdt> setBatchSettings(List<FS_Accounting_Batch_Settings__mdt> batchSettings){
        if (testSettings != null) {
            batchSettings = testSettings;
        } else {
            batchSettings = [
                    SELECT Id, MasterLabel, FS_Batch_Name_Format__c,FS_Payment_Type__c,FS_Timezone__c,FS_Cutoff_Time__c,FS_Business_Group_Id__c,
                            FS_Payment_Gateway_Record_Id__c, FS_User_Profile_Id__c
                    FROM FS_Accounting_Batch_Settings__mdt WITH SECURITY_ENFORCED
            ];
        }
        return batchSettings;
    }

    private static Map <String, FS_Accounting_Batch_Settings__mdt> buildBatchSettingMap (List<FS_Accounting_Batch_Settings__mdt> batchSettings ){
        Map <String, FS_Accounting_Batch_Settings__mdt> batchSettingsByStrings = new Map<String, FS_Accounting_Batch_Settings__mdt>();
        for (FS_Accounting_Batch_Settings__mdt setting : batchSettings) {
            List<String> result = getBatchKeys(setting);
            if (!result.isEmpty()) {
                for (String bgIdProfileIdPaymentTypePaymentGatewayAsKey : result) {
                    batchSettingsByStrings.put(bgIdProfileIdPaymentTypePaymentGatewayAsKey.trim(), setting);
                }
            }
        }
        return batchSettingsByStrings;
    }

    private static void receiptsRecords(Map<Id, OrderApi__Batch__c> batchesMap,List<OrderApi__Receipt__c> receiptsToBeProcessed){
        for (OrderApi__Receipt__c receipt : receiptsToBeProcessed) {
            OrderApi__Batch__c batch = batchesMap.get(receipt.OrderApi__Business_Group__c);
            if (batch != null) {
                receipt.OrderApi__Batch__c = batch.Id;
            }
        }
    }
    // This method it assumes that there is only one BG defined in the list of settings

    //Get BatchNames based on current time and cutoff time
    public static Boolean getBatchNamesMap(List<FS_Accounting_Batch_Settings__mdt> accBatchSettings, Map<Id, String> batchNamesMap, Datetime gmtTimeIn) {
        Boolean booleanValue = false;

        if (gmtTimeIn == null) {
            gmtTimeIn = Datetime.now();
        }

        for (FS_Accounting_Batch_Settings__mdt setting : accBatchSettings) {
            Datetime gmtTime = gmtTimeIn;
            if (String.isNotBlank(setting.FS_Cutoff_Time__c) && String.isNotBlank(setting.FS_Timezone__c)) {

                String timeString = setting.FS_Cutoff_Time__c;
                String regex = '(\\d{1,2}):(\\d{1,2})';
                Pattern p = Pattern.compile(regex);
                Matcher m = p.matcher(timeString);

                if (m.matches()) {
                    Integer hours = Integer.valueOf(m.group(1)),
                            minutes = Integer.valueOf(m.group(2));
                    if (hours >= 0 && hours <= 23 && minutes >= 0 && minutes <= 59) {
                        TimeZone tz = TimeZone.getTimeZone(setting.FS_Timezone__c);
                        Integer timeZoneOffset = tz.getOffset(gmtTime) / -1000;

                        booleanValue = true; // true

                        Datetime cutOffTime = Datetime.newInstanceGmt(gmtTime.yearGmt(), gmtTime.monthGmt(), gmtTime.dayGmt(), hours, minutes, 00);
                        cutOffTime = cutOffTime.addSeconds(timeZoneOffset); //need to adjust the time to true GMT
                        setBatchNamesMap(setting,batchNamesMap,gmtTime,cutOffTime);

                    } else {
                        System.debug(System.LoggingLevel.ERROR, 'Invalid hours or minutes. Hours:' + hours + 'Minutes:' + minutes);
                    }
                }
            }
        }
        return booleanValue;
    }

    private static void setBatchNamesMap(FS_Accounting_Batch_Settings__mdt setting,Map<Id, String> batchNamesMap,Datetime gmtTime,Datetime cutOffTime){
        // check if we are after the cutoff time, increment if true.
        if (gmtTime >= cutOffTime) {
            gmtTime = gmtTime.addDays(1);
        }

        if (String.isNotBlank(setting.FS_Batch_Name_Format__c)) {
            String batchNameFormat = createBatchName(setting.FS_Batch_Name_Format__c, gmtTime);
            batchNamesMap.put(setting.FS_Business_Group_Id__c, batchNameFormat);
        }
    }

    public static String createBatchName(String batchName, Datetime localTime) {
        Integer currentDay = localTime.dayGmt();
        String currentDayStr = currentDay > 9 ? String.valueOf(localTime.dayGmt()) : '0' + String.valueOf(localTime.dayGmt());
        Integer currentMonth = localTime.monthGmt();
        String currentMonthStr = currentMonth > 9 ? String.valueOf(localTime.monthGmt()) : '0' + String.valueOf(localTime.monthGmt());
        String result = batchName.replace('MM', currentMonthStr).replace('DD', currentDayStr);
        if (result.contains('YYYY')) {
            result = result.replace('YYYY', String.valueOf(localTime.yearGmt()));
        } else {
            result = result.replace('YY', String.valueOf(localTime.yearGmt()).substring(2));
        }
        return result;
    }

}