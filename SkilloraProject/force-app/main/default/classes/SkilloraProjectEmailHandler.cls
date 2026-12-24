public with sharing class SkilloraProjectEmailHandler {

    // Legacy single-project entry point (delegates to bulk method)
    public static void sendProjectNotification(Id projectId) {
        if (projectId == null) {
            return;
        }
        sendProjectNotifications(new Set<Id>{ projectId });
    }

    /**
     * Bulkified notification when one or more projects become Open.
     * Only notifies Active, Available, eligible developers with matchScore > 0 and no ongoing project.
     * Also sends an admin notification to sshreyans75@gmail.com.
     */
    public static void sendProjectNotifications(Set<Id> projectIds) {
        if (projectIds == null || projectIds.isEmpty()) {
            return;
        }

        Map<Id, Project__c> openProjects = new Map<Id, Project__c>([
            SELECT Id, Name, Description__c, Category__c, Team_Size__c, Deadline__c, Status__c
            FROM Project__c
            WHERE Id IN :projectIds
            AND Status__c = 'Open'
        ]);

        if (openProjects.isEmpty()) {
            return;
        }

        // Load required skill names per project in bulk for email content
        Map<Id, List<String>> skillNamesByProject = new Map<Id, List<String>>();
        for (Project_Skill__c ps : [
            SELECT Project__c, Skill__r.Name
            FROM Project_Skill__c
            WHERE Project__c IN :openProjects.keySet()
            AND Skill__c != null
            ORDER BY Skill__r.Name ASC
        ]) {
            if (ps.Skill__r == null || String.isBlank(ps.Skill__r.Name)) {
                continue;
            }
            if (!skillNamesByProject.containsKey(ps.Project__c)) {
                skillNamesByProject.put(ps.Project__c, new List<String>());
            }
            List<String> names = skillNamesByProject.get(ps.Project__c);
            if (!names.contains(ps.Skill__r.Name)) {
                names.add(ps.Skill__r.Name);
            }
        }

        Set<String> projectIdStrings = new Set<String>();
        for (Id pId : openProjects.keySet()) {
            projectIdStrings.add(String.valueOf(pId));
        }

        // Persistent cross-transaction deduplication via Email_Log__c.
        // Ensures adding multiple Project_Skill__c records sequentially never emails
        // the same developer (or admin) twice for the same Open project.
        // Only Status__c = 'Sent' records block resending so transient failures can retry.
        Set<String> alreadySentKeys = new Set<String>();
        for (Email_Log__c logRec : [
            SELECT Email_Type__c, Related_Record_Id__c, Recipient__c
            FROM Email_Log__c
            WHERE Related_Record_Id__c IN :projectIdStrings
            AND Email_Type__c IN ('Project Notification', 'Admin - Project Open')
            AND Status__c = 'Sent'
            AND Recipient__c != null
        ]) {
            alreadySentKeys.add(
                logRec.Email_Type__c + '|' +
                logRec.Related_Record_Id__c + '|' +
                logRec.Recipient__c.trim().toLowerCase()
            );
        }

        Map<Id, List<SkilloraMatchingController.DeveloperMatch>> matchesByProject =
            SkilloraMatchingController.getMatchesByProject(openProjects.keySet());

        List<SkilloraEmailNotification.EmailRequest> requests =
            new List<SkilloraEmailNotification.EmailRequest>();

        for (Id projectId : openProjects.keySet()) {
            Project__c proj = openProjects.get(projectId);
            String projIdStr = String.valueOf(proj.Id);
            List<SkilloraMatchingController.DeveloperMatch> matches = matchesByProject.get(projectId);
            Integer eligibleNotified = 0;

            if (matches != null) {
                for (SkilloraMatchingController.DeveloperMatch m : matches) {
                    if (
                        m.isEligible == true &&
                        m.matchScore > 0 &&
                        String.isNotBlank(m.email)
                    ) {
                        String devDedupKey = 'Project Notification|' + projIdStr + '|' +
                            m.email.trim().toLowerCase();
                        if (alreadySentKeys.contains(devDedupKey)) {
                            continue;
                        }
                        alreadySentKeys.add(devDedupKey);

                        String projDesc = String.isNotBlank(proj.Description__c)
                            ? proj.Description__c.trim()
                            : 'See project details in Skillora.';
                        String reqSkillsStr = skillNamesByProject.containsKey(proj.Id)
                            ? String.join(skillNamesByProject.get(proj.Id), ', ')
                            : 'See project requirements in Skillora.';

                        Map<String, String> tokens = new Map<String, String>{
                            'DEVELOPER_NAME'      => SkilloraEmailNotification.safeStr(m.developerName),
                            'PROJECT_NAME'        => SkilloraEmailNotification.safeStr(proj.Name),
                            'PROJECT_DESCRIPTION' => projDesc,
                            'PROJECT_CATEGORY'    => SkilloraEmailNotification.safeStr(proj.Category__c),
                            'REQUIRED_SKILLS'     => reqSkillsStr,
                            'TEAM_SIZE'           => SkilloraEmailNotification.safeStr(proj.Team_Size__c),
                            'PROJECT_DEADLINE'    => SkilloraEmailNotification.formatDate(proj.Deadline__c),
                            'MATCH_SCORE'         => String.valueOf(m.matchScore)
                        };

                        SkilloraEmailNotification.EmailRequest req =
                            new SkilloraEmailNotification.EmailRequest(
                                m.email,
                                SkilloraEmailNotification.TPL_PROJECT_NOTIFY,
                                'Project Notification',
                                proj.Id,
                                tokens
                            );
                        req.fallbackSubject = 'Skillora - New Project Available: ' + proj.Name;
                        req.fallbackBody =
                            'Hello ' + m.developerName + ',\n\n' +
                            'A new project matching your skills (' + proj.Name + ') is open on Skillora.\n' +
                            'Description: ' + projDesc + '\n' +
                            'Required Skills: ' + reqSkillsStr + '\n' +
                            'Team Size: ' + SkilloraEmailNotification.safeStr(proj.Team_Size__c) + '\n' +
                            'Match Score: ' + m.matchScore + '%\n' +
                            'Deadline: ' + SkilloraEmailNotification.formatDate(proj.Deadline__c) + '\n\n' +
                            'How to Apply: Open Skillora -> Projects -> "' + proj.Name + '" -> Workspace -> Skill Matching.\n' +
                            'Allocation follows FCFS — apply early!';
                        requests.add(req);
                        eligibleNotified++;
                    }
                }
            }

            // Admin summary notification (sent once per project open; works even if 0 developers match)
            String adminDedupKey = 'Admin - Project Open|' + projIdStr + '|' +
                SkilloraEmailNotification.ADMIN_EMAIL.trim().toLowerCase();
            if (!alreadySentKeys.contains(adminDedupKey)) {
                alreadySentKeys.add(adminDedupKey);
                String adminBody =
                    'Project "' + proj.Name + '" is now Open.\n' +
                    'Category: ' + SkilloraEmailNotification.safeStr(proj.Category__c) + '\n' +
                    'Team Size: ' + SkilloraEmailNotification.safeStr(proj.Team_Size__c) + '\n' +
                    'Deadline: ' + SkilloraEmailNotification.formatDate(proj.Deadline__c) + '\n' +
                    'Eligible Developers Notified: ' + eligibleNotified;
                if (eligibleNotified == 0) {
                    adminBody += '\nNote: If required skills are added later, matching eligible developers will be notified automatically.';
                }
                requests.add(SkilloraEmailNotification.buildAdminRequest(
                    'Admin - Project Open',
                    proj.Id,
                    'Skillora Admin - Project Opened: ' + proj.Name,
                    adminBody
                ));
            }
        }

        SkilloraEmailNotification.sendBulk(requests);
    }

    /**
     * Bulkified notification when one or more projects are marked Completed.
     * Notifies all active team members, assigned developer, and admin.
     */
    public static void sendProjectCompletionNotifications(Set<Id> projectIds) {
        if (projectIds == null || projectIds.isEmpty()) {
            return;
        }

        Map<Id, Project__c> projects = new Map<Id, Project__c>([
            SELECT Id, Name, Category__c, Deadline__c,
                   Assigned_Developer__c, Assigned_Developer__r.Name, Assigned_Developer__r.Email__c
            FROM Project__c
            WHERE Id IN :projectIds
        ]);

        Map<Id, List<Team_Member__c>> membersByProject = new Map<Id, List<Team_Member__c>>();
        for (Team_Member__c tm : [
            SELECT Id, Team__r.Project__c,
                   Developer__c, Developer__r.Name, Developer__r.Email__c
            FROM Team_Member__c
            WHERE Team__r.Project__c IN :projectIds
            AND Status__c IN ('Active', 'Invited')
            AND Developer__c != null
        ]) {
            Id pId = tm.Team__r.Project__c;
            if (!membersByProject.containsKey(pId)) {
                membersByProject.put(pId, new List<Team_Member__c>());
            }
            membersByProject.get(pId).add(tm);
        }

        List<SkilloraEmailNotification.EmailRequest> requests =
            new List<SkilloraEmailNotification.EmailRequest>();

        for (Id pId : projects.keySet()) {
            Project__c proj = projects.get(pId);
            Set<Id> notifiedDevIds = new Set<Id>();

            if (membersByProject.containsKey(pId)) {
                for (Team_Member__c tm : membersByProject.get(pId)) {
                    if (notifiedDevIds.contains(tm.Developer__c)) {
                        continue;
                    }
                    notifiedDevIds.add(tm.Developer__c);
                    if (String.isNotBlank(tm.Developer__r.Email__c)) {
                        requests.add(buildCompletionRequest(proj, tm.Developer__r.Name, tm.Developer__r.Email__c));
                    }
                }
            }

            if (
                proj.Assigned_Developer__c != null &&
                !notifiedDevIds.contains(proj.Assigned_Developer__c) &&
                String.isNotBlank(proj.Assigned_Developer__r.Email__c)
            ) {
                requests.add(buildCompletionRequest(
                    proj,
                    proj.Assigned_Developer__r.Name,
                    proj.Assigned_Developer__r.Email__c
                ));
                notifiedDevIds.add(proj.Assigned_Developer__c);
            }

            requests.add(SkilloraEmailNotification.buildAdminRequest(
                'Admin - Project Completed',
                proj.Id,
                'Skillora Admin - Project Completed: ' + proj.Name,
                'Project "' + proj.Name + '" has been marked Completed.\n' +
                'Team members notified: ' + notifiedDevIds.size() + '\n' +
                'Developer availability has been refreshed.'
            ));
        }

        SkilloraEmailNotification.sendBulk(requests);
    }

    private static SkilloraEmailNotification.EmailRequest buildCompletionRequest(
        Project__c proj,
        String devName,
        String devEmail
    ) {
        Map<String, String> tokens = new Map<String, String>{
            'DEVELOPER_NAME'   => SkilloraEmailNotification.safeStr(devName),
            'PROJECT_NAME'     => SkilloraEmailNotification.safeStr(proj.Name),
            'PROJECT_CATEGORY' => SkilloraEmailNotification.safeStr(proj.Category__c),
            'PROJECT_DEADLINE' => SkilloraEmailNotification.formatDate(proj.Deadline__c)
        };
        SkilloraEmailNotification.EmailRequest req = new SkilloraEmailNotification.EmailRequest(
            devEmail,
            SkilloraEmailNotification.TPL_PROJECT_COMPLETED,
            'Project Completed',
            proj.Id,
            tokens
        );
        req.fallbackSubject = 'Skillora - Project Completed: ' + proj.Name;
        req.fallbackBody =
            'Hello ' + devName + ',\n\n' +
            'Project "' + proj.Name + '" has been marked Completed.\n' +
            'Your availability has been re-evaluated automatically.';
        return req;
    }
}
