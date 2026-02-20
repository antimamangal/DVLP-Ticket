public inherited sharing class FS_DMLManager {

    @TestVisible
    private static String ERROR_EMAIL_RECIPIENTS = FS_Constants__mdt.getInstance('FS_Error_Email_Recipients').FS_Text_Value__c;

    public enum DMLType { DML_INSERT, DML_UPDATE }

    public static void performDML(List<SObject> sObjectList, FS_DMLManager.DMLType dmlType) {
        List<FS_DMLManager.DMLResult> dmlResultList = new List<FS_DMLManager.DMLResult>();

        switch on dmlType {
            when DML_INSERT {
                dmlResultList = createDMDmlResultList(Database.insert(sObjectList, false));
            }
            when DML_UPDATE {
                dmlResultList = createDMDmlResultList(Database.update(sObjectList, false));
            }
            when else {
                throw new UnsupportedOperationException();
            }
        }

        List<DMLResult> errorDMLResultList = getFailedDML(dmlResultList);
        if (!errorDMLResultList.isEmpty() && isEmailDeliverabilityEnabled()) {
            sendErrorEmail(errorDMLResultList);
        }
    }

    private class DMLResult {
        private final Boolean isSuccess;
        private final List<String> errorList;

        private DMLResult(Database.SaveResult saveResult) {
            this.isSuccess = saveResult.isSuccess();
            this.errorList = new List<String>();
            this.collectErrors(saveResult.getErrors());
        }

        private DMLResult(Database.DeleteResult deleteResult) {
            this.isSuccess = deleteResult.isSuccess();
            this.errorList = new List<String>();
            this.collectErrors(deleteResult.getErrors());
        }

        private void collectErrors(List<Database.Error> errorList) {
            for (Database.Error err : errorList) {
                this.errorList.add(err.getMessage());
            }
        }
    }

    private static List<DMLResult> createDMDmlResultList(List<Database.SaveResult> saveResultList) {
        List<DMLResult> dmlResultList = new List<DMLResult>();
        for (Database.SaveResult saveResult : saveResultList) {
            dmlResultList.add(new DMLResult(saveResult));
        }
        return dmlResultList;
    }

    private static List<DMLResult> getFailedDML(List<DMLResult> dmlResultList) {
        List<DMLResult> errorDMLResult = new List<FS_DMLManager.DMLResult>();
        for (DMLResult dmlResult : dmlResultList) {
            if (!dmlResult.isSuccess) {
                errorDMLResult.add(dmlResult);
            }
        }
        return errorDMLResult;
    }

    private static void sendErrorEmail(List<DMLResult> dmlResultList) {
        List<String> toAddresses = ERROR_EMAIL_RECIPIENTS.split(',');

        Messaging.reserveSingleEmailCapacity(1);

        Messaging.SingleEmailMessage errorMail = new Messaging.SingleEmailMessage();
        errorMail.setToAddresses(toAddresses);
        errorMail.setSenderDisplayName(Label.FS_DML_Error_Sender_Name);
        errorMail.setSubject(Label.FS_DML_Error);

        List<String> errorMessageList = new List<String>();
        for (DMLResult dmlResult : dmlResultList) {
            errorMessageList.add(String.join(dmlResult.errorList, '<br/>'));
        }

        errorMail.setHtmlBody(String.format(Label.FS_DML_Error_Message, new List<String> {
                String.join(errorMessageList, '<br/><br/>')
        }));
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { errorMail });
    }

    private static Boolean isEmailDeliverabilityEnabled() {
        Boolean emailDeliverabilityEnabled = true;
        try {
            Messaging.reserveSingleEmailCapacity(1);
            Messaging.reserveMassEmailCapacity(1);
        } catch (System.NoAccessException e) {
            emailDeliverabilityEnabled = false;
        }
        return emailDeliverabilityEnabled;
    }
}