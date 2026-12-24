@IsTest
private class SkilloraEmailNotificationTest {

    @IsTest
    static void testBulkEmailDeduplicationAndSkippedInvalidAddresses() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        SkilloraEmailNotification.EmailRequest validReq = new SkilloraEmailNotification.EmailRequest(
            'valid@skillora-test.com',
            SkilloraEmailNotification.TPL_DEV_WELCOME,
            'Developer Registration',
            null,
            new Map<String, String>{ 'DEVELOPER_NAME' => 'Tester', 'DEVELOPER_ID' => 'DEV-9999' }
        );
        validReq.fallbackSubject = 'Welcome {{DEVELOPER_NAME}}';
        validReq.fallbackBody = 'ID: {{DEVELOPER_ID}}';

        // Exact duplicate of validReq — must be deduplicated
        SkilloraEmailNotification.EmailRequest dupReq = new SkilloraEmailNotification.EmailRequest(
            'VALID@skillora-test.com',
            SkilloraEmailNotification.TPL_DEV_WELCOME,
            'Developer Registration',
            null,
            new Map<String, String>{ 'DEVELOPER_NAME' => 'Tester' }
        );

        // Blank & invalid emails — must be skipped and logged
        SkilloraEmailNotification.EmailRequest blankReq = new SkilloraEmailNotification.EmailRequest(
            '', null, 'Test Type', null, null
        );
        SkilloraEmailNotification.EmailRequest invalidReq = new SkilloraEmailNotification.EmailRequest(
            'not-an-email', null, 'Test Type', null, null
        );

        Test.startTest();
        SkilloraEmailNotification.sendBulk(new List<SkilloraEmailNotification.EmailRequest>{
            validReq, dupReq, blankReq, invalidReq
        });
        SkilloraEmailNotification.sendEmailToDeveloper('legacy@skillora-test.com', 'Legacy Project');
        SkilloraEmailNotification.sendEmailToDeveloper('', 'Ignored Project');
        Test.stopTest();

        Integer sentLogs = [SELECT COUNT() FROM Email_Log__c WHERE Status__c = 'Sent'];
        Integer skippedLogs = [SELECT COUNT() FROM Email_Log__c WHERE Status__c = 'Skipped'];

