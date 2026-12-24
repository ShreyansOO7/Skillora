@IsTest
private class SkilloraAllocationTest {

    @IsTest
    static void testFCFSPriorityCapacityAndTeamCreation() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c javaSkill = SkilloraTestDataFactory.createSkill('Java', 'Programming');
        Project__c proj = SkilloraTestDataFactory.createProject(
            'FCFS Portal', 'Open', 2, Date.today(), Date.today().addDays(20), 'Web Development'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, javaSkill.Id, 'Intermediate', 2, 100);

        Developer__c dev1 = SkilloraTestDataFactory.createDeveloper(
            'First Dev', 'first@skillora-test.com', 'Active', 'Available', 'Intermediate', 2, 3.5
        );
        Developer__c dev2 = SkilloraTestDataFactory.createDeveloper(
            'Second Dev', 'second@skillora-test.com', 'Active', 'Available', 'Intermediate', 2, 3.8
        );
        Developer__c dev3 = SkilloraTestDataFactory.createDeveloper(
            'Third Expert Dev', 'third@skillora-test.com', 'Active', 'Available', 'Expert', 6, 5.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev1.Id, javaSkill.Id, 'Intermediate', 2, false);
        SkilloraTestDataFactory.addDeveloperSkill(dev2.Id, javaSkill.Id, 'Intermediate', 2, false);
        SkilloraTestDataFactory.addDeveloperSkill(dev3.Id, javaSkill.Id, 'Expert', 6, true);

        Datetime baseTs = System.now().addMinutes(-10);
        // Submit in intentionally scrambled list order to prove FCFS sorts by Submission_Timestamp__c
        Application__c app3 = new Application__c(
            Project__c = proj.Id, Developer__c = dev3.Id, Submission_Timestamp__c = baseTs.addMinutes(3)
        );
        Application__c app1 = new Application__c(
            Project__c = proj.Id, Developer__c = dev1.Id, Submission_Timestamp__c = baseTs.addMinutes(1)
        );
        Application__c app2 = new Application__c(
            Project__c = proj.Id, Developer__c = dev2.Id, Submission_Timestamp__c = baseTs.addMinutes(2)
        );

        Test.startTest();
        insert new List<Application__c>{ app3, app1, app2 };
        Test.stopTest();

        Map<Id, Application__c> savedApps = new Map<Id, Application__c>([
            SELECT Id, Developer__c, Status__c, Rejection_Reason__c, Match_Score__c
            FROM Application__c
            WHERE Project__c = :proj.Id
        ]);

        System.assertEquals('Accepted', savedApps.get(app1.Id).Status__c, 'Earliest eligible app should be Accepted.');
        System.assertEquals('Accepted', savedApps.get(app2.Id).Status__c, 'Second eligible app fills capacity.');
        System.assertEquals('Rejected', savedApps.get(app3.Id).Status__c, 'Third app exceeds capacity and must be Rejected.');
        System.assert(savedApps.get(app3.Id).Rejection_Reason__c.contains('capacity'), 'Rejection reason should mention capacity.');

        // Project should now be Claimed
        Project__c updatedProj = [SELECT Status__c, Assigned_Developer__c FROM Project__c WHERE Id = :proj.Id];
        System.assertEquals('Claimed', updatedProj.Status__c, 'Project should become Claimed when full.');
        System.assertEquals(dev1.Id, updatedProj.Assigned_Developer__c, 'First accepted dev should be assigned.');

        // Team & Team Members auto-created with valid fields
        Team__c team = [SELECT Id, Name, Status__c, Team_Lead__c, Formation_Date__c FROM Team__c WHERE Project__c = :proj.Id];
        System.assertEquals('Active', team.Status__c, 'Full team should be Active.');
        System.assertEquals(dev1.Id, team.Team_Lead__c, 'First developer should be Team Lead.');
        System.assertEquals(Date.today(), team.Formation_Date__c);

        List<Team_Member__c> members = [
            SELECT Developer__c, Role__c, Status__c, Joined_Date__c, Match_Score__c
            FROM Team_Member__c
            WHERE Team__c = :team.Id
        ];
        System.assertEquals(2, members.size(), 'Team should never exceed project capacity of 2.');
        for (Team_Member__c tm : members) {
            System.assertEquals(Date.today(), tm.Joined_Date__c, 'Joined Date must be populated.');
            System.assertEquals('Active', tm.Status__c);
        }

