@IsTest
private class SkilloraControllersTest {

    @IsTest
    static void testProjectDashboardTaskTeamAndApplicationControllers() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c s = SkilloraTestDataFactory.createSkill('Apex', 'Salesforce');
        Developer__c dev1 = SkilloraTestDataFactory.createDeveloper(
            'Controller Dev 1', 'cdev1@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.8
        );
        Developer__c dev2 = SkilloraTestDataFactory.createDeveloper(
            'Controller Dev 2', 'cdev2@skillora-test.com', 'Active', 'Available', 'Intermediate', 2, 4.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev1.Id, s.Id, 'Advanced', 4, true);

        // Project Controller assertions (outside Test.startTest to avoid combining setup + all controller calls in one SOQL budget)
        Id projId = SkilloraProjectController.createProject(
            'Controller Project', 'Desc', 'Salesforce', 1, Date.today(), Date.today().addDays(30), 5000, 'High'
        );
        SkilloraTestDataFactory.addProjectSkill(projId, s.Id, 'Intermediate', 1, 100);
        System.assert(SkilloraProjectController.getProjects().size() >= 1);
        System.assertEquals('Controller Project', SkilloraProjectController.getProject(projId).name);
        System.assertEquals(1, SkilloraProjectController.getProjectSkills(projId).size());
        SkilloraProjectController.updateProject(projId, 'Open', 'Critical');

        Test.startTest();
        // Application Controller
        Id appId = SkilloraApplicationController.applyToProject(projId, dev1.Id, null, 'Ready to build');
        System.assertNotEquals(null, appId);
        System.assertEquals(1, SkilloraApplicationController.getProjectApplications(projId).size());
        System.assertEquals(1, SkilloraApplicationController.getDeveloperApplications(dev1.Id).size());
        SkilloraApplicationController.updateStatus(appId, 'Shortlisted');

        // Team Controller
        SkilloraTeamController.TeamInfo teamInfo = SkilloraTeamController.getProjectTeam(projId);
        System.assertNotEquals(null, teamInfo);
        System.assertEquals(1, teamInfo.members.size());

        // Attempting to exceed capacity via Team Controller should throw
        Boolean capacityErr = false;
        try {
            SkilloraTeamController.addMember(teamInfo.id, dev2.Id, 'Developer');
        } catch (AuraHandledException ex) {
            capacityErr = true;
        }
        System.assertEquals(true, capacityErr, 'Team Controller must enforce project capacity.');

        // Remove member restores dev1 availability
        SkilloraTeamController.removeMember(teamInfo.members[0].id);

        // Add member back through SkilloraTeamController
        Id newMemberId = SkilloraTeamController.addMember(teamInfo.id, dev2.Id, 'Developer');
        System.assertNotEquals(null, newMemberId);

        // Duplicate member check
        Boolean dupMemberErr = false;
        try {
            SkilloraTeamController.addMember(teamInfo.id, dev2.Id, 'Backend Developer');
        } catch (AuraHandledException ex) {
            dupMemberErr = true;
        }
        System.assertEquals(true, dupMemberErr, 'Duplicate team member must fail.');

        // Create team on a project without one
        Project__c blankProj = SkilloraTestDataFactory.createProject(
            'Teamless Project', 'Draft', 2, Date.today(), Date.today().addDays(10), 'Cloud'
        );
        Id createdTeamId = SkilloraTeamController.createTeam(blankProj.Id, 'Cloud Squad', dev1.Id);
        System.assertNotEquals(null, createdTeamId);

        // Direct availability helper coverage
        SkilloraAvailabilityService.getDevelopersWithOngoingProjects(new Set<Id>{ dev2.Id });
        SkilloraAvailabilityService.getDevelopersWithOngoingProjects(new Set<Id>{ dev2.Id }, projId);

