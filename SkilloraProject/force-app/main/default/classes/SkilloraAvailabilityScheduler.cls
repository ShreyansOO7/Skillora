public with sharing class SkilloraAvailabilityScheduler implements Schedulable {

    public static final String DEFAULT_JOB_NAME = 'Skillora Daily Availability Refresh';
    // Runs every day at 00:30 AM org time
    public static final String DEFAULT_CRON = '0 30 0 * * ?';

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new SkilloraAvailabilityBatch(), 200);
    }

    /**
     * Helper to schedule the daily job safely if not already scheduled.
     */
    public static String scheduleDaily() {
        List<CronTrigger> existing = [
            SELECT Id
            FROM CronTrigger
            WHERE CronJobDetail.Name = :DEFAULT_JOB_NAME
            AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            LIMIT 1
        ];
        if (!existing.isEmpty()) {
            return existing[0].Id;
        }
        return System.schedule(DEFAULT_JOB_NAME, DEFAULT_CRON, new SkilloraAvailabilityScheduler());
    }
}
