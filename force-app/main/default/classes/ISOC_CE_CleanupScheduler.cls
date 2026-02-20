global class ISOC_CE_CleanupScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        ISOC_CE_CleanupBatch batch = new ISOC_CE_CleanupBatch();
        Database.executeBatch(batch, 200); // Adjust batch size if needed
    }
}