        // Accepted developers must now be Unavailable
        Map<Id, Developer__c> devMap = new Map<Id, Developer__c>([
            SELECT Id, Availability__c FROM Developer__c WHERE Id IN :new Set<Id>{ dev1.Id, dev2.Id, dev3.Id }
        ]);
        System.assertEquals('Unavailable', devMap.get(dev1.Id).Availability__c);
        System.assertEquals('Unavailable', devMap.get(dev2.Id).Availability__c);
        System.assertEquals('Available', devMap.get(dev3.Id).Availability__c, 'Rejected dev stays Available.');
    }

    @IsTest
    static void testDuplicateApplicationAndTeamMemberPrevention() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Project__c proj = SkilloraTestDataFactory.createProject(
            'No Dup Project', 'Open', 3, Date.today(), Date.today().addDays(15), 'Web Development'
        );
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Dup Dev', 'dup@skillora-test.com', 'Active', 'Available', 'Intermediate', 3, 4.0
        );

        insert new Application__c(Project__c = proj.Id, Developer__c = dev.Id);

        Test.startTest();
        Boolean duplicateBlocked = false;
        try {
            insert new Application__c(Project__c = proj.Id, Developer__c = dev.Id);
        } catch (DmlException ex) {
            duplicateBlocked = ex.getMessage().contains('Duplicate application');
        }
        System.assertEquals(true, duplicateBlocked, 'Duplicate application must be blocked.');

        // Verify calling createTeamMembers twice does not create duplicate Team_Member__c
        Application__c app = [SELECT Id, Project__c, Developer__c, Match_Score__c FROM Application__c WHERE Project__c = :proj.Id LIMIT 1];
        SkilloraApplicationHandler.resetTestState();
        SkilloraApplicationHandler.createTeamMembers(new List<Application__c>{ app });
        Test.stopTest();

        Integer tmCount = [SELECT COUNT() FROM Team_Member__c WHERE Team__r.Project__c = :proj.Id AND Developer__c = :dev.Id];
        System.assertEquals(1, tmCount, 'Duplicate team member must be prevented.');
    }

    @IsTest
    static void testInactiveUnavailableOngoingAndSkillMismatchRejection() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c reqSkill = SkilloraTestDataFactory.createSkill('React', 'Frontend');
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Strict Eligibility Project', 'Open', 4, Date.today(), Date.today().addDays(30), 'Web Development'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, reqSkill.Id, 'Intermediate', 1, 100);

        Project__c ongoingProj = SkilloraTestDataFactory.createProject(
            'Ongoing Project', 'In Progress', 2, Date.today().addDays(-5), Date.today().addDays(25), 'Web Development'
        );

        Developer__c inactiveDev = SkilloraTestDataFactory.createDeveloper(
            'Inactive', 'inactive@skillora-test.com', 'Inactive', 'Available', 'Expert', 5, 4.5
        );
        Developer__c unavailDev = SkilloraTestDataFactory.createDeveloper(
            'Unavail', 'unavail@skillora-test.com', 'Active', 'Unavailable', 'Expert', 5, 4.5
        );
        Developer__c busyOnOtherProj = SkilloraTestDataFactory.createDeveloper(
            'Busy Other', 'busy@skillora-test.com', 'Active', 'Available', 'Expert', 5, 4.5
        );
        Developer__c noSkillDev = SkilloraTestDataFactory.createDeveloper(
            'No Skill', 'noskill@skillora-test.com', 'Active', 'Available', 'Expert', 5, 4.5
        );

        SkilloraTestDataFactory.addDeveloperSkill(inactiveDev.Id, reqSkill.Id, 'Expert', 5, true);
        SkilloraTestDataFactory.addDeveloperSkill(unavailDev.Id, reqSkill.Id, 'Expert', 5, true);
        SkilloraTestDataFactory.addDeveloperSkill(busyOnOtherProj.Id, reqSkill.Id, 'Expert', 5, true);

        Team__c ongoingTeam = new Team__c(Name = 'Ongoing Team', Project__c = ongoingProj.Id, Status__c = 'Active');
        insert ongoingTeam;
        insert new Team_Member__c(Team__c = ongoingTeam.Id, Developer__c = busyOnOtherProj.Id, Status__c = 'Active', Role__c = 'Team Lead', Joined_Date__c = Date.today());

        Application__c appInactive = new Application__c(Project__c = proj.Id, Developer__c = inactiveDev.Id);
        Application__c appUnavail = new Application__c(Project__c = proj.Id, Developer__c = unavailDev.Id);
        Application__c appOngoing = new Application__c(Project__c = proj.Id, Developer__c = busyOnOtherProj.Id);
        Application__c appNoSkill = new Application__c(Project__c = proj.Id, Developer__c = noSkillDev.Id);

        Test.startTest();
        insert new List<Application__c>{ appInactive, appUnavail, appOngoing, appNoSkill };
        Test.stopTest();

        Map<Id, Application__c> saved = new Map<Id, Application__c>([
            SELECT Id, Status__c, Rejection_Reason__c FROM Application__c WHERE Project__c = :proj.Id
        ]);

        System.assertEquals('Rejected', saved.get(appInactive.Id).Status__c);
        System.assert(saved.get(appInactive.Id).Rejection_Reason__c.contains('Active'));

        System.assertEquals('Rejected', saved.get(appUnavail.Id).Status__c);
        System.assert(saved.get(appUnavail.Id).Rejection_Reason__c.contains('Available'));

        System.assertEquals('Rejected', saved.get(appOngoing.Id).Status__c);
        System.assert(saved.get(appOngoing.Id).Rejection_Reason__c.contains('ongoing'));

        System.assertEquals('Rejected', saved.get(appNoSkill.Id).Status__c);
        System.assert(saved.get(appNoSkill.Id).Rejection_Reason__c.contains('required skills'));
    }

    @IsTest
    static void testSimultaneousSameDeveloperTwoProjectsOnlyAcceptsOne() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Project__c p1 = SkilloraTestDataFactory.createProject(
            'Alpha Project', 'Open', 2, Date.today(), Date.today().addDays(20), 'Cloud'
        );
        Project__c p2 = SkilloraTestDataFactory.createProject(
            'Beta Project', 'Open', 2, Date.today(), Date.today().addDays(20), 'Cloud'
        );
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Single Dev', 'single@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.6
        );

        Datetime ts = System.now();
        Application__c a1 = new Application__c(Project__c = p1.Id, Developer__c = dev.Id, Submission_Timestamp__c = ts);
        Application__c a2 = new Application__c(Project__c = p2.Id, Developer__c = dev.Id, Submission_Timestamp__c = ts.addSeconds(1));

        Test.startTest();
        insert new List<Application__c>{ a1, a2 };
        Test.stopTest();

        Map<Id, Application__c> saved = new Map<Id, Application__c>([
            SELECT Id, Status__c FROM Application__c WHERE Id IN :new Set<Id>{ a1.Id, a2.Id }
        ]);
        System.assertEquals('Accepted', saved.get(a1.Id).Status__c, 'First project claim accepted.');
        System.assertEquals('Rejected', saved.get(a2.Id).Status__c, 'Second simultaneous project claim rejected.');
    }

    @IsTest
    static void testBulkCapacityProtectionOnSameProject() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Project__c proj = SkilloraTestDataFactory.createProject(
            'Bulk Stress Project', 'Open', 3, Date.today(), Date.today().addDays(30), 'Salesforce'
        );
        List<Developer__c> devs = new List<Developer__c>();
        for (Integer i = 1; i <= 10; i++) {
            devs.add(new Developer__c(
                Name = 'Bulk Dev ' + i,
                Email__c = 'bulkdev' + i + '@skillora-test.com',
                Profile_Status__c = 'Active',
                Availability__c = 'Available',
                Experience_Level__c = 'Intermediate',
                Years_of_Experience__c = 3
            ));
        }
        insert devs;

        List<Application__c> apps = new List<Application__c>();
        Datetime ts = System.now().addMinutes(-20);
        for (Integer i = 0; i < devs.size(); i++) {
            apps.add(new Application__c(
                Project__c = proj.Id,
                Developer__c = devs[i].Id,
                Submission_Timestamp__c = ts.addMinutes(i)
            ));
        }

        Test.startTest();
        insert apps;
        Test.stopTest();

        Integer accepted = [SELECT COUNT() FROM Application__c WHERE Project__c = :proj.Id AND Status__c = 'Accepted'];
        Integer rejected = [SELECT COUNT() FROM Application__c WHERE Project__c = :proj.Id AND Status__c = 'Rejected'];
        Integer members = [SELECT COUNT() FROM Team_Member__c WHERE Team__r.Project__c = :proj.Id];

        System.assertEquals(3, accepted, 'Strictly 3 applications should be accepted.');
        System.assertEquals(7, rejected, 'Remaining 7 applications should be rejected.');
        System.assertEquals(3, members, 'Strictly 3 team members should exist.');
    }
}
