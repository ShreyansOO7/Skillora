public with sharing class SkilloraApplicationHandler {

    // Guard against duplicate processing of the same application within a transaction
    @TestVisible
    private static Set<Id> processedTeamCreationAppIds = new Set<Id>();

    /**
     * Automatically creates/reuses Team__c, creates Team_Member__c (enforcing capacity
     * and preventing duplicates), marks developers Unavailable, and dispatches Team
     * Allocation emails.
     */
    public static void createTeamMembers(List<Application__c> applications) {
        if (applications == null || applications.isEmpty()) {
            return;
        }

        List<Application__c> toProcess = new List<Application__c>();
        Set<Id> projectIds = new Set<Id>();
        Set<Id> developerIds = new Set<Id>();

        for (Application__c app : applications) {
            if (app.Id != null && processedTeamCreationAppIds.contains(app.Id)) {
                continue;
            }
            if (app.Project__c != null && app.Developer__c != null) {
                toProcess.add(app);
                projectIds.add(app.Project__c);
                developerIds.add(app.Developer__c);
            }
        }

        if (toProcess.isEmpty()) {
            return;
        }

        // Lock projects in sorted order to avoid race conditions exceeding team capacity
        List<Id> sortedProjectIds = new List<Id>(projectIds);
        sortedProjectIds.sort();
        Map<Id, Project__c> projects = new Map<Id, Project__c>([
            SELECT Id, Name, Team_Size__c, Deadline__c, Assigned_Developer__c, Status__c
            FROM Project__c
            WHERE Id IN :sortedProjectIds
            FOR UPDATE
        ]);

        Map<Id, Developer__c> developers = new Map<Id, Developer__c>([
            SELECT Id, Name, Developer_ID__c, Email__c, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Id IN :developerIds
        ]);

        // Load existing teams per project
        Map<Id, Team__c> projectTeams = new Map<Id, Team__c>();
        for (Team__c team : [
            SELECT Id, Name, Project__c, Status__c, Team_Lead__c, Team_Lead__r.Name, Formation_Date__c
            FROM Team__c
            WHERE Project__c IN :projectIds
            ORDER BY CreatedDate ASC
        ]) {
            if (!projectTeams.containsKey(team.Project__c)) {
                projectTeams.put(team.Project__c, team);
            }
        }

        // Create teams where missing
        List<Team__c> teamsToCreate = new List<Team__c>();
        Map<Id, Id> firstDevByProject = new Map<Id, Id>();
        for (Application__c app : toProcess) {
            if (!firstDevByProject.containsKey(app.Project__c)) {
                firstDevByProject.put(app.Project__c, app.Developer__c);
            }
        }

        for (Id projectId : projectIds) {
            if (!projectTeams.containsKey(projectId)) {
                Project__c proj = projects.get(projectId);
                String teamName = proj != null ? (proj.Name + ' Team') : 'Project Team';
                if (teamName.length() > 80) {
                    teamName = teamName.substring(0, 75) + ' Team';
                }
                Team__c newTeam = new Team__c(
                    Name = teamName,
                    Project__c = projectId,
                    Team_Lead__c = firstDevByProject.get(projectId),
                    Status__c = 'Forming',
                    Formation_Date__c = Date.today(),
                    Team_Description__c = proj != null
                        ? 'Auto-allocated team for project: ' + proj.Name
                        : 'Auto-allocated project team'
                );
                teamsToCreate.add(newTeam);
            }
        }

        if (!teamsToCreate.isEmpty()) {
            insert teamsToCreate;
            for (Team__c team : teamsToCreate) {
                projectTeams.put(team.Project__c, team);
            }
        }

        // Load existing active team members for duplicate & capacity checks
        Set<Id> teamIds = new Set<Id>();
        for (Team__c team : projectTeams.values()) {
            teamIds.add(team.Id);
        }

        Set<String> existingMemberKeys = new Set<String>();
        Map<Id, Integer> activeCountByTeam = new Map<Id, Integer>();

        for (Team_Member__c tm : [
            SELECT Id, Team__c, Developer__c, Status__c
            FROM Team_Member__c
            WHERE Team__c IN :teamIds
        ]) {
            String key = tm.Team__c + '-' + tm.Developer__c;
            existingMemberKeys.add(key);
            if (tm.Status__c == 'Active' || tm.Status__c == 'Invited') {
                Integer current = activeCountByTeam.containsKey(tm.Team__c)
                    ? activeCountByTeam.get(tm.Team__c)
                    : 0;
                activeCountByTeam.put(tm.Team__c, current + 1);
            }
        }

        List<Team_Member__c> membersToCreate = new List<Team_Member__c>();
        Map<Id, Team__c> teamsToActivate = new Map<Id, Team__c>();
        Set<Id> developersToMarkUnavailable = new Set<Id>();
        List<SkilloraEmailNotification.EmailRequest> emailRequests =
            new List<SkilloraEmailNotification.EmailRequest>();

        for (Application__c app : toProcess) {
            if (app.Id != null) {
                processedTeamCreationAppIds.add(app.Id);
            }

            Project__c proj = projects.get(app.Project__c);
            Team__c team = projectTeams.get(app.Project__c);
            Developer__c dev = developers.get(app.Developer__c);
            if (proj == null || team == null || dev == null) {
                continue;
            }

            String key = team.Id + '-' + dev.Id;
            if (existingMemberKeys.contains(key)) {
                continue;
            }

            Integer capacity = (proj.Team_Size__c == null || proj.Team_Size__c < 1)
                ? 1
                : proj.Team_Size__c.intValue();
            Integer currentCount = activeCountByTeam.containsKey(team.Id)
                ? activeCountByTeam.get(team.Id)
                : 0;

            // Hard capacity guard
            if (currentCount >= capacity) {
                continue;
            }

            String role = (team.Team_Lead__c == dev.Id || currentCount == 0)
                ? 'Team Lead'
                : 'Backend Developer';

            Team_Member__c member = new Team_Member__c(
                Team__c = team.Id,
                Developer__c = dev.Id,
                Joined_Date__c = Date.today(),
                Status__c = 'Active',
                Role__c = role,
                Match_Score__c = app.Match_Score__c
            );

            membersToCreate.add(member);
            existingMemberKeys.add(key);
            currentCount++;
            activeCountByTeam.put(team.Id, currentCount);
            developersToMarkUnavailable.add(dev.Id);

            Team__c teamPatch = null;
            if (team.Team_Lead__c == null) {
                team.Team_Lead__c = dev.Id;
                teamPatch = new Team__c(Id = team.Id, Team_Lead__c = dev.Id);
            }
            if (currentCount >= capacity && team.Status__c != 'Active') {
                team.Status__c = 'Active';
                if (teamPatch == null) {
                    teamPatch = new Team__c(Id = team.Id);
                }
                teamPatch.Status__c = 'Active';
            }
            if (teamPatch != null) {
                teamsToActivate.put(team.Id, teamPatch);
            }

            // Prepare Team Allocation email
            if (String.isNotBlank(dev.Email__c)) {
                String leadName = '';
                if (team.Team_Lead__c != null && developers.containsKey(team.Team_Lead__c)) {
                    leadName = developers.get(team.Team_Lead__c).Name;
                } else if (team.Team_Lead__r != null) {
                    leadName = team.Team_Lead__r.Name;
                }

                Map<String, String> tokens = new Map<String, String>{
                    'DEVELOPER_NAME'   => SkilloraEmailNotification.safeStr(dev.Name),
                    'DEVELOPER_ID'     => SkilloraEmailNotification.safeStr(dev.Developer_ID__c),
                    'PROJECT_NAME'     => SkilloraEmailNotification.safeStr(proj.Name),
                    'TEAM_NAME'        => SkilloraEmailNotification.safeStr(team.Name),
                    'TEAM_LEAD_NAME'   => SkilloraEmailNotification.safeStr(leadName),
                    'MEMBER_ROLE'      => role,
                    'JOINED_DATE'      => SkilloraEmailNotification.formatDate(Date.today()),
                    'PROJECT_DEADLINE' => SkilloraEmailNotification.formatDate(proj.Deadline__c)
                };
                SkilloraEmailNotification.EmailRequest req =
                    new SkilloraEmailNotification.EmailRequest(
                        dev.Email__c,
                        SkilloraEmailNotification.TPL_TEAM_ALLOCATION,
                        'Team Allocation',
                        team.Id,
                        tokens
                    );
                req.fallbackSubject = 'Skillora - Team Allocation Confirmed: ' + team.Name;
                req.fallbackBody =
                    'Hello ' + dev.Name + ',\n\n' +
                    'You have been allocated to team "' + team.Name + '" for project "' + proj.Name + '".\n' +
                    'Role: ' + role + '\nJoined Date: ' + Date.today();
                emailRequests.add(req);
            }
        }

        if (!membersToCreate.isEmpty()) {
            insert membersToCreate;
        }
        if (!teamsToActivate.isEmpty()) {
            update teamsToActivate.values();
        }
        if (!developersToMarkUnavailable.isEmpty()) {
            SkilloraAvailabilityService.markDevelopersUnavailable(developersToMarkUnavailable);
        }
        if (!emailRequests.isEmpty()) {
            SkilloraEmailNotification.sendBulk(emailRequests);
        }
    }

    @TestVisible
    private static void resetTestState() {
        processedTeamCreationAppIds.clear();
    }
}
