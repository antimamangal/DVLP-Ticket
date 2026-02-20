global class ISOC_CECleanupScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        ISOC_CECleanupBatch batch = new ISOC_CECleanupBatch();
        Database.executeBatch(batch, 200); // Adjust batch size if needed
    }
}