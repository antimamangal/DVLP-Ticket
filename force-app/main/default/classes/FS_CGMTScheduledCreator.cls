/**
 * Created by Jason Cookman on 5/1/22.
 */

@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.ApexCRUDViolation, PMD.AvoidGlobalModifier')
global without sharing class FS_CGMTScheduledCreator implements System.Schedulable, Database.Batchable<SObject> {

    private static final String TERMS_TO_PROCESS_FROM_AND_WHERE_QUERY = ' FROM OrderApi__Renewal__c ' +
            'WHERE FS_Retry_Creating_CGMT__c != NULL ' +
            'AND FS_Retry_Creating_CGMT__c < 3';

    private static final String JOB_PREFIX = 'FS_CGMTScheduledCreator-';
    private static final String JOB_PREFIX_LIKE = JOB_PREFIX + '%';
    private static final String STATUS_QUEUED = 'Queued';
    private static final String STATUS_COMPLETED = 'Completed';
    private static final String STATUS_ABORTED = 'Aborted';
    private static final String DONT_SCHEDULE_JOB = 'Dont Schedule';
    private static final Decimal BATCH_SIZE = FS_Constants__mdt.getInstance('FS_CGMTScheduledCreatorBatchSize')?.FS_Integer_Value__c;

    public FS_CGMTScheduledCreator() {

    }

    private static String getJobName() {
        List<AsyncApexJob> jobs = [SELECT Id, CronTrigger.NextFireTime, CronTrigger.CronJobDetail.Name, Status
            FROM AsyncApexJob
            WHERE CronTrigger.CronJobDetail.Name LIKE :JOB_PREFIX_LIKE
            AND Status != :STATUS_COMPLETED
            AND Status != :STATUS_ABORTED
            AND CronTrigger.NextFireTime != NULL
            ORDER BY CreatedDate DESC LIMIT 1];

        if (jobs.size() > 0) {
            AsyncApexJob job = jobs[0];
            if (job.Status == STATUS_QUEUED && job.CronTrigger.NextFireTime.addSeconds(-10) < System.now()) {
                String regex = JOB_PREFIX + '(\\d+)';
                Pattern myPattern = Pattern.compile(regex);
                Matcher myMatcher = myPattern.matcher(job.CronTrigger.CronJobDetail.Name);


                if(myMatcher.matches()) {
                    Integer currentNumber = Integer.valueOf(myMatcher.group(1));
                    return JOB_PREFIX + (currentNumber + 1);
                }
            } else {
                return DONT_SCHEDULE_JOB;
            }
        }

        return JOB_PREFIX + '1';
    }

    private static void clearCompletedJobs() {
        for (AsyncApexJob completedJob : [SELECT Id , CronTriggerId
            FROM AsyncApexJob WHERE CronTrigger.NextFireTime = NULL
            AND CronTrigger.CronJobDetail.Name LIKE :JOB_PREFIX_LIKE]) {
            System.abortJob(completedJob.CronTriggerId);
        }
    }

    private static void clearOtherPendingJobs(Id cronTriggerId) {
        for(AsyncApexJob otherJob : [SELECT Id, CronTrigger.NextFireTime, CronTrigger.CronJobDetail.Name, Status
                FROM AsyncApexJob
                WHERE CronTrigger.CronJobDetail.Name LIKE :JOB_PREFIX_LIKE
                AND CronTriggerId != :cronTriggerId]) {
            System.abortJob(otherJob.CronTriggerId);
        }
    }

    public static void scheduledRetryJob() {
        clearCompletedJobs();

        Datetime in1Min = System.now().addMinutes(1);
        String oneMinFromNow = in1Min.second()
                + ' ' + in1Min.minute()
                + ' ' + in1Min.hour()
                + ' ' + in1Min.day()
                + ' ' + in1Min.month()
                + ' ? ' + in1Min.year();

        String jobName = getJobName();
        if (jobName != DONT_SCHEDULE_JOB) {
            System.schedule(jobName, oneMinFromNow, new FS_CGMTScheduledCreator());
        }
    }

    global void execute(SchedulableContext sc) {
        Integer batchSize = BATCH_SIZE == null ? 200 : Integer.valueOf(BATCH_SIZE);
        Database.executeBatch(this, batchSize);
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        clearOtherPendingJobs(bc.getJobId()); // prevent 2 jobs from running at the same time

        String allTermFields = '';

        Map<String, SObjectField> solField = OrderApi__Renewal__c.SObjectType.getDescribe().fields.getMap();
        for(SObjectField currField : solField.values()) {
            allTermFields += currField.getDescribe().getName() + ',';
        }

        allTermFields = allTermFields.removeEnd(',');

        String query = 'SELECT ' + allTermFields + TERMS_TO_PROCESS_FROM_AND_WHERE_QUERY;
        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<Object> scope) {
        FS_TermRoutingRule.createCommunityGroupTermsIfNeeded((List<OrderApi__Renewal__c>) scope, true);
    }

    global void finish(Database.BatchableContext bc) {
    }


}