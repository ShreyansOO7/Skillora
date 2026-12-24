public with sharing class SkilloraProjectAllocationHandler {

    @TestVisible
    private static Set<Id> processedClaimAppIds = new Set<Id>();

    /**
     * BEFORE INSERT on Application__c:
     * - Sets default Applied_Date__c, Submission_Timestamp__c, Status__c.
     * - Prevents duplicate applications (same Project + Developer in DB or same batch).
     */
    public static void handleBeforeInsert(List<Application__c> newApps) {
        if (newApps == null || newApps.isEmpty()) {
            return;
        }

        Set<Id> projectIds = new Set<Id>();
        Set<Id> developerIds = new Set<Id>();
        Datetime nowTs = System.now();

        for (Application__c app : newApps) {
            if (app.Applied_Date__c == null) {
                app.Applied_Date__c = Date.today();
            }
            if (app.Submission_Timestamp__c == null) {
                app.Submission_Timestamp__c = nowTs;
            }
            if (String.isBlank(app.Status__c)) {
                app.Status__c = 'Pending';
            }
            if (app.Project__c != null && app.Developer__c != null) {
                projectIds.add(app.Project__c);
                developerIds.add(app.Developer__c);
            }
        }

        if (projectIds.isEmpty() || developerIds.isEmpty()) {
            return;
        }

        // Load existing non-withdrawn applications for duplicate detection
        Set<String> existingKeys = new Set<String>();
        for (Application__c existing : [
            SELECT Id, Project__c, Developer__c, Status__c
            FROM Application__c
            WHERE Project__c IN :projectIds
            AND Developer__c IN :developerIds
            AND Status__c != 'Withdrawn'
        ]) {
            existingKeys.add(existing.Project__c + '-' + existing.Developer__c);
        }

        // Check both DB duplicates and intra-batch duplicates
        Set<String> batchKeys = new Set<String>();
        for (Application__c app : newApps) {
            if (app.Project__c == null || app.Developer__c == null) {
                continue;
            }
            String key = app.Project__c + '-' + app.Developer__c;
            if (existingKeys.contains(key) || batchKeys.contains(key)) {
                app.addError('Duplicate application: This developer has already applied to this project.');
            } else {
                batchKeys.add(key);
            }
        }
    }

    /**
     * AFTER INSERT on Application__c:
     * Transaction-safe, deadlock-free First-Come, First-Served (FCFS) allocation.
     * - Locks Project__c AND Developer__c records FOR UPDATE in sorted ID order.
     * - Orders pending applications by Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC.
     * - Checks project open status, developer Active & Available status, no other ongoing
     *   project, skill eligibility (when project defines required skills), duplicate team
     *   membership, and team capacity.
     * - Accepts eligible applications, rejects ineligible ones with Rejection_Reason__c.
     * - Sends Application Submitted, Accepted/Rejected, and Admin emails cleanly.
     */
    public static void handleClaims(List<Application__c> applications) {
        if (applications == null || applications.isEmpty()) {
            return;
        }

        Set<Id> candidateAppIds = new Set<Id>();
        for (Application__c app : applications) {
            if (app.Id != null && !processedClaimAppIds.contains(app.Id)) {
                candidateAppIds.add(app.Id);
            }
        }

        if (candidateAppIds.isEmpty()) {
            return;
        }

        // Re-query in strict FCFS chronological order
        List<Application__c> orderedApps = [
            SELECT Id, Name, Project__c, Developer__c, Status__c,
                   Applied_Date__c, Submission_Timestamp__c, Match_Score__c, CreatedDate
            FROM Application__c
            WHERE Id IN :candidateAppIds
            ORDER BY Submission_Timestamp__c ASC NULLS LAST, CreatedDate ASC, Id ASC
        ];

        Set<Id> projectIds = new Set<Id>();
        Set<Id> developerIds = new Set<Id>();
        for (Application__c app : orderedApps) {
            processedClaimAppIds.add(app.Id);
            if (app.Project__c != null) projectIds.add(app.Project__c);
            if (app.Developer__c != null) developerIds.add(app.Developer__c);
        }

        if (projectIds.isEmpty() || developerIds.isEmpty()) {
            return;
        }

        // Deadlock-safe sorted FOR UPDATE locking on BOTH Projects and Developers
        List<Id> sortedProjectIds = new List<Id>(projectIds);
        sortedProjectIds.sort();
        Map<Id, Project__c> projects = new Map<Id, Project__c>([
            SELECT Id, Name, Status__c, Team_Size__c, Deadline__c, Assigned_Developer__c
            FROM Project__c
            WHERE Id IN :sortedProjectIds
            FOR UPDATE
        ]);

        List<Id> sortedDevIds = new List<Id>(developerIds);
        sortedDevIds.sort();
        Map<Id, Developer__c> developers = new Map<Id, Developer__c>([
            SELECT Id, Name, Developer_ID__c, Email__c, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Id IN :sortedDevIds
            FOR UPDATE
        ]);

        // Load project skill counts (to know whether project requires skills)
        Map<Id, Integer> requiredSkillCounts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Project__c projId, COUNT(Id) cnt
            FROM Project_Skill__c
            WHERE Project__c IN :projectIds
            GROUP BY Project__c
        ]) {
            requiredSkillCounts.put((Id) ar.get('projId'), (Integer) ar.get('cnt'));
        }

        // Compute match scores in bulk (single pass)
        Map<String, Decimal> matchScores = SkilloraMatchingController.getScoreMap(projectIds);

        // Load ongoing projects per developer
        Map<Id, Set<Id>> ongoingByDev =
            SkilloraAvailabilityService.getOngoingProjectIdsByDeveloper(developerIds);

        // Load existing accepted applications and active team members per project
        Map<Id, Set<Id>> acceptedDevsByProject = new Map<Id, Set<Id>>();
        for (Application__c existingApp : [
            SELECT Id, Project__c, Developer__c
            FROM Application__c
            WHERE Project__c IN :projectIds
            AND Status__c = 'Accepted'
            AND Id NOT IN :candidateAppIds
        ]) {
            addToSetMap(acceptedDevsByProject, existingApp.Project__c, existingApp.Developer__c);
        }

        for (Team_Member__c tm : [
            SELECT Id, Team__r.Project__c, Developer__c
            FROM Team_Member__c
            WHERE Team__r.Project__c IN :projectIds
            AND Status__c IN ('Active', 'Invited')
            AND Developer__c != null
        ]) {
            addToSetMap(acceptedDevsByProject, tm.Team__r.Project__c, tm.Developer__c);
        }

        // Track developers already allocated in this transaction so one dev cannot grab 2 projects simultaneously
        Set<Id> allocatedInBatchDevs = new Set<Id>();

        List<Application__c> appsToUpdate = new List<Application__c>();
        Map<Id, Project__c> projectsToUpdate = new Map<Id, Project__c>();
        List<Developer__c> developersToUpdate = new List<Developer__c>();
        Set<Id> updatedDevIds = new Set<Id>();
        List<SkilloraEmailNotification.EmailRequest> emailRequests =
            new List<SkilloraEmailNotification.EmailRequest>();

        for (Application__c app : orderedApps) {
            // Leave Withdrawn apps alone
            if (app.Status__c == 'Withdrawn' || app.Status__c == 'Rejected') {
                continue;
            }

            Project__c proj = projects.get(app.Project__c);
            Developer__c dev = developers.get(app.Developer__c);

            // Compute/preserve match score
            String pairKey = app.Project__c + '-' + app.Developer__c;
            Boolean projectHasSkills = requiredSkillCounts.containsKey(app.Project__c) &&
                                       requiredSkillCounts.get(app.Project__c) > 0;
            Decimal computedScore = matchScores.containsKey(pairKey)
                ? matchScores.get(pairKey)
                : app.Match_Score__c;

            // Application submission confirmation email
            if (dev != null && proj != null && String.isNotBlank(dev.Email__c)) {
                emailRequests.add(buildSubmittedEmail(app, proj, dev, computedScore));
            }

            // Evaluate eligibility & FCFS capacity rules
            String rejectionReason = validateAllocation(
                app,
                proj,
                dev,
                projectHasSkills,
                computedScore,
                ongoingByDev,
                acceptedDevsByProject,
                allocatedInBatchDevs
            );

            if (rejectionReason != null) {
                appsToUpdate.add(new Application__c(
                    Id = app.Id,
                    Status__c = 'Rejected',
                    Match_Score__c = computedScore,
                    Rejection_Reason__c = rejectionReason
                ));
                if (dev != null && proj != null && String.isNotBlank(dev.Email__c)) {
                    emailRequests.add(buildRejectedEmail(app, proj, dev, rejectionReason));
                }
                continue;
            }

            // ACCEPT APPLICATION
            addToSetMap(acceptedDevsByProject, proj.Id, dev.Id);
            allocatedInBatchDevs.add(dev.Id);
            Integer currentMembers = acceptedDevsByProject.get(proj.Id).size();
            Integer teamSize = (proj.Team_Size__c == null || proj.Team_Size__c < 1)
                ? 1
                : proj.Team_Size__c.intValue();

            if (proj.Assigned_Developer__c == null) {
                proj.Assigned_Developer__c = dev.Id;
            }
            if (currentMembers >= teamSize) {
                proj.Status__c = 'Claimed';
            }
            projectsToUpdate.put(proj.Id, proj);

            if (dev.Availability__c != 'Unavailable' && !updatedDevIds.contains(dev.Id)) {
                dev.Availability__c = 'Unavailable';
                developersToUpdate.add(new Developer__c(
                    Id = dev.Id,
                    Availability__c = 'Unavailable'
                ));
                updatedDevIds.add(dev.Id);
            }

            appsToUpdate.add(new Application__c(
                Id = app.Id,
                Status__c = 'Accepted',
                Match_Score__c = computedScore,
                Rejection_Reason__c = null
            ));

            if (String.isNotBlank(dev.Email__c)) {
                emailRequests.add(buildAcceptedEmail(app, proj, dev, computedScore));
            }
            emailRequests.add(SkilloraEmailNotification.buildAdminRequest(
                'Admin - Application Accepted',
                app.Id,
                'Skillora Admin - Application Accepted: ' + proj.Name,
                'Application ' + app.Name + ' has been ACCEPTED under FCFS.\n' +
                'Developer: ' + dev.Name + ' (' + dev.Developer_ID__c + ')\n' +
                'Project: ' + proj.Name + ' (' + currentMembers + '/' + teamSize + ' filled)\n' +
                'Match Score: ' + SkilloraEmailNotification.safeStr(computedScore) + '%'
            ));
        }

        if (!projectsToUpdate.isEmpty()) {
            update projectsToUpdate.values();
        }
        if (!developersToUpdate.isEmpty()) {
            update developersToUpdate;
        }
        if (!appsToUpdate.isEmpty()) {
            update appsToUpdate;
        }

        // Ensure team & team member creation runs immediately for all accepted apps
        // (including apps inserted directly as Accepted); processedTeamCreationAppIds prevents duplicates.
        List<Application__c> acceptedForTeams = new List<Application__c>();
        Map<Id, Application__c> orderedById = new Map<Id, Application__c>(orderedApps);
        for (Application__c updatedApp : appsToUpdate) {
            if (updatedApp.Status__c == 'Accepted') {
                Application__c fullApp = orderedById.get(updatedApp.Id);
                if (fullApp != null) {
                    fullApp.Status__c = 'Accepted';
                    fullApp.Match_Score__c = updatedApp.Match_Score__c;
                    acceptedForTeams.add(fullApp);
                }
            }
        }
        if (!acceptedForTeams.isEmpty()) {
            SkilloraApplicationHandler.createTeamMembers(acceptedForTeams);
        }

        if (!emailRequests.isEmpty()) {
            SkilloraEmailNotification.sendBulk(emailRequests);
        }
    }

    /**
     * Handles manual status updates on Application__c (e.g., Accepted/Rejected from UI).
     */
    public static void handleStatusChangeEmails(
        List<Application__c> newlyAccepted,
        List<Application__c> newlyRejected
    ) {
        Set<Id> allAppIds = new Set<Id>();
        if (newlyAccepted != null) {
            for (Application__c a : newlyAccepted) allAppIds.add(a.Id);
        }
        if (newlyRejected != null) {
            for (Application__c a : newlyRejected) allAppIds.add(a.Id);
        }
        if (allAppIds.isEmpty()) {
            return;
        }

        Map<Id, Application__c> fullApps = new Map<Id, Application__c>([
            SELECT Id, Name, Status__c, Match_Score__c, Rejection_Reason__c,
                   Project__c, Project__r.Name, Project__r.Deadline__c,
                   Developer__c, Developer__r.Name, Developer__r.Developer_ID__c, Developer__r.Email__c
            FROM Application__c
            WHERE Id IN :allAppIds
        ]);

        List<SkilloraEmailNotification.EmailRequest> reqs =
            new List<SkilloraEmailNotification.EmailRequest>();

        if (newlyAccepted != null) {
            for (Application__c a : newlyAccepted) {
                Application__c full = fullApps.get(a.Id);
                if (full != null && full.Developer__r != null && String.isNotBlank(full.Developer__r.Email__c)) {
                    reqs.add(buildAcceptedEmail(full, full.Project__r, full.Developer__r, full.Match_Score__c));
                }
            }
        }
        if (newlyRejected != null) {
            for (Application__c a : newlyRejected) {
                Application__c full = fullApps.get(a.Id);
                if (full != null && full.Developer__r != null && String.isNotBlank(full.Developer__r.Email__c)) {
                    String reason = String.isNotBlank(full.Rejection_Reason__c)
                        ? full.Rejection_Reason__c
                        : 'Application could not be accommodated.';
                    reqs.add(buildRejectedEmail(full, full.Project__r, full.Developer__r, reason));
                }
            }
        }
        SkilloraEmailNotification.sendBulk(reqs);
    }

    private static String validateAllocation(
        Application__c app,
        Project__c proj,
        Developer__c dev,
        Boolean projectHasSkills,
        Decimal computedScore,
        Map<Id, Set<Id>> ongoingByDev,
        Map<Id, Set<Id>> acceptedDevsByProject,
        Set<Id> allocatedInBatchDevs
    ) {
        if (proj == null || dev == null) {
            return 'Invalid Project or Developer reference.';
        }

        // Check duplicate membership first
        if (
            acceptedDevsByProject.containsKey(proj.Id) &&
            acceptedDevsByProject.get(proj.Id).contains(dev.Id)
        ) {
            return 'Developer is already allocated to this project.';
        }

        // Check capacity before Claimed status so excess FCFS applicants get an accurate reason
        Integer teamSize = (proj.Team_Size__c == null || proj.Team_Size__c < 1)
            ? 1
            : proj.Team_Size__c.intValue();
        Integer currentMembers = acceptedDevsByProject.containsKey(proj.Id)
            ? acceptedDevsByProject.get(proj.Id).size()
            : 0;
        if (currentMembers >= teamSize) {
            return 'Project team has already reached full capacity (' + teamSize + ').';
        }

        if (proj.Status__c != 'Open' && proj.Status__c != 'Team Formation') {
            return 'Project is not open for allocation (current status: ' + proj.Status__c + ').';
        }
        if (dev.Profile_Status__c != 'Active') {
            return 'Developer profile status is ' + dev.Profile_Status__c + ' (must be Active).';
        }
        if (dev.Availability__c != 'Available' || allocatedInBatchDevs.contains(dev.Id)) {
            return 'Developer is not Available for new assignment.';
        }

        // Check ongoing projects excluding this project
        if (ongoingByDev.containsKey(dev.Id)) {
            for (Id otherProjectId : ongoingByDev.get(dev.Id)) {
                if (otherProjectId != proj.Id) {
                    return 'Developer is already assigned to another ongoing project.';
                }
            }
        }

        // Skill eligibility check (enforced whenever project specifies required skills)
        if (projectHasSkills && (computedScore == null || computedScore <= 0)) {
            return 'Developer does not match any required skills for this project.';
        }

        return null;
    }

    private static void addToSetMap(Map<Id, Set<Id>> target, Id key, Id value) {
        if (key == null || value == null) return;
        if (!target.containsKey(key)) {
            target.put(key, new Set<Id>());
        }
        target.get(key).add(value);
    }

    private static SkilloraEmailNotification.EmailRequest buildSubmittedEmail(
        Application__c app, Project__c proj, Developer__c dev, Decimal score
    ) {
        Map<String, String> tokens = new Map<String, String>{
            'DEVELOPER_NAME'     => SkilloraEmailNotification.safeStr(dev.Name),
            'APPLICATION_NAME'   => SkilloraEmailNotification.safeStr(app.Name),
            'PROJECT_NAME'       => SkilloraEmailNotification.safeStr(proj.Name),
            'APPLIED_DATE'       => SkilloraEmailNotification.formatDate(app.Applied_Date__c),
            'MATCH_SCORE'        => score == null ? 'N/A' : String.valueOf(score),
            'APPLICATION_STATUS' => 'Pending FCFS Review'
        };
        SkilloraEmailNotification.EmailRequest req = new SkilloraEmailNotification.EmailRequest(
            dev.Email__c,
            SkilloraEmailNotification.TPL_APP_SUBMITTED,
            'Application Submitted',
            app.Id,
            tokens
        );
        req.fallbackSubject = 'Skillora - Application Received for ' + proj.Name;
        req.fallbackBody = 'Hello ' + dev.Name + ',\n\nYour application ' + app.Name + ' for ' + proj.Name + ' has been received.';
        return req;
    }

    private static SkilloraEmailNotification.EmailRequest buildAcceptedEmail(
        Application__c app, Project__c proj, Developer__c dev, Decimal score
    ) {
        Map<String, String> tokens = new Map<String, String>{
            'DEVELOPER_NAME'   => SkilloraEmailNotification.safeStr(dev.Name),
            'DEVELOPER_ID'     => SkilloraEmailNotification.safeStr(dev.Developer_ID__c),
            'APPLICATION_NAME' => SkilloraEmailNotification.safeStr(app.Name),
            'PROJECT_NAME'     => SkilloraEmailNotification.safeStr(proj.Name),
            'PROJECT_DEADLINE' => SkilloraEmailNotification.formatDate(proj.Deadline__c),
            'MATCH_SCORE'      => score == null ? 'N/A' : String.valueOf(score)
        };
        SkilloraEmailNotification.EmailRequest req = new SkilloraEmailNotification.EmailRequest(
            dev.Email__c,
            SkilloraEmailNotification.TPL_APP_ACCEPTED,
            'Application Accepted',
            app.Id,
            tokens
        );
        req.fallbackSubject = 'Skillora - Application Accepted for ' + proj.Name;
        req.fallbackBody = 'Congratulations ' + dev.Name + ',\n\nYour application for ' + proj.Name + ' has been ACCEPTED.';
        return req;
    }

    private static SkilloraEmailNotification.EmailRequest buildRejectedEmail(
        Application__c app, Project__c proj, Developer__c dev, String reason
    ) {
        Map<String, String> tokens = new Map<String, String>{
            'DEVELOPER_NAME'   => SkilloraEmailNotification.safeStr(dev.Name),
            'APPLICATION_NAME' => SkilloraEmailNotification.safeStr(app.Name),
            'PROJECT_NAME'     => SkilloraEmailNotification.safeStr(proj.Name),
            'REJECTION_REASON' => SkilloraEmailNotification.safeStr(reason)
        };
        SkilloraEmailNotification.EmailRequest req = new SkilloraEmailNotification.EmailRequest(
            dev.Email__c,
            SkilloraEmailNotification.TPL_APP_REJECTED,
            'Application Rejected',
            app.Id,
            tokens
        );
        req.fallbackSubject = 'Skillora - Application Update for ' + proj.Name;
        req.fallbackBody = 'Hello ' + dev.Name + ',\n\nYour application for ' + proj.Name + ' could not be accepted.\nReason: ' + reason;
        return req;
    }

    @TestVisible
    private static void resetTestState() {
        processedClaimAppIds.clear();
    }
}
