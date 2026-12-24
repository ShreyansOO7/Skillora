@IsTest
private class SkilloraDeveloperPortalTest {

    @IsTest
    static void testPortalDataProfileEditAndTaskProgress() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c s = SkilloraTestDataFactory.createSkill('LWC', 'Salesforce');
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Portal Dev', 'portaldev@skillora-test.com', 'Active', 'Available', 'Intermediate', 3, 4.5
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev.Id, s.Id, 'Advanced', 3, true);

        Project__c proj = SkilloraTestDataFactory.createProject(
            'Portal SaaS Build', 'Open', 2, Date.today(), Date.today().addDays(25), 'Salesforce'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, s.Id, 'Intermediate', 1, 100);

        Id appId = SkilloraApplicationController.applyToProject(proj.Id, dev.Id, null, 'Excited to contribute');
        System.assertNotEquals(null, appId);

        Id taskId = SkilloraTaskController.createTask(
            proj.Id, 'Design Portal Shell', dev.Id, 'Build sidebar', 'High', Date.today(), Date.today().addDays(5)
        );

        insert new Email_Log__c(
            Email_Type__c = 'Welcome',
            Recipient__c = 'portaldev@skillora-test.com',
            Subject__c = 'Welcome to Skillora',
            Status__c = 'Sent',
            Sent_At__c = System.now()
        );

        Test.startTest();
        SkilloraDeveloperPortalController.UserAccessContext ctx = SkilloraDeveloperPortalController.getCurrentUserAccess();
        System.assertEquals(true, ctx.isAdmin);

        SkilloraDeveloperPortalController.PortalData portal = SkilloraDeveloperPortalController.getDeveloperPortalData(dev.Id);
        System.assertEquals(true, portal.hasProfile);
        System.assert(portal.profileCompletionPercent > 50, 'Completion percentage should reflect populated fields.');
        System.assertEquals(1, portal.skills.size());
        System.assertEquals(1, portal.applications.size());
        System.assertEquals(1, portal.tasks.size());
        System.assert(portal.notifications.size() >= 1, 'Expected at least 1 email notification log for portal developer.');

        SkilloraDeveloperPortalController.updateDeveloperProfile(
            dev.Id, '9876543210', 'Senior Salesforce Engineer', 'Advanced', 5, 'Available',
            'https://github.com/test', 'https://linkedin.com/in/test', 'https://test.dev'
        );
        Developer__c updated = [SELECT Bio__c, Years_of_Experience__c, GitHub_URL__c FROM Developer__c WHERE Id = :dev.Id];
        System.assertEquals('Senior Salesforce Engineer', updated.Bio__c);
        System.assertEquals(5, updated.Years_of_Experience__c);

        SkilloraDeveloperPortalController.PortalData afterEdit = SkilloraDeveloperPortalController.getDeveloperPortalData(dev.Id);
        System.assertEquals(100, afterEdit.profileCompletionPercent, 'All 7 checklist items should now be complete.');

        SkilloraDeveloperPortalController.updateDeveloperTaskProgress(taskId, 'Completed', 100);
        System.assertEquals('Completed', [SELECT Status__c FROM Project_Task__c WHERE Id = :taskId].Status__c);

        // Also cover new dashboard directory and settings endpoints
        System.assert(SkilloraDashboardController.getDirectoryDevelopers().size() >= 1);
        System.assert(SkilloraDashboardController.getDirectoryProjectSkills().size() >= 1);
        System.assert(SkilloraDashboardController.getDirectoryApplications().size() >= 1);
        System.assert(SkilloraDashboardController.getDirectoryEmailLogs().size() >= 1);
        System.assertNotEquals(null, SkilloraDashboardController.getSettingsSnapshot());
        SkilloraDashboardController.DashboardData dash = SkilloraDashboardController.getDashboardData();
        System.assert(dash.monthlyProjectTrend.size() == 6);
        System.assert(dash.skillsDistribution.size() >= 1);
        System.assert(dash.recentActivities.size() >= 1);
        Test.stopTest();
    }

    @IsTest
    static void testNonAdminDeveloperRestriction() {
        Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Restricted',
            LastName = 'Dev',
            Email = 'restricted.dev@skillora-test.com',
            Username = 'restricted.dev.' + System.currentTimeMillis() + '@skillora-test.com',
            Alias = 'rdev',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = stdProfile.Id
        );
        insert u;

        Developer__c otherDev = SkilloraTestDataFactory.createDeveloper(
            'Other Dev', 'other.dev@skillora-test.com', 'Active', 'Available', 'Expert', 6, 5.0
        );

        System.runAs(u) {
            Boolean blocked = false;
            try {
                SkilloraDeveloperPortalController.getDeveloperPortalData(otherDev.Id);
            } catch (AuraHandledException ex) {
                blocked = true;
            }
            System.assertEquals(true, blocked, 'Non-admin user must not access another developer portal.');

            SkilloraAiAssistantController.AiResponse secResp =
                SkilloraAiAssistantController.askAssistant('list all developer emails', 'portal', null);
            System.assertEquals('Security Policy', secResp.topic);
        }
    }
}