        System.assertEquals(2, sentLogs, 'Duplicate should be prevented; only valid + legacy emails sent.');
        System.assertEquals(2, skippedLogs, 'Blank and invalid addresses should be logged as Skipped.');
    }

    @IsTest
    static void testProjectOpenNotifiesOnlyEligibleMatchedDevelopers() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c skill = SkilloraTestDataFactory.createSkill('Node.js', 'Backend');
        Developer__c matchedDev = SkilloraTestDataFactory.createDeveloper(
            'Matched Dev', 'matched@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.5
        );
        SkilloraTestDataFactory.addDeveloperSkill(matchedDev.Id, skill.Id, 'Advanced', 4, true);

        Developer__c unmatchedDev = SkilloraTestDataFactory.createDeveloper(
            'Unmatched Dev', 'unmatched@skillora-test.com', 'Active', 'Available', 'Expert', 5, 5.0
        );

        Project__c proj = SkilloraTestDataFactory.createProject(
            'Node API Project', 'Draft', 2, Date.today(), Date.today().addDays(20), 'Web Development'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, skill.Id, 'Intermediate', 2, 100);

        Test.startTest();
        proj.Status__c = 'Open';
        update proj;
        Test.stopTest();

        List<Email_Log__c> projLogs = [
            SELECT Recipient__c, Email_Type__c
            FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        System.assertEquals(1, projLogs.size(), 'Only the matched eligible developer should receive notification.');
        System.assertEquals('matched@skillora-test.com', projLogs[0].Recipient__c);
        System.assertNotEquals('unmatched@skillora-test.com', projLogs[0].Recipient__c);

        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Recipient__c = :SkilloraEmailNotification.ADMIN_EMAIL
            AND Email_Type__c = 'Admin - Project Open'
        ];
        System.assertEquals(1, adminLogs, 'Admin should receive project opened notification.');
    }

    /**
     * Tests the real-world UI workflow where an Open Project is created FIRST
     * and Project_Skill__c records are added AFTERWARD.
     * Covers scenarios:
     * - Available developer with matching skills -> Email sent
     * - Multiple matching developers -> Each receives notification
     * - Duplicate notification prevention across separate transactions (via Email_Log__c)
     * - ProjectSkillTrigger update does not resend duplicate notifications
     * (Split from ineligible-developer checks to stay under Developer Edition's 15-email test cap.)
     */
    @IsTest
    static void testDelayedSkillInsertNotifiesMultipleEligibleWithoutDuplicates() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c sfCrm = SkilloraTestDataFactory.createSkill('Salesforce CRM', 'Salesforce');
        Skill__c apex = SkilloraTestDataFactory.createSkill('Apex', 'Salesforce');

        // Eligible matching dev 1
        Developer__c devEligible1 = SkilloraTestDataFactory.createDeveloper(
            'Eligible One', 'eligible1@skillora-test.com', 'Active', 'Available', 'Advanced', 3, 4.8
        );
        SkilloraTestDataFactory.addDeveloperSkill(devEligible1.Id, sfCrm.Id, 'Advanced', 3, true);

        // Eligible matching dev 2 (matches both sfCrm and apex — must only be emailed ONCE!)
        Developer__c devEligible2 = SkilloraTestDataFactory.createDeveloper(
            'Eligible Two', 'eligible2@skillora-test.com', 'Active', 'Available', 'Expert', 5, 4.9
        );
        SkilloraTestDataFactory.addDeveloperSkill(devEligible2.Id, sfCrm.Id, 'Expert', 5, true);
        SkilloraTestDataFactory.addDeveloperSkill(devEligible2.Id, apex.Id, 'Advanced', 4, false);

        // Eligible matching dev 3 (matches only apex — notified when 2nd skill is added)
        Developer__c devApexOnly = SkilloraTestDataFactory.createDeveloper(
            'Apex Only', 'apexonly@skillora-test.com', 'Active', 'Available', 'Intermediate', 3, 4.5
        );
        SkilloraTestDataFactory.addDeveloperSkill(devApexOnly.Id, apex.Id, 'Intermediate', 3, false);

        Test.startTest();
        // Step 1: Create Open project WITHOUT any Project_Skill__c yet (mirrors UI flow)
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Delayed Skill Project', 'Open', 3, Date.today(), Date.today().addDays(30), 'Salesforce'
        );

        // Verify zero dev notifications before required skills exist
        Integer preSkillDevLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        System.assertEquals(0, preSkillDevLogs, 'No developer notification expected before required skills exist.');

        // Simulate a NEW transaction (static sentKeys cleared) when user adds 1st skill
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addProjectSkill(proj.Id, sfCrm.Id, 'Advanced', 2, 60);

        // Simulate ANOTHER transaction when user adds 2nd skill (matches Eligible Two again + Apex Only)
        SkilloraEmailNotification.resetTestState();
        Project_Skill__c psApex = SkilloraTestDataFactory.addProjectSkill(proj.Id, apex.Id, 'Intermediate', 2, 40);

        // Simulate ANOTHER transaction when user updates a Project_Skill__c
        SkilloraEmailNotification.resetTestState();
        update new Project_Skill__c(Id = psApex.Id, Weight__c = 50);
        Test.stopTest();

        List<Email_Log__c> devLogs = [
            SELECT Recipient__c, Status__c, Error_Message__c
            FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
            ORDER BY Recipient__c ASC
        ];

        Set<String> recipients = new Set<String>();
        for (Email_Log__c logRec : devLogs) {
            System.assertEquals(
                'Sent',
                logRec.Status__c,
                'Expected Sent status for ' + logRec.Recipient__c + ' | Error: ' + logRec.Error_Message__c
            );
            recipients.add(logRec.Recipient__c);
        }

        // Exactly 3 eligible developers notified, each EXACTLY ONCE (no duplicates across transactions!)
        System.assertEquals(3, devLogs.size(), 'Each eligible matching developer must be notified exactly once.');
        System.assertEquals(true, recipients.contains('eligible1@skillora-test.com'), 'Eligible One should be notified.');
        System.assertEquals(true, recipients.contains('eligible2@skillora-test.com'), 'Eligible Two should be notified.');
        System.assertEquals(true, recipients.contains('apexonly@skillora-test.com'), 'Apex Only should be notified when Apex skill added.');

        // Admin must receive EXACTLY ONE Admin - Project Open notification across all transactions
        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Recipient__c = :SkilloraEmailNotification.ADMIN_EMAIL
            AND Email_Type__c = 'Admin - Project Open'
            AND Status__c = 'Sent'
        ];
        System.assertEquals(1, adminLogs, 'Admin should receive exactly one project opened notification across transactions.');
    }

    /**
     * Verifies ineligible developers never receive notifications when Project_Skill__c is added to an Open project:
     * - Available developer without matching skills -> No email
     * - Unavailable developer -> No email
     * - Inactive developer -> No email
     * - Developer assigned to another ongoing project -> No email
     */
    @IsTest
    static void testDelayedSkillInsertExcludesIneligibleDevelopers() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c sfCrm = SkilloraTestDataFactory.createSkill('Salesforce CRM', 'Salesforce');
        Skill__c python = SkilloraTestDataFactory.createSkill('Python', 'Programming');

        // Available developer without matching skills -> NO email
        Developer__c devNoMatch = SkilloraTestDataFactory.createDeveloper(
            'No Match', 'nomatch@skillora-test.com', 'Active', 'Available', 'Expert', 6, 5.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(devNoMatch.Id, python.Id, 'Expert', 6, true);

        // Unavailable developer with matching skill -> NO email
        Developer__c devUnavailable = SkilloraTestDataFactory.createDeveloper(
            'Unavailable Dev', 'unavailable@skillora-test.com', 'Active', 'Unavailable', 'Expert', 5, 4.7
        );
        SkilloraTestDataFactory.addDeveloperSkill(devUnavailable.Id, sfCrm.Id, 'Expert', 5, true);

        // Inactive developer with matching skill -> NO email
        Developer__c devInactive = SkilloraTestDataFactory.createDeveloper(
            'Inactive Dev', 'inactive@skillora-test.com', 'Inactive', 'Available', 'Expert', 6, 4.6
        );
        SkilloraTestDataFactory.addDeveloperSkill(devInactive.Id, sfCrm.Id, 'Expert', 6, true);

        // Active, Available developer assigned to another ongoing project -> NO email
        Developer__c devOngoing = SkilloraTestDataFactory.createDeveloper(
            'Busy Ongoing', 'ongoing@skillora-test.com', 'Active', 'Available', 'Expert', 5, 4.8
        );
        SkilloraTestDataFactory.addDeveloperSkill(devOngoing.Id, sfCrm.Id, 'Expert', 5, true);
        Project__c otherOngoing = SkilloraTestDataFactory.createProject(
            'Ongoing Other Project', 'In Progress', 2, Date.today().addDays(-5), Date.today().addDays(25), 'Salesforce'
        );
        Team__c ongoingTeam = new Team__c(
            Name = 'Ongoing Team',
            Project__c = otherOngoing.Id
        );
        insert ongoingTeam;
        insert new Team_Member__c(
            Team__c = ongoingTeam.Id,
            Developer__c = devOngoing.Id,
            Status__c = 'Active',
            Role__c = 'Backend Developer'
        );

        Test.startTest();
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Ineligible Filter Project', 'Open', 2, Date.today(), Date.today().addDays(30), 'Salesforce'
        );
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addProjectSkill(proj.Id, sfCrm.Id, 'Advanced', 2, 100);
        Test.stopTest();

        Integer devLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Recipient__c = :SkilloraEmailNotification.ADMIN_EMAIL
            AND Email_Type__c = 'Admin - Project Open'
            AND Status__c = 'Sent'
        ];

        System.assertEquals(0, devLogs, 'No ineligible developer (unmatched, unavailable, inactive, ongoing) should be notified.');
        System.assertEquals(1, adminLogs, 'Admin should still receive exactly one project opened notification.');
    }

    @IsTest
    static void testProjectWithNoMatchingDevelopersStillNotifiesAdmin() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c rustSkill = SkilloraTestDataFactory.createSkill('Rust', 'Programming');
        Skill__c goSkill = SkilloraTestDataFactory.createSkill('Go', 'Backend');

        // Developer only has Go, not Rust
        Developer__c devGo = SkilloraTestDataFactory.createDeveloper(
            'Go Dev', 'godev@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.5
        );
        SkilloraTestDataFactory.addDeveloperSkill(devGo.Id, goSkill.Id, 'Advanced', 4, false);

        Test.startTest();
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Rust Engine', 'Open', 2, Date.today(), Date.today().addDays(30), 'Other'
        );
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addProjectSkill(proj.Id, rustSkill.Id, 'Advanced', 2, 100);
        Test.stopTest();

        Integer devLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Recipient__c = :SkilloraEmailNotification.ADMIN_EMAIL
            AND Email_Type__c = 'Admin - Project Open'
            AND Status__c = 'Sent'
        ];

        System.assertEquals(0, devLogs, 'No developer should be notified when no skills match.');
        System.assertEquals(1, adminLogs, 'Admin must still receive notification when no developers match.');
    }

    @IsTest
    static void testDraftProjectSkillInsertDoesNotSendUntilOpened() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c skill = SkilloraTestDataFactory.createSkill('React', 'Frontend');
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'React Dev', 'reactdev@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.6
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev.Id, skill.Id, 'Advanced', 4, false);

        Project__c proj = SkilloraTestDataFactory.createProject(
            'React Portal', 'Draft', 2, Date.today(), Date.today().addDays(20), 'Web Development'
        );

        Test.startTest();
        // Adding skill while Draft must NOT send emails
        SkilloraTestDataFactory.addProjectSkill(proj.Id, skill.Id, 'Intermediate', 2, 100);
        Integer draftLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
        ];
        System.assertEquals(0, draftLogs, 'Draft project must not send notifications when skills are added.');

        // Transitioning Draft -> Open must send both developer and admin emails
        SkilloraEmailNotification.resetTestState();
        proj.Status__c = 'Open';
        update proj;
        Test.stopTest();

        Integer devLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
            AND Recipient__c = 'reactdev@skillora-test.com'
            AND Status__c = 'Sent'
        ];
        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Admin - Project Open'
            AND Status__c = 'Sent'
        ];

        System.assertEquals(1, devLogs, 'Developer must be notified when Draft project becomes Open.');
        System.assertEquals(1, adminLogs, 'Admin must be notified when Draft project becomes Open.');
    }

    @IsTest
    static void testDeveloperSkillAddedAfterOpenProjectNotifiesDeveloperWithoutDuplicates() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c sfCrm = SkilloraTestDataFactory.createSkill('Salesforce CRM', 'Salesforce');
        Skill__c apex = SkilloraTestDataFactory.createSkill('Apex', 'Salesforce');

        // Create developer BEFORE adding any matching skill
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Late Skill Dev', 'lateskill@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.7
        );

        // Create Open project WITH required skills (0 matching devs right now -> Admin gets 1 email)
        Project__c proj = SkilloraTestDataFactory.createProject(
            'AI Recruitment Platform', 'Open', 2, Date.today(), Date.today().addDays(30), 'Salesforce'
        );
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addProjectSkill(proj.Id, sfCrm.Id, 'Advanced', 2, 60);
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addProjectSkill(proj.Id, apex.Id, 'Intermediate', 2, 40);

        Integer beforeDevLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        System.assertEquals(0, beforeDevLogs, 'No developer notification expected before developer acquires matching skill.');

        Test.startTest();
        // Now developer adds matching skill #1 (separate transaction simulation)
        SkilloraEmailNotification.resetTestState();
        Developer_Skill__c ds1 = SkilloraTestDataFactory.addDeveloperSkill(dev.Id, sfCrm.Id, 'Advanced', 4, true);

        // Developer adds matching skill #2 — MUST NOT send duplicate notification for same project
        SkilloraEmailNotification.resetTestState();
        SkilloraTestDataFactory.addDeveloperSkill(dev.Id, apex.Id, 'Intermediate', 3, false);

        // Developer updates skill #1 — MUST NOT send duplicate notification
        SkilloraEmailNotification.resetTestState();
        update new Developer_Skill__c(Id = ds1.Id, Years_of_Experience__c = 5);
        Test.stopTest();

        List<Email_Log__c> devLogs = [
            SELECT Recipient__c, Status__c, Subject__c
            FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Project Notification'
        ];
        System.assertEquals(1, devLogs.size(), 'Developer whose skills are added after project creation must receive exactly one notification.');
        System.assertEquals('lateskill@skillora-test.com', devLogs[0].Recipient__c);
        System.assertEquals('Sent', devLogs[0].Status__c);

        Integer adminLogs = [
            SELECT COUNT() FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(proj.Id)
            AND Email_Type__c = 'Admin - Project Open'
            AND Status__c = 'Sent'
        ];
        System.assertEquals(1, adminLogs, 'Admin notification must not be duplicated when developer skills are added.');
    }
}