        // Task Controller
        Id taskId = SkilloraTaskController.createTask(
            projId, 'Build Triggers', dev1.Id, 'Write bulkified triggers', 'High', Date.today(), Date.today().addDays(5)
        );
        System.assertEquals(1, SkilloraTaskController.getProjectTasks(projId).size());
        SkilloraTaskController.updateTask(taskId, 'In Progress', 50);
        SkilloraTaskController.updateTask(taskId, null, 100);
        Project_Task__c doneTask = [SELECT Status__c, Completion__c FROM Project_Task__c WHERE Id = :taskId];
        System.assertEquals('Completed', doneTask.Status__c);
        Test.stopTest();
    }

    @IsTest
    static void testInvalidInputsAndValidationRules() {
        Boolean projNameErr = false;
        try {
            SkilloraProjectController.createProject('', 'd', 'Cloud', 2, Date.today(), Date.today().addDays(5), 100, 'Low');
        } catch (AuraHandledException ex) {
            projNameErr = true;
        }
        System.assertEquals(true, projNameErr);

        Boolean appStatusErr = false;
        try {
            SkilloraApplicationController.updateStatus(null, 'Invalid');
        } catch (AuraHandledException ex) {
            appStatusErr = true;
        }
        System.assertEquals(true, appStatusErr);

        Boolean deadlineErr = false;
        try {
            SkilloraTestDataFactory.createProject(
                'Bad Dates', 'Draft', 2, Date.today().addDays(10), Date.today(), 'Cloud'
            );
        } catch (DmlException ex) {
            deadlineErr = true;
        }
        System.assertEquals(true, deadlineErr, 'Deadline earlier than Start Date must fail validation.');

        Boolean teamSizeErr = false;
        try {
            SkilloraTestDataFactory.createProject(
                'Bad Team Size', 'Draft', 0, Date.today(), Date.today().addDays(5), 'Cloud'
            );
        } catch (DmlException ex) {
            teamSizeErr = true;
        }
        System.assertEquals(true, teamSizeErr, 'Team Size < 1 must fail validation.');
    }

    @IsTest
    static void testTeamMemberAndTaskManagementMethods() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Task Team Dev', 'taskteam@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.8
        );
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Workspace Integration Project', 'Open', 2, Date.today(), Date.today().addDays(20), 'Salesforce'
        );

        Id teamId = SkilloraTeamController.createTeam(proj.Id, 'Integration Squad', dev.Id);
        Id memberId = SkilloraTeamController.addMember(teamId, dev.Id, 'Team Lead');

        Test.startTest();
        // Teams & Team Members directory methods
        List<SkilloraTeamController.TeamInfo> allTeams = SkilloraTeamController.getAllTeams();
        System.assert(allTeams.size() >= 1, 'getAllTeams should return created team.');
        SkilloraTeamController.TeamInfo matchedTeam;
        for (SkilloraTeamController.TeamInfo ti : allTeams) {
            if (ti.id == teamId) {
                matchedTeam = ti;
            }
        }
        System.assertNotEquals(null, matchedTeam);
        System.assertEquals('Workspace Integration Project', matchedTeam.projectName);
        System.assertEquals(1, matchedTeam.activeMemberCount);

        SkilloraTeamController.updateTeamStatus(teamId, 'Active');
        System.assertEquals('Active', [SELECT Status__c FROM Team__c WHERE Id = :teamId].Status__c);

        List<SkilloraTeamController.MemberInfo> allMembers = SkilloraTeamController.getAllTeamMembers();
        SkilloraTeamController.MemberInfo matchedMember;
        for (SkilloraTeamController.MemberInfo mi : allMembers) {
            if (mi.id == memberId) {
                matchedMember = mi;
            }
        }
        System.assertNotEquals(null, matchedMember);
        System.assertEquals('taskteam@skillora-test.com', matchedMember.developerEmail);
        System.assertEquals('Integration Squad', matchedMember.teamName);
        System.assertEquals('Workspace Integration Project', matchedMember.projectName);

        System.assert(SkilloraTeamController.getActiveDevelopers().size() >= 1);

        // Task CRUD: create, getAllTasks, editTask, deleteTask
        Id taskId = SkilloraTaskController.createTask(
            proj.Id, 'Initial Task', dev.Id, 'Desc', 'Medium', Date.today(), Date.today().addDays(5)
        );
        System.assert(SkilloraTaskController.getAllTasks().size() >= 1);

        SkilloraTaskController.editTask(
            taskId, 'Updated Task', dev.Id, 'High', 'In Progress', Date.today(), Date.today().addDays(7), 75
        );
        Project_Task__c updatedTask = [SELECT Name, Priority__c, Status__c, Completion__c FROM Project_Task__c WHERE Id = :taskId];
        System.assertEquals('Updated Task', updatedTask.Name);
        System.assertEquals('High', updatedTask.Priority__c);
        System.assertEquals('In Progress', updatedTask.Status__c);
        System.assertEquals(75, updatedTask.Completion__c);

        SkilloraTaskController.deleteTask(taskId);
        System.assertEquals(0, [SELECT COUNT() FROM Project_Task__c WHERE Id = :taskId]);
        Test.stopTest();
    }

    @IsTest
    static void testDashboardAggregatesAndCharts() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c s = SkilloraTestDataFactory.createSkill('Apex Charts', 'Salesforce');
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Dash Dev', 'dashdev@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.9
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev.Id, s.Id, 'Advanced', 4, true);

        Project__c proj = SkilloraTestDataFactory.createProject(
            'Dash Project', 'Open', 2, Date.today(), Date.today().addDays(20), 'Salesforce'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, s.Id, 'Intermediate', 1, 100);
        SkilloraApplicationController.applyToProject(proj.Id, dev.Id, null, 'Applying for dashboard test');

        Test.startTest();
        SkilloraDashboardController.DashboardData dash = SkilloraDashboardController.getDashboardData();
        System.assert(dash.projectCount >= 1);
        System.assert(dash.developerCount >= 1);
        System.assert(dash.applicationCount >= 1);
        System.assert(dash.topSkills.size() >= 1);
        System.assert(dash.recentApplications.size() >= 1);
        System.assert(dash.teamAllocations.size() >= 1);
        System.assert(dash.projectStatusBreakdown.size() >= 1);
        System.assert(dash.applicationStatusBreakdown.size() >= 1);
        System.assert(dash.developerAvailabilityBreakdown.size() >= 1);
        System.assertEquals(6, dash.monthlyProjectTrend.size());
        System.assert(dash.skillsDistribution.size() >= 1);
        System.assert(dash.recentActivities.size() >= 1);
        Test.stopTest();
    }
}
