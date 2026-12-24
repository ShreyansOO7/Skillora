@IsTest
private class SkilloraAvailabilitySchedulerTest {

    @IsTest
    static void testDeadlineRestorationAndMultipleOngoingProjects() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        // Expired project (deadline in the past)
        Project__c expiredProj = SkilloraTestDataFactory.createProject(
            'Expired Project', 'In Progress', 2, Date.today().addDays(-30), Date.today().addDays(-1), 'Web Development'
        );
        // Active ongoing project (deadline in the future)
        Project__c ongoingProj = SkilloraTestDataFactory.createProject(
            'Active Project', 'In Progress', 2, Date.today().addDays(-5), Date.today().addDays(20), 'Cloud'
        );

        // Dev 1: only on expired project -> should be restored to Available
        Developer__c devRestored = SkilloraTestDataFactory.createDeveloper(
            'Dev Restored', 'restored@skillora-test.com', 'Active', 'Unavailable', 'Intermediate', 3, 4.0
        );
        // Dev 2: on BOTH expired and ongoing project -> MUST stay Unavailable
        Developer__c devStillBusy = SkilloraTestDataFactory.createDeveloper(
            'Dev Busy', 'stillbusy@skillora-test.com', 'Active', 'Unavailable', 'Advanced', 5, 4.5
        );
        // Dev 3: Inactive -> MUST NOT be reactivated
        Developer__c devInactive = SkilloraTestDataFactory.createDeveloper(
            'Dev Inactive', 'inactive@skillora-test.com', 'Inactive', 'Unavailable', 'Intermediate', 2, 3.0
        );

        Team__c tExpired = new Team__c(Name = 'Expired Team', Project__c = expiredProj.Id, Status__c = 'Active');
        Team__c tOngoing = new Team__c(Name = 'Ongoing Team', Project__c = ongoingProj.Id, Status__c = 'Active');
        insert new List<Team__c>{ tExpired, tOngoing };

        insert new List<Team_Member__c>{
            new Team_Member__c(Team__c = tExpired.Id, Developer__c = devRestored.Id, Status__c = 'Active', Role__c = 'Team Lead', Joined_Date__c = Date.today().addDays(-30)),
            new Team_Member__c(Team__c = tExpired.Id, Developer__c = devStillBusy.Id, Status__c = 'Active', Role__c = 'Backend Developer', Joined_Date__c = Date.today().addDays(-30)),
            new Team_Member__c(Team__c = tOngoing.Id, Developer__c = devStillBusy.Id, Status__c = 'Active', Role__c = 'Team Lead', Joined_Date__c = Date.today().addDays(-5))
        };

        Test.startTest();
        Database.executeBatch(new SkilloraAvailabilityBatch(), 200);
        Test.stopTest();

        Map<Id, Developer__c> devs = new Map<Id, Developer__c>([
            SELECT Id, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Id IN :new Set<Id>{ devRestored.Id, devStillBusy.Id, devInactive.Id }
        ]);

        System.assertEquals('Available', devs.get(devRestored.Id).Availability__c, 'Dev with only expired projects should become Available.');
        System.assertEquals('Unavailable', devs.get(devStillBusy.Id).Availability__c, 'Dev with another ongoing project MUST stay Unavailable.');
        System.assertEquals('Unavailable', devs.get(devInactive.Id).Availability__c, 'Inactive dev MUST NOT be reactivated.');
    }

    @IsTest
    static void testSchedulerSchedulesAndRuns() {
        Test.startTest();
        String jobId = SkilloraAvailabilityScheduler.scheduleDaily();
        String sameJobId = SkilloraAvailabilityScheduler.scheduleDaily();
        new SkilloraAvailabilityScheduler().execute(null);
        Test.stopTest();

        System.assertEquals(jobId, sameJobId, 'Scheduling twice should return existing job ID.');
        CronTrigger ct = [SELECT Id, State, CronExpression FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals('0 30 0 * * ?', ct.CronExpression);
    }

    @IsTest
    static void testProjectCompletionRefreshesAvailabilityAndNotifies() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Project__c proj = SkilloraTestDataFactory.createProject(
            'Completion Test Proj', 'Open', 1, Date.today(), Date.today().addDays(10), 'Salesforce'
        );
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Complete Dev', 'complete@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.7
        );
        insert new Application__c(Project__c = proj.Id, Developer__c = dev.Id);

        Developer__c afterAssign = [SELECT Availability__c FROM Developer__c WHERE Id = :dev.Id];
        System.assertEquals('Unavailable', afterAssign.Availability__c, 'Dev should be Unavailable after assignment.');

        Test.startTest();
        proj.Status__c = 'Completed';
        update proj;
        Test.stopTest();

        Developer__c afterComplete = [SELECT Availability__c FROM Developer__c WHERE Id = :dev.Id];
        System.assertEquals('Available', afterComplete.Availability__c, 'Dev should return to Available when sole project completes.');

        Integer completionLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c IN ('Project Completed', 'Admin - Project Completed')
        ];
        System.assert(completionLogs >= 2, 'Should log project completion emails to developer and admin.');
    }
}
