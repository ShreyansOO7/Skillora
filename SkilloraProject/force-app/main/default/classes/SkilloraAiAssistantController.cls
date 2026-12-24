public with sharing class SkilloraAiAssistantController {

    private static final String DEFAULT_MODE = 'Skillora Live-Data Assistant';
    private static final String EXTERNAL_MODE = 'External LLM (Named Credential)';

    @AuraEnabled(cacheable=true)
    public static AiConfigStatus getAiConfigurationStatus() {
        AiConfigStatus status = new AiConfigStatus();
        status.agentforceAvailable = false;
        status.einsteinPromptTemplatesAvailable = false;
        status.externalAiConfigured = false;
        status.activeMode = DEFAULT_MODE;
        status.namedCredentialName = '';
        status.modelName = '';
        status.note = 'Agentforce / Einstein Generative AI is not provisioned in this Developer Edition org. Running secure Skillora Live-Data Assistant grounded in Salesforce records (with sharing & role-based checks). Configure Skillora_AI_Setting__mdt with a Named Credential to enable an external LLM.';

        List<Skillora_AI_Setting__mdt> settings = getActiveSettings();
        if (!settings.isEmpty()) {
            Skillora_AI_Setting__mdt cfg = settings[0];
            status.namedCredentialName = cfg.Named_Credential__c;
            status.modelName = cfg.Model_Name__c;
            if (cfg.Is_Active__c == true && String.isNotBlank(cfg.Named_Credential__c)) {
                status.externalAiConfigured = true;
                status.activeMode = EXTERNAL_MODE;
                status.note = 'External LLM connected securely via Named Credential "' + cfg.Named_Credential__c + '" (no API keys stored in Apex or LWC).';
            }
        }
        return status;
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getSuggestedQuestions(Boolean isAdminView) {
        if (isAdminView == true) {
            return new List<String>{
                'Show live dashboard statistics',
                'How does FCFS allocation work?',
                'How does developer skill matching work?',
                'Check email log status & failures',
                'Show overdue or upcoming project deadlines',
                'How to add required skills to a project?',
                'How to manage teams and project tasks?'
            };
        }
        return new List<String>{
            'Why am I not receiving project notifications?',
            'Check my application status',
            'Find matching projects for my skills',
            'What skills are on my profile?',
            'How do I update my availability?',
            'Why is my application pending or rejected?',
            'Check my assigned projects and tasks'
        };
    }

    @AuraEnabled
    public static AiResponse askAssistant(String question, String contextPage, Id developerId) {
        if (String.isBlank(question)) {
            throw new AuraHandledException('Please enter a question for Skillora AI Assistant.');
        }

        Boolean isAdmin = SkilloraDeveloperPortalController.isAdminOrManager();
        Id authorizedDevId = resolveAuthorizedDeveloperId(isAdmin, developerId);
        String q = question.trim();
        String qLower = q.toLowerCase();

        // 1. Check if caller requests private data without authorization
        if (!isAdmin && isUnauthorizedAdminQuery(qLower)) {
            return buildResponse(
                'Access restricted: Admin-level analytics, Email Logs for other users, and other developers\' private profiles or email addresses are protected by Skillora security rules.\n\nI can help with your own profile, skills, matching projects, applications, tasks, and notifications.',
                DEFAULT_MODE,
                'Security Policy',
                true,
                new List<String>{
                    'Check my application status',
                    'Why am I not receiving project notifications?',
                    'Find matching projects for my skills'
                }
            );
        }

        // 2. Build live grounded answer from real Salesforce records & platform knowledge
        AiResponse grounded = buildLiveGroundedResponse(qLower, isAdmin, authorizedDevId);

        // 3. Optional External LLM enhancement via Named Credential (ZERO hardcoded keys!)
        List<Skillora_AI_Setting__mdt> settings = getActiveSettings();
        if (!settings.isEmpty() && settings[0].Is_Active__c == true && String.isNotBlank(settings[0].Named_Credential__c)) {
            AiResponse externalResp = tryExternalLlmCallout(settings[0], q, grounded.answer, contextPage, isAdmin);
            if (externalResp != null) {
                return externalResp;
            }
        }

        return grounded;
    }

    @TestVisible
    private static List<Skillora_AI_Setting__mdt> testSettingsOverride;

    private static List<Skillora_AI_Setting__mdt> getActiveSettings() {
        if (testSettingsOverride != null) {
            return testSettingsOverride;
        }
        return [
            SELECT DeveloperName, Named_Credential__c, Endpoint_Path__c, Model_Name__c, Is_Active__c
            FROM Skillora_AI_Setting__mdt
            WHERE Is_Active__c = true
            LIMIT 1
        ];
    }

    private static Id resolveAuthorizedDeveloperId(Boolean isAdmin, Id requestedDevId) {
        if (!isAdmin) {
            return SkilloraDeveloperPortalController.findCurrentUserDeveloperId();
        }
        if (requestedDevId != null) {
            return requestedDevId;
        }
        return SkilloraDeveloperPortalController.findCurrentUserDeveloperId();
    }

    private static Boolean isUnauthorizedAdminQuery(String qLower) {
        return (qLower.contains('other developer') || qLower.contains('all developer email') ||
                qLower.contains('all email log') || qLower.contains('private profile') ||
                qLower.contains('list all developer') || qLower.contains('everyone\'s email'));
    }

    private static AiResponse buildLiveGroundedResponse(String q, Boolean isAdmin, Id devId) {
        // --- INTENT: FCFS Allocation ---
        if (q.contains('fcfs') || q.contains('first come') || q.contains('allocation order') || q.contains('capacity')) {
            return buildResponse(
                'Skillora FCFS (First Come, First Served) Allocation works in 6 transaction-safe steps:\n\n' +
                '1. Every application receives a reliable Submission Timestamp (`Submission_Timestamp__c`).\n' +
                '2. Applications are processed strictly oldest-first (`ORDER BY Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC`).\n' +
                '3. Apex locks the parent `Project__c` row with `FOR UPDATE` so concurrent submissions cannot exceed `Team_Size__c`.\n' +
                '4. Eligibility gates check: Profile Status = Active, Availability = Available, no other ongoing project, and no duplicate membership.\n' +
                '5. Eligible applicants are Accepted until team capacity is full; a `Team__c` record is reused or created and a `Team_Member__c` record is added.\n' +
                '6. Once accepted, developer `Availability__c` automatically flips to Unavailable. Excess or ineligible applications are Rejected with a reason.',
                DEFAULT_MODE,
                'FCFS Allocation',
                true,
                new List<String>{ 'How does developer skill matching work?', 'Check my application status' }
            );
        }

        // --- INTENT: Skill Matching ---
        if (q.contains('matching work') || q.contains('match score') || q.contains('matching fail') || q.contains('how match')) {
            return buildResponse(
                'Skillora calculates a weighted Match Score (0–100%) in `SkilloraMatchingController`:\n\n' +
                '• Compares each `Project_Skill__c` against the developer\'s `Developer_Skill__c` records.\n' +
                '• Proficiency scoring: exact/above required = 100%, 1 level below = 75%, 2 below = 50%, otherwise 25%.\n' +
                '• Experience penalty: ×0.75 if developer years are below `Minimum_Experience__c`.\n' +
                '• Certification bonus: +0.05 (capped at 1.0) when `Certified__c = true`.\n' +
                '• Availability bonus: +5 points if `Availability__c = Available` (only when ≥1 skill matches!).\n' +
                '• Eligibility strictly excludes Inactive, Unavailable, or already-assigned developers.',
                DEFAULT_MODE,
                'Skill Matching',
                true,
                new List<String>{ 'Find matching projects for my skills', 'How does FCFS allocation work?' }
            );
        }

        // --- INTENT: Missing Notifications / Email Troubleshooting ---
        if (q.contains('notification') || q.contains('not receiving') || q.contains('no email') || q.contains('missing email')) {
            return buildNotificationTroubleshoot(devId, isAdmin);
        }

        // --- INTENT: Email Logs (Admin or Own) ---
        if (q.contains('email log') || q.contains('mail log') || q.contains('email status') || q.contains('delivery')) {
            if (!isAdmin) {
                return buildNotificationTroubleshoot(devId, false);
            }
            return buildAdminEmailLogSummary();
        }

        // --- INTENT: Dashboard Stats / Overview ---
        if (q.contains('dashboard') || q.contains('stat') || q.contains('summary') || q.contains('how many') || q.contains('count') || q.contains('overview')) {
            if (isAdmin) {
                return buildAdminDashboardSummary();
            }
            return buildDeveloperOverview(devId);
        }

        // --- INTENT: Overdue / Deadlines ---
        if (q.contains('overdue') || q.contains('deadline') || q.contains('due soon')) {
            return buildDeadlineSummary(isAdmin, devId);
        }

        // --- INTENT: My Applications / Pending / Rejected ---
        if (q.contains('application') || q.contains('pending') || q.contains('rejected') || q.contains('accepted')) {
            return buildApplicationAnswer(isAdmin, devId);
        }

        // --- INTENT: Matching / Suitable Projects ---
        if (q.contains('matching project') || q.contains('suitable project') || q.contains('find project') || q.contains('available project')) {
            return buildMatchingProjectsAnswer(devId);
        }

        // --- INTENT: My Skills / Add / Update Skills ---
        if (q.contains('my skill') || q.contains('add skill') || q.contains('update skill') || q.contains('skill on my') || (q.contains('skill') && q.contains('profile'))) {
            return buildSkillAnswer(q, devId);
        }

        // --- INTENT: Assigned Projects / My Teams / My Tasks ---
        if (q.contains('assigned project') || q.contains('my team') || q.contains('my task') || q.contains('manage team') || q.contains('manage project task')) {
            if (q.contains('manage') && isAdmin) {
                return buildResponse(
                    'Managing Teams & Project Tasks in Skillora:\n\n' +
                    '• **Teams:** Automatically created/reused when FCFS accepts a developer. Open **Teams** in the sidebar to inspect capacity bars, update team status (Forming/Active/Completed/Disbanded), or click any team to inspect members.\n' +
                    '• **Team Members:** View full Project → Team → Developer links, roles, match scores, and safely remove members (availability refreshes automatically!).\n' +
                    '• **Project Tasks:** Create, edit, delete (with confirmation), set priorities/due dates, and update completion % (0–100%). Tasks marked 100% auto-switch status to Completed.',
                    DEFAULT_MODE,
                    'Teams & Tasks',
                    true,
                    new List<String>{ 'Show live dashboard statistics', 'Show overdue or upcoming project deadlines' }
                );
            }
            return buildAssignedWorkAnswer(devId);
        }

        // --- INTENT: Developer Registration ---
        if (q.contains('register') || q.contains('new developer') || q.contains('create developer')) {
            return buildResponse(
                'How to Register as a Developer in Skillora:\n\n' +
                '1. Open the **Developers** tab (or ask Admin to click **Add Developer**).\n' +
                '2. Enter Developer Name, valid Email (`Email__c`), Experience Level, and Years of Experience.\n' +
                '3. Leave defaults: Profile Status = **Active**, Availability = **Available**.\n' +
                '4. On save, Skillora automatically generates a unique **Developer ID** (`DEV-XXXX`) and queues a welcome registration email.\n' +
                '5. Next, add your technical skills in **Developer Skills** so you match upcoming Open projects!',
                DEFAULT_MODE,
                'Developer Onboarding',
                true,
                new List<String>{ 'How do I add or update skills?', 'How do I update my availability?' }
            );
        }

        // --- INTENT: Create Project / Add Project Skills ---
        if (q.contains('create project') || q.contains('required skill') || q.contains('project skill')) {
            return buildResponse(
                'How to Create a Project & Add Required Skills:\n\n' +
                '1. Go to **Projects** → click **New Project**.\n' +
                '2. Fill Name, Description, Category, Team Size (1–50), Start Date, Deadline (≥ Start Date), and Priority.\n' +
                '3. Save the project with Status = **Open**.\n' +
                '4. Add required skills in **Project Skills** (choose Skill, Required Level, Min Experience, and Weight).\n' +
                '5. `ProjectSkillTrigger` fires automatically to match Active, Available developers and queue project notification emails (deduplicated via `Email_Log__c`).',
                DEFAULT_MODE,
                'Project Setup',
                true,
                new List<String>{ 'How does developer skill matching work?', 'Check email log status & failures' }
            );
        }

        // --- INTENT: Availability / Restore / Unavailable ---
        if (q.contains('availability') || q.contains('unavailable') || q.contains('reactivate') || q.contains('busy')) {
            return buildAvailabilityAnswer(devId);
        }

        // --- INTENT: Common Errors / Troubleshooting ---
        if (q.contains('error') || q.contains('fail') || q.contains('issue') || q.contains('problem') || q.contains('troubleshoot')) {
            return buildResponse(
                'Common Skillora Errors & Quick Fixes:\n\n' +
                '• **Duplicate Skill / Developer Skill:** Each skill name and each `(Developer, Skill)` pair must be unique. Edit the existing row instead.\n' +
                '• **Cannot Delete Skill:** Skills linked to Developer Skills or Project Skills are protected. Set Status = **Inactive** instead.\n' +
                '• **Team Capacity Reached:** FCFS blocks assignments once active members equal `Team_Size__c`. Increase team size or remove an inactive member.\n' +
                '• **Task Completion Validation Error:** Completion % must be between 0% and 100% (`Task_Completion_Check`).\n' +
                '• **SINGLE_EMAIL_LIMIT_EXCEEDED:** Salesforce Developer Edition allows 15 single emails per day; retry after daily quota resets.',
                DEFAULT_MODE,
                'Troubleshooting',
                true,
                new List<String>{ 'Why am I not receiving project notifications?', 'Check email log status & failures' }
            );
        }

        // --- HONEST LOW-CONFIDENCE FALLBACK ---
        return buildResponse(
            'I am not confident I can accurately answer "' + q.left(120) + '" from Skillora\'s live data and documentation.\n\n' +
            'I can help best with:\n' +
            '• Developer profile, skills, availability & matching projects\n' +
            '• Application status & FCFS allocation rules\n' +
            '• Teams, team members, project tasks & deadlines\n' +
            '• Email notification troubleshooting & live admin statistics\n\n' +
            'For custom requests or account access issues, please contact your Skillora Administrator.',
            DEFAULT_MODE,
            'Support Escalation',
            false,
            getSuggestedQuestions(isAdmin)
        );
    }

    private static AiResponse buildAdminDashboardSummary() {
        Integer totalDevs = [SELECT COUNT() FROM Developer__c];
        Integer activeDevs = [SELECT COUNT() FROM Developer__c WHERE Profile_Status__c = 'Active'];
        Integer availDevs = [SELECT COUNT() FROM Developer__c WHERE Profile_Status__c = 'Active' AND Availability__c = 'Available'];
        Integer totalProj = [SELECT COUNT() FROM Project__c];
        Integer openProj = [SELECT COUNT() FROM Project__c WHERE Status__c = 'Open'];
        Integer ongoingProj = [SELECT COUNT() FROM Project__c WHERE Status__c IN ('Team Formation', 'Claimed', 'In Progress')];
        Integer completedProj = [SELECT COUNT() FROM Project__c WHERE Status__c = 'Completed'];
        Integer pendingApps = [SELECT COUNT() FROM Application__c WHERE Status__c = 'Pending'];
        Integer acceptedApps = [SELECT COUNT() FROM Application__c WHERE Status__c = 'Accepted'];
        Integer rejectedApps = [SELECT COUNT() FROM Application__c WHERE Status__c = 'Rejected'];
        Integer teams = [SELECT COUNT() FROM Team__c];

        String msg =
            'Live Skillora Dashboard Snapshot:\n\n' +
            '• Developers: ' + totalDevs + ' total (' + activeDevs + ' Active, ' + availDevs + ' Available)\n' +
            '• Projects: ' + totalProj + ' total (' + openProj + ' Open, ' + ongoingProj + ' Ongoing, ' + completedProj + ' Completed)\n' +
            '• Applications: ' + acceptedApps + ' Accepted, ' + pendingApps + ' Pending, ' + rejectedApps + ' Rejected\n' +
            '• Teams Formed: ' + teams + '\n\n' +
            'Tip: Switch to the Dashboard tab for interactive Availability, Status, Monthly Trend, and Skills charts.';

        return buildResponse(msg, DEFAULT_MODE, 'Live Analytics', true,
            new List<String>{ 'Check email log status & failures', 'Show overdue or upcoming project deadlines' });
    }

    private static AiResponse buildDeveloperOverview(Id devId) {
        if (devId == null) {
            return buildResponse(
                'I could not find a Developer profile linked to your email address (' + UserInfo.getUserEmail() + '). Please ask an administrator to register your developer record.',
                DEFAULT_MODE, 'My Overview', false,
                new List<String>{ 'How to register as a developer?' }
            );
        }
        Developer__c dev = [
            SELECT Name, Developer_ID__c, Profile_Status__c, Availability__c, Years_of_Experience__c
            FROM Developer__c WHERE Id = :devId LIMIT 1
        ];
        Integer skills = [SELECT COUNT() FROM Developer_Skill__c WHERE Developer__c = :devId];
        Integer apps = [SELECT COUNT() FROM Application__c WHERE Developer__c = :devId];
        Integer tasks = [SELECT COUNT() FROM Project_Task__c WHERE Assigned_Developer__c = :devId AND Status__c != 'Completed'];

        return buildResponse(
            'Your Skillora Profile Summary (' + dev.Developer_ID__c + '):\n\n' +
            '• Name: ' + dev.Name + '\n' +
            '• Status: ' + dev.Profile_Status__c + ' | Availability: ' + dev.Availability__c + '\n' +
            '• Skills Recorded: ' + skills + '\n' +
            '• Applications Submitted: ' + apps + '\n' +
            '• Open Tasks Assigned: ' + tasks,
            DEFAULT_MODE, 'My Overview', true,
            new List<String>{ 'Find matching projects for my skills', 'Check my application status' }
        );
    }

    private static AiResponse buildNotificationTroubleshoot(Id devId, Boolean isAdmin) {
        List<String> checks = new List<String>();
        checks.add('Notification Diagnostic Check:');

        if (devId != null) {
            Developer__c dev = [
                SELECT Name, Developer_ID__c, Email__c, Profile_Status__c, Availability__c
                FROM Developer__c WHERE Id = :devId LIMIT 1
            ];
            Integer skillCount = [SELECT COUNT() FROM Developer_Skill__c WHERE Developer__c = :devId];
            Set<Id> busySet = SkilloraAvailabilityService.getDevelopersWithOngoingProjects(new Set<Id>{ devId });
            Boolean isBusy = busySet.contains(devId);

            checks.add('• Profile: ' + dev.Name + ' (' + dev.Developer_ID__c + ')');
            checks.add('• Email on file: ' + (String.isNotBlank(dev.Email__c) ? 'Present' : 'MISSING (add Email__c!)'));
            checks.add('• Profile Status: ' + dev.Profile_Status__c + (dev.Profile_Status__c == 'Active' ? ' (OK)' : ' (BLOCKED — must be Active)'));
            checks.add('• Availability: ' + dev.Availability__c + (dev.Availability__c == 'Available' ? ' (OK)' : ' (BLOCKED — must be Available)'));
            checks.add('• Ongoing Project Assignment: ' + (isBusy ? 'YES (BLOCKED until deadline passes or project completes)' : 'No (OK)'));
            checks.add('• Skills Added: ' + skillCount + (skillCount > 0 ? ' (OK)' : ' (MISSING — add Developer Skills!)'));

            if (String.isNotBlank(dev.Email__c)) {
                Integer failedLogs = [SELECT COUNT() FROM Email_Log__c WHERE Recipient__c = :dev.Email__c AND Status__c != 'Sent'];
                if (failedLogs > 0) {
                    checks.add('• Recent Failed Logs for your email: ' + failedLogs + ' (often Salesforce 15/day Dev Edition email limit)');
                }
            }
        } else {
            checks.add('• Verify Profile_Status__c = Active and Availability__c = Available.');
            checks.add('• Verify Developer__c.Email__c is populated and valid.');
            checks.add('• Verify matching Developer_Skill__c & Project_Skill__c exist.');
            checks.add('• Verify the developer is not already assigned to an ongoing project.');
        }

        checks.add('\nNote: `Email_Log__c = Sent` confirms Salesforce queued the email; external inbox delivery should also be checked in Spam/All Mail.');
        if (isAdmin) {
            checks.add('Admin Tip: Check `Email_Log__c` for `SINGLE_EMAIL_LIMIT_EXCEEDED` errors.');
        }

        return buildResponse(String.join(checks, '\n'), DEFAULT_MODE, 'Notification Diagnostics', true,
            new List<String>{ 'How do I update my availability?', 'Check email log status & failures' });
    }

    private static AiResponse buildAdminEmailLogSummary() {
        Integer sentCount = [SELECT COUNT() FROM Email_Log__c WHERE Status__c = 'Sent'];
        Integer failCount = [SELECT COUNT() FROM Email_Log__c WHERE Status__c != 'Sent'];
        List<Email_Log__c> recentFails = [
            SELECT Name, Email_Type__c, Status__c, Error_Message__c
            FROM Email_Log__c
            WHERE Status__c != 'Sent'
            ORDER BY CreatedDate DESC
            LIMIT 3
        ];

        String msg = 'Email Log Summary (Admin View):\n\n' +
            '• Queued / Sent: ' + sentCount + '\n' +
            '• Failed / Other: ' + failCount + '\n';

        if (!recentFails.isEmpty()) {
            msg += '\nRecent Issues:\n';
            for (Email_Log__c f : recentFails) {
                msg += '• ' + f.Name + ' (' + f.Email_Type__c + '): ' + (String.isNotBlank(f.Error_Message__c) ? f.Error_Message__c.left(100) : f.Status__c) + '\n';
            }
        } else {
            msg += '\nNo failed email logs currently recorded.';
        }
        msg += '\nRemember: Sent means Salesforce accepted/queued the email; confirm external delivery in recipient mailbox or Setup → Email Log Files.';

        return buildResponse(msg, DEFAULT_MODE, 'Email Logs', true,
            new List<String>{ 'Show live dashboard statistics', 'Why am I not receiving project notifications?' });
    }

    private static AiResponse buildDeadlineSummary(Boolean isAdmin, Id devId) {
        Date today = Date.today();
        List<Project__c> projects = new List<Project__c>();
        if (isAdmin) {
            projects = [
                SELECT Name, Status__c, Deadline__c, Is_Overdue__c
                FROM Project__c
                WHERE Status__c NOT IN ('Completed', 'Cancelled')
                AND Deadline__c != null
                ORDER BY Deadline__c ASC
                LIMIT 5
            ];
        } else if (devId != null) {
            Set<Id> pIds = new Set<Id>();
            for (Team_Member__c tm : [
                SELECT Team__r.Project__c FROM Team_Member__c
                WHERE Developer__c = :devId AND Status__c != 'Removed' AND Team__r.Project__c != null
            ]) {
                pIds.add(tm.Team__r.Project__c);
            }
            if (!pIds.isEmpty()) {
                projects = [
                    SELECT Name, Status__c, Deadline__c, Is_Overdue__c
                    FROM Project__c
                    WHERE Id IN :pIds AND Status__c NOT IN ('Completed', 'Cancelled')
                    AND Deadline__c != null
                    ORDER BY Deadline__c ASC
                    LIMIT 5
                ];
            }
        }

        if (projects.isEmpty()) {
            return buildResponse('No active projects with upcoming deadlines found.', DEFAULT_MODE, 'Deadlines', true,
                new List<String>{ 'Show live dashboard statistics' });
        }
        List<String> lines = new List<String>{ 'Upcoming & Overdue Project Deadlines:' };
        for (Project__c p : projects) {
            String flag = (p.Is_Overdue__c == true || p.Deadline__c < today) ? ' [OVERDUE]' : '';
            lines.add('• ' + p.Name + ' — ' + String.valueOf(p.Deadline__c) + ' (' + p.Status__c + ')' + flag);
        }
        return buildResponse(String.join(lines, '\n'), DEFAULT_MODE, 'Deadlines', true,
            new List<String>{ 'How does availability restoration work?' });
    }

    private static AiResponse buildApplicationAnswer(Boolean isAdmin, Id devId) {
        if (devId != null) {
            List<Application__c> apps = [
                SELECT Name, Project__r.Name, Status__c, Match_Score__c, Rejection_Reason__c
                FROM Application__c
                WHERE Developer__c = :devId
                ORDER BY CreatedDate DESC
                LIMIT 5
            ];
            if (apps.isEmpty()) {
                return buildResponse(
                    'You have not submitted any project applications yet. Visit **Available Projects** in the Developer Portal to see your best skill matches and apply!',
                    DEFAULT_MODE, 'My Applications', true,
                    new List<String>{ 'Find matching projects for my skills' }
                );
            }
            List<String> lines = new List<String>{ 'Your Latest Applications:' };
            for (Application__c a : apps) {
                String score = a.Match_Score__c != null ? String.valueOf(a.Match_Score__c.setScale(0)) + '%' : 'N/A';
                String extra = String.isNotBlank(a.Rejection_Reason__c) ? ' — Reason: ' + a.Rejection_Reason__c : '';
                lines.add('• ' + a.Name + ' | ' + (a.Project__r != null ? a.Project__r.Name : '') + ' — ' + a.Status__c + ' (Match: ' + score + ')' + extra);
            }
            return buildResponse(String.join(lines, '\n'), DEFAULT_MODE, 'My Applications', true,
                new List<String>{ 'How does FCFS allocation work?', 'Find matching projects for my skills' });
        }
        if (isAdmin) {
            return buildAdminDashboardSummary();
        }
        return buildResponse(
            'I could not find a Developer profile linked to your email address to check applications.',
            DEFAULT_MODE, 'My Applications', false,
            new List<String>{ 'How to register as a developer?' }
        );
    }

    private static AiResponse buildMatchingProjectsAnswer(Id devId) {
        if (devId == null) {
            return buildResponse(
                'Link a Developer profile to your email address first so I can calculate live project matches.',
                DEFAULT_MODE, 'Project Matching', false,
                new List<String>{ 'How does developer skill matching work?' }
            );
        }
        List<Project__c> openProjects = [
            SELECT Id, Name, Deadline__c FROM Project__c WHERE Status__c = 'Open' ORDER BY CreatedDate DESC LIMIT 10
        ];
        if (openProjects.isEmpty()) {
            return buildResponse('There are currently no Open projects accepting applications.', DEFAULT_MODE, 'Project Matching', true, null);
        }
        Set<Id> pIds = new Set<Id>();
        for (Project__c p : openProjects) {
            pIds.add(p.Id);
        }
        Map<Id, List<SkilloraMatchingController.DeveloperMatch>> byProj = SkilloraMatchingController.getMatchesByProject(pIds);
        List<String> lines = new List<String>{ 'Live Open Project Matches for Your Profile:' };
        Integer found = 0;
        for (Project__c p : openProjects) {
            List<SkilloraMatchingController.DeveloperMatch> listM = byProj.get(p.Id);
            if (listM == null) continue;
            for (SkilloraMatchingController.DeveloperMatch dm : listM) {
                if (dm.developerId == devId && dm.matchedSkills > 0) {
                    found++;
                    lines.add('• ' + p.Name + ' — Score: ' + dm.matchScore.setScale(0) + '% | Skills: ' + dm.matchedSkillNames +
                        (dm.isEligible ? ' [Eligible]' : ' [' + dm.ineligibilityReason + ']'));
                    break;
                }
            }
        }
        if (found == 0) {
            lines.add('• No Open projects currently match your recorded skills. Add more skills in **My Skills** to unlock matches!');
        }
        return buildResponse(String.join(lines, '\n'), DEFAULT_MODE, 'Project Matching', true,
            new List<String>{ 'What skills are on my profile?', 'How does FCFS allocation work?' });
    }

    private static AiResponse buildSkillAnswer(String q, Id devId) {
        if (q.contains('add') || q.contains('update')) {
            return buildResponse(
                'How to Add or Update Your Skills:\n\n' +
                '1. Open **My Skills** in the Developer Portal (or **Developer Skills** for Admins).\n' +
                '2. Select a skill from the existing Skill catalog (duplicates are blocked automatically).\n' +
                '3. Choose your proficiency level: **Beginner**, **Intermediate**, **Advanced**, or **Expert**.\n' +
                '4. Enter Years of Experience and toggle **Certified** if applicable.\n' +
                '5. On save, `DeveloperSkillTrigger` automatically checks Open projects and notifies you if newly matched!',
                DEFAULT_MODE, 'Skills Management', true,
                new List<String>{ 'Find matching projects for my skills', 'What skills are on my profile?' }
            );
        }
        if (devId == null) {
            return buildResponse('No Developer profile is linked to your account yet.', DEFAULT_MODE, 'My Skills', false, null);
        }
        List<Developer_Skill__c> skills = [
            SELECT Skill__r.Name, Experience_Level__c, Years_of_Experience__c, Certified__c
            FROM Developer_Skill__c
            WHERE Developer__c = :devId
            ORDER BY Skill__r.Name ASC
        ];
        if (skills.isEmpty()) {
            return buildResponse('You have no skills recorded yet. Open **My Skills** to add your first skill!', DEFAULT_MODE, 'My Skills', true, null);
        }
        List<String> lines = new List<String>{ 'Your Recorded Skills (' + skills.size() + '):' };
        for (Developer_Skill__c ds : skills) {
            String yrs = ds.Years_of_Experience__c != null ? ', ' + ds.Years_of_Experience__c + ' yrs' : '';
            String cert = ds.Certified__c == true ? ' ★ Certified' : '';
            lines.add('• ' + ds.Skill__r.Name + ' — ' + ds.Experience_Level__c + yrs + cert);
        }
        return buildResponse(String.join(lines, '\n'), DEFAULT_MODE, 'My Skills', true,
            new List<String>{ 'Find matching projects for my skills' });
    }

    private static AiResponse buildAssignedWorkAnswer(Id devId) {
        if (devId == null) {
            return buildResponse('No Developer profile is linked to your account yet.', DEFAULT_MODE, 'My Work', false, null);
        }
        List<Team_Member__c> memberships = [
            SELECT Team__r.Name, Team__r.Project__r.Name, Role__c, Status__c
            FROM Team_Member__c
            WHERE Developer__c = :devId AND Status__c != 'Removed'
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
        List<Project_Task__c> tasks = [
            SELECT Name, Status__c, Completion__c, Due_Date__c
            FROM Project_Task__c
            WHERE Assigned_Developer__c = :devId
            ORDER BY Due_Date__c ASC NULLS LAST
            LIMIT 5
        ];
        List<String> lines = new List<String>();
        lines.add('Assigned Teams & Projects (' + memberships.size() + '):');
        if (memberships.isEmpty()) {
            lines.add('• Not assigned to any team yet.');
        } else {
            for (Team_Member__c m : memberships) {
                lines.add('• ' + (m.Team__r != null && m.Team__r.Project__r != null ? m.Team__r.Project__r.Name : '') +
                    ' — Team: ' + (m.Team__r != null ? m.Team__r.Name : '') + ' (' + m.Role__c + ')');
            }
        }
        lines.add('\nAssigned Tasks (' + tasks.size() + '):');
        if (tasks.isEmpty()) {
            lines.add('• No project tasks assigned yet.');
        } else {
            for (Project_Task__c t : tasks) {
                lines.add('• ' + t.Name + ' — ' + t.Status__c + ' (' + (t.Completion__c != null ? t.Completion__c.setScale(0) : 0) + '%)');
            }
        }
        return buildResponse(String.join(lines, '\n'), DEFAULT_MODE, 'My Work', true,
            new List<String>{ 'How do I update my availability?', 'Check my application status' });
    }

    private static AiResponse buildAvailabilityAnswer(Id devId) {
        String base =
            'How Developer Availability Works in Skillora:\n\n' +
            '• When you are accepted to a project, `Availability__c` automatically changes to **Unavailable**.\n' +
            '• You stay Unavailable as long as at least one assigned project is ongoing (Status not Completed/Cancelled and Deadline ≥ today or blank).\n' +
            '• When a project completes or its deadline passes, `SkilloraAvailabilityScheduler` (daily Apex job) restores you to **Available** if no other ongoing project exists.\n' +
            '• You can also update your profile manually in **My Profile → Edit Profile**.';

        if (devId != null) {
            Developer__c dev = [SELECT Availability__c, Profile_Status__c FROM Developer__c WHERE Id = :devId LIMIT 1];
            Set<Id> ongoing = SkilloraAvailabilityService.getDevelopersWithOngoingProjects(new Set<Id>{ devId });
            base += '\n\nCurrent Status: **' + dev.Profile_Status__c + ' / ' + dev.Availability__c +
                '** | Active Ongoing Project: **' + (ongoing.contains(devId) ? 'Yes' : 'No') + '**.';
        }
        return buildResponse(base, DEFAULT_MODE, 'Availability', true,
            new List<String>{ 'Why am I not receiving project notifications?', 'Check my assigned projects and tasks' });
    }

    private static AiResponse tryExternalLlmCallout(
        Skillora_AI_Setting__mdt cfg,
        String userQuestion,
        String groundedContext,
        String contextPage,
        Boolean isAdmin
    ) {
        try {
            String path = String.isBlank(cfg.Endpoint_Path__c) ? '/v1/chat/completions' : cfg.Endpoint_Path__c.trim();
            if (!path.startsWith('/')) {
                path = '/' + path;
            }
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:' + cfg.Named_Credential__c.trim() + path);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(15000);

            String systemPrompt =
                'You are Skillora AI Assistant inside a Salesforce developer project allocation app. ' +
                'User role: ' + (isAdmin ? 'Admin' : 'Developer') + '. Page: ' + contextPage + '. ' +
                'Answer strictly using the live Salesforce context provided below without inventing records or leaking private data.\n\n' +
                'LIVE CONTEXT:\n' + groundedContext;

            Map<String, Object> body = new Map<String, Object>{
                'model' => String.isBlank(cfg.Model_Name__c) ? 'gpt-4o-mini' : cfg.Model_Name__c,
                'messages' => new List<Object>{
                    new Map<String, Object>{ 'role' => 'system', 'content' => systemPrompt },
                    new Map<String, Object>{ 'role' => 'user', 'content' => userQuestion }
                },
                'temperature' => 0.2
            };
            req.setBody(JSON.serialize(body));

            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> choices = (List<Object>) parsed.get('choices');
                if (choices != null && !choices.isEmpty()) {
                    Map<String, Object> first = (Map<String, Object>) choices[0];
                    Map<String, Object> msg = (Map<String, Object>) first.get('message');
                    if (msg != null && msg.get('content') != null) {
                        return buildResponse(
                            String.valueOf(msg.get('content')),
                            EXTERNAL_MODE,
                            'External AI (' + cfg.Named_Credential__c + ')',
                            true,
                            getSuggestedQuestions(isAdmin)
                        );
                    }
                }
            }
        } catch (Exception ex) {
            // Gracefully fall back to live-data grounded response without exposing credentials or stack traces
            System.debug(LoggingLevel.WARN, 'Skillora external AI callout skipped/failed: ' + ex.getMessage());
        }
        return null;
    }

    private static AiResponse buildResponse(
        String answer,
        String mode,
        String topic,
        Boolean confident,
        List<String> suggestions
    ) {
        AiResponse r = new AiResponse();
        r.answer = answer;
        r.sourceMode = mode;
        r.topic = topic;
        r.confident = confident;
        r.timestamp = System.now().format('hh:mm a');
        r.followUpSuggestions = suggestions == null ? new List<String>() : suggestions;
        return r;
    }

    public class AiConfigStatus {
        @AuraEnabled public Boolean agentforceAvailable;
        @AuraEnabled public Boolean einsteinPromptTemplatesAvailable;
        @AuraEnabled public Boolean externalAiConfigured;
        @AuraEnabled public String activeMode;
        @AuraEnabled public String namedCredentialName;
        @AuraEnabled public String modelName;
        @AuraEnabled public String note;
    }

    public class AiResponse {
        @AuraEnabled public String answer;
        @AuraEnabled public String sourceMode;
        @AuraEnabled public String topic;
        @AuraEnabled public Boolean confident;
        @AuraEnabled public String timestamp;
        @AuraEnabled public List<String> followUpSuggestions;
    }
}
