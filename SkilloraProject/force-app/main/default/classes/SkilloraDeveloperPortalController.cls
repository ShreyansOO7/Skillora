public with sharing class SkilloraDeveloperPortalController {

    private static final Set<String> VALID_AVAILABILITIES = new Set<String>{
        'Available', 'Partially Available', 'Busy', 'Unavailable'
    };

    private static final Set<String> VALID_EXP_LEVELS = new Set<String>{
        'Beginner', 'Intermediate', 'Advanced', 'Expert'
    };

    private static final Set<String> VALID_TASK_STATUSES = new Set<String>{
        'Not Started', 'In Progress', 'Blocked', 'Completed'
    };

    /**
     * Checks whether the running user is a Skillora Admin / Project Manager / System Administrator.
     */
    public static Boolean isAdminOrManager() {
        List<User> uList = [
            SELECT Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        if (!uList.isEmpty() && uList[0].Profile != null && uList[0].Profile.Name == 'System Administrator') {
            return true;
        }
        Integer permCount = [
            SELECT COUNT()
            FROM PermissionSetAssignment
            WHERE AssigneeId = :UserInfo.getUserId()
            AND PermissionSet.Name IN ('Skillora_Admin', 'Skillora_Project_Manager')
        ];
        return permCount > 0;
    }

    /**
     * Resolves the running user's Developer__c record matched by Email__c = UserInfo.getUserEmail().
     * Returns null if none found.
     */
    public static Id findCurrentUserDeveloperId() {
        String email = UserInfo.getUserEmail();
        if (String.isBlank(email)) {
            return null;
        }
        List<Developer__c> devs = [
            SELECT Id
            FROM Developer__c
            WHERE Email__c = :email
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];
        return devs.isEmpty() ? null : devs[0].Id;
    }

    @AuraEnabled(cacheable=true)
    public static UserAccessContext getCurrentUserAccess() {
        UserAccessContext ctx = new UserAccessContext();
        ctx.userId = UserInfo.getUserId();
        ctx.userName = UserInfo.getName();
        ctx.userEmail = UserInfo.getUserEmail();
        ctx.isAdmin = isAdminOrManager();

        List<User> uList = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        ctx.profileName = (!uList.isEmpty() && uList[0].Profile != null) ? uList[0].Profile.Name : '';

        ctx.linkedDeveloperId = findCurrentUserDeveloperId();
        ctx.availableDeveloperOptions = new List<DevOption>();

        if (ctx.isAdmin) {
            for (Developer__c d : [
                SELECT Id, Name, Developer_ID__c, Availability__c, Profile_Status__c
                FROM Developer__c
                ORDER BY Profile_Status__c ASC, CreatedDate DESC
                LIMIT 100
            ]) {
                DevOption opt = new DevOption();
                opt.value = d.Id;
                opt.label = d.Name + (String.isNotBlank(d.Developer_ID__c) ? ' (' + d.Developer_ID__c + ')' : '');
                opt.availability = d.Availability__c;
                ctx.availableDeveloperOptions.add(opt);
            }
            if (ctx.linkedDeveloperId == null && !ctx.availableDeveloperOptions.isEmpty()) {
                ctx.linkedDeveloperId = (Id) ctx.availableDeveloperOptions[0].value;
            }
        }
        return ctx;
    }

    @AuraEnabled(cacheable=true)
    public static PortalData getDeveloperPortalData(Id developerId) {
        Boolean isAdmin = isAdminOrManager();
        Id targetDevId = developerId;

        if (!isAdmin) {
            Id ownDevId = findCurrentUserDeveloperId();
            if (ownDevId == null) {
                throw new AuraHandledException('No Developer profile is linked to your email address. Contact your Skillora administrator.');
            }
            if (targetDevId != null && targetDevId != ownDevId) {
                throw new AuraHandledException('Access denied: You can only view your own Developer Portal.');
            }
            targetDevId = ownDevId;
        } else if (targetDevId == null) {
            targetDevId = findCurrentUserDeveloperId();
        }

        if (targetDevId == null) {
            return new PortalData();
        }

        List<Developer__c> devs = [
            SELECT Id, Name, Developer_ID__c, Email__c, Phone__c, Bio__c,
                   Experience_Level__c, Years_of_Experience__c, Rating__c,
                   Profile_Status__c, Availability__c,
                   GitHub_URL__c, LinkedIn_URL__c, Portfolio_URL__c,
                   CreatedDate
            FROM Developer__c
            WHERE Id = :targetDevId
            LIMIT 1
        ];
        if (devs.isEmpty()) {
            throw new AuraHandledException('Developer profile not found.');
        }

        Developer__c dev = devs[0];
        PortalData data = new PortalData();
        data.hasProfile = true;
        data.isAdminPreview = isAdmin;
        data.profile = toProfile(dev);

        // 1. Skills
        data.skills = new List<DevSkillItem>();
        Set<Id> devSkillIds = new Set<Id>();
        for (Developer_Skill__c ds : [
            SELECT Id, Name, Skill__c, Skill__r.Name, Skill__r.Category__c,
                   Experience_Level__c, Years_of_Experience__c, Certified__c, Last_Used__c
            FROM Developer_Skill__c
            WHERE Developer__c = :dev.Id
            ORDER BY Skill__r.Name ASC
        ]) {
            DevSkillItem si = new DevSkillItem();
            si.id = ds.Id;
            si.skillId = ds.Skill__c;
            si.skillName = ds.Skill__r != null ? ds.Skill__r.Name : '';
            si.category = (ds.Skill__r != null && String.isNotBlank(ds.Skill__r.Category__c)) ? ds.Skill__r.Category__c : 'Other';
            si.experienceLevel = ds.Experience_Level__c;
            si.yearsOfExperience = ds.Years_of_Experience__c;
            si.certified = ds.Certified__c == true;
            si.lastUsed = ds.Last_Used__c;
            data.skills.add(si);
            devSkillIds.add(ds.Skill__c);
        }

        // Compute profile completion score + checklist
        computeProfileCompletion(dev, data.skills.size(), data);

        // 2. Applications
        data.applications = new List<AppItem>();
        Set<Id> appliedProjectIds = new Set<Id>();
        for (Application__c app : [
            SELECT Id, Name, Project__c, Project__r.Name, Project__r.Category__c,
                   Project__r.Deadline__c, Project__r.Status__c,
                   Status__c, Match_Score__c, Applied_Date__c, Submission_Timestamp__c,
                   Rejection_Reason__c, Cover_Message__c
            FROM Application__c
            WHERE Developer__c = :dev.Id
            ORDER BY CreatedDate DESC
        ]) {
            AppItem ai = new AppItem();
            ai.id = app.Id;
            ai.name = app.Name;
            ai.projectId = app.Project__c;
            ai.projectName = app.Project__r != null ? app.Project__r.Name : '';
            ai.projectCategory = app.Project__r != null ? app.Project__r.Category__c : '';
            ai.projectDeadline = app.Project__r != null ? app.Project__r.Deadline__c : null;
            ai.projectStatus = app.Project__r != null ? app.Project__r.Status__c : '';
            ai.status = app.Status__c;
            ai.matchScore = app.Match_Score__c;
            ai.appliedDate = app.Applied_Date__c;
            ai.submissionTimestamp = app.Submission_Timestamp__c;
            ai.rejectionReason = app.Rejection_Reason__c;
            ai.coverMessage = app.Cover_Message__c;
            data.applications.add(ai);
            if (app.Project__c != null && app.Status__c != 'Withdrawn') {
                appliedProjectIds.add(app.Project__c);
            }
        }

        // 3. Teams & Projects (Ongoing + Completed)
        data.ongoingProjects = new List<AssignedProjectItem>();
        data.completedProjects = new List<AssignedProjectItem>();
        data.teamMemberships = new List<TeamMembershipItem>();
        Set<Id> assignedProjectIds = new Set<Id>();

        for (Team_Member__c tm : [
            SELECT Id, Name, Team__c, Team__r.Name, Team__r.Status__c,
                   Team__r.Project__c, Team__r.Project__r.Name, Team__r.Project__r.Category__c,
                   Team__r.Project__r.Status__c, Team__r.Project__r.Priority__c,
                   Team__r.Project__r.Deadline__c, Team__r.Project__r.Team_Size__c,
                   Team__r.Project__r.Is_Overdue__c, Team__r.Project__r.Days_Remaining__c,
                   Role__c, Joined_Date__c, Match_Score__c, Status__c
            FROM Team_Member__c
            WHERE Developer__c = :dev.Id
            ORDER BY Joined_Date__c DESC NULLS LAST, CreatedDate DESC
        ]) {
            TeamMembershipItem tmi = new TeamMembershipItem();
            tmi.id = tm.Id;
            tmi.memberName = tm.Name;
            tmi.teamId = tm.Team__c;
            tmi.teamName = tm.Team__r != null ? tm.Team__r.Name : '';
            tmi.teamStatus = tm.Team__r != null ? tm.Team__r.Status__c : '';
            tmi.projectId = tm.Team__r != null ? tm.Team__r.Project__c : null;
            tmi.projectName = (tm.Team__r != null && tm.Team__r.Project__r != null) ? tm.Team__r.Project__r.Name : '';
            tmi.role = tm.Role__c;
            tmi.joinDate = tm.Joined_Date__c;
            tmi.matchScore = tm.Match_Score__c;
            tmi.memberStatus = tm.Status__c;
            data.teamMemberships.add(tmi);

            if (tm.Team__r != null && tm.Team__r.Project__c != null && tm.Status__c != 'Removed') {
                Id pId = tm.Team__r.Project__c;
                if (!assignedProjectIds.contains(pId)) {
                    assignedProjectIds.add(pId);
                    AssignedProjectItem pi = new AssignedProjectItem();
                    pi.projectId = pId;
                    pi.projectName = tm.Team__r.Project__r.Name;
                    pi.category = tm.Team__r.Project__r.Category__c;
                    pi.status = tm.Team__r.Project__r.Status__c;
                    pi.priority = tm.Team__r.Project__r.Priority__c;
                    pi.deadline = tm.Team__r.Project__r.Deadline__c;
                    pi.teamSize = tm.Team__r.Project__r.Team_Size__c;
                    pi.isOverdue = tm.Team__r.Project__r.Is_Overdue__c;
                    pi.daysRemaining = tm.Team__r.Project__r.Days_Remaining__c;
                    pi.teamName = tm.Team__r.Name;
                    pi.role = tm.Role__c;
                    if (pi.status == 'Completed' || pi.status == 'Cancelled') {
                        data.completedProjects.add(pi);
                    } else {
                        data.ongoingProjects.add(pi);
                    }
                }
            }
        }

        // 4. Assigned Tasks + Progress Summary
        data.tasks = new List<TaskItem>();
        Integer completedTasks = 0;
        Decimal totalCompletion = 0;
        for (Project_Task__c t : [
            SELECT Id, Name, Project__c, Project__r.Name, Status__c, Priority__c,
                   Start_Date__c, Due_Date__c, Completion__c
            FROM Project_Task__c
            WHERE Assigned_Developer__c = :dev.Id
            ORDER BY Due_Date__c ASC NULLS LAST, CreatedDate DESC
        ]) {
            TaskItem ti = new TaskItem();
            ti.id = t.Id;
            ti.name = t.Name;
            ti.projectId = t.Project__c;
            ti.projectName = t.Project__r != null ? t.Project__r.Name : '';
            ti.status = t.Status__c;
            ti.priority = t.Priority__c;
            ti.startDate = t.Start_Date__c;
            ti.dueDate = t.Due_Date__c;
            ti.completion = t.Completion__c == null ? 0 : t.Completion__c;
            data.tasks.add(ti);
            if (ti.status == 'Completed') {
                completedTasks++;
            }
            totalCompletion += ti.completion;
        }
        data.completedTaskCount = completedTasks;
        data.avgTaskCompletion = data.tasks.isEmpty()
            ? 0
            : Math.round(totalCompletion / Decimal.valueOf(data.tasks.size()));

        // 5. Available Projects Matching Developer Skills (reuses SkilloraMatchingController!)
        data.matchingProjects = new List<MatchingProjectItem>();
        List<Project__c> openProjects = [
            SELECT Id, Name, Description__c, Category__c, Priority__c, Team_Size__c,
                   Deadline__c, Status__c, Budget__c
            FROM Project__c
            WHERE Status__c = 'Open'
            ORDER BY CreatedDate DESC
            LIMIT 25
        ];
        if (!openProjects.isEmpty()) {
            Set<Id> openIds = new Set<Id>();
            for (Project__c op : openProjects) {
                openIds.add(op.Id);
            }
            Map<Id, List<SkilloraMatchingController.DeveloperMatch>> matchMap =
                SkilloraMatchingController.getMatchesByProject(openIds);

            for (Project__c op : openProjects) {
                List<SkilloraMatchingController.DeveloperMatch> listForProj = matchMap.get(op.Id);
                SkilloraMatchingController.DeveloperMatch devMatch = null;
                if (listForProj != null) {
                    for (SkilloraMatchingController.DeveloperMatch dm : listForProj) {
                        if (dm.developerId == dev.Id) {
                            devMatch = dm;
                            break;
                        }
                    }
                }
                MatchingProjectItem mpi = new MatchingProjectItem();
                mpi.projectId = op.Id;
                mpi.projectName = op.Name;
                mpi.description = op.Description__c;
                mpi.category = op.Category__c;
                mpi.priority = op.Priority__c;
                mpi.teamSize = op.Team_Size__c;
                mpi.deadline = op.Deadline__c;
                mpi.status = op.Status__c;
                mpi.budget = op.Budget__c;
                mpi.alreadyApplied = appliedProjectIds.contains(op.Id);
                if (devMatch != null) {
                    mpi.matchScore = devMatch.matchScore;
                    mpi.matchedSkills = devMatch.matchedSkills;
                    mpi.requiredSkills = devMatch.requiredSkills;
                    mpi.matchedSkillNames = devMatch.matchedSkillNames;
                    mpi.isEligible = devMatch.isEligible && !mpi.alreadyApplied;
                    mpi.ineligibilityReason = mpi.alreadyApplied
                        ? 'Already applied to this project'
                        : devMatch.ineligibilityReason;
                } else {
                    mpi.matchScore = 0;
                    mpi.matchedSkills = 0;
                    mpi.requiredSkills = 0;
                    mpi.matchedSkillNames = '';
                    mpi.isEligible = false;
                    mpi.ineligibilityReason = 'No project skills defined yet';
                }
                data.matchingProjects.add(mpi);
            }
            data.matchingProjects.sort(new MatchingProjectComparator());
        }

        // 6. Notifications strictly scoped to this developer's email
        data.notifications = new List<NotificationItem>();
        if (String.isNotBlank(dev.Email__c)) {
            for (Email_Log__c log : [
                SELECT Id, Name, Email_Type__c, Subject__c, Status__c, Error_Message__c,
                       Sent_At__c, CreatedDate, Related_Record_Id__c
                FROM Email_Log__c
                WHERE Recipient__c = :dev.Email__c
                ORDER BY CreatedDate DESC
                LIMIT 20
            ]) {
                NotificationItem ni = new NotificationItem();
                ni.id = log.Id;
                ni.name = log.Name;
                ni.emailType = log.Email_Type__c;
                ni.subject = log.Subject__c;
                ni.status = log.Status__c;
                ni.errorMessage = log.Error_Message__c;
                ni.sentAt = log.Sent_At__c != null ? log.Sent_At__c : log.CreatedDate;
                ni.relatedRecordId = log.Related_Record_Id__c;
                data.notifications.add(ni);
            }
        }

        return data;
    }

    @AuraEnabled
    public static void updateDeveloperProfile(
        Id developerId,
        String phone,
        String bio,
        String experienceLevel,
        Decimal yearsOfExperience,
        String availability,
        String githubUrl,
        String linkedinUrl,
        String portfolioUrl
    ) {
        if (developerId == null) {
            throw new AuraHandledException('Developer ID is required.');
        }
        if (!isAdminOrManager()) {
            Id ownDevId = findCurrentUserDeveloperId();
            if (ownDevId == null || ownDevId != developerId) {
                throw new AuraHandledException('Access denied: You can only edit your own developer profile.');
            }
        }
        if (String.isNotBlank(availability) && !VALID_AVAILABILITIES.contains(availability)) {
            throw new AuraHandledException('Invalid availability value: ' + availability);
        }
        if (String.isNotBlank(experienceLevel) && !VALID_EXP_LEVELS.contains(experienceLevel)) {
            throw new AuraHandledException('Invalid experience level: ' + experienceLevel);
        }
        if (yearsOfExperience != null && yearsOfExperience < 0) {
            throw new AuraHandledException('Years of Experience cannot be negative.');
        }

        Developer__c patch = new Developer__c(
            Id = developerId,
            Phone__c = phone,
            Bio__c = bio,
            Years_of_Experience__c = yearsOfExperience,
            GitHub_URL__c = githubUrl,
            LinkedIn_URL__c = linkedinUrl,
            Portfolio_URL__c = portfolioUrl
        );
        if (String.isNotBlank(experienceLevel)) {
            patch.Experience_Level__c = experienceLevel;
        }
        if (String.isNotBlank(availability)) {
            patch.Availability__c = availability;
        }

        try {
            update patch;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void updateDeveloperTaskProgress(Id taskId, String status, Decimal completion) {
        if (taskId == null) {
            throw new AuraHandledException('Task ID is required.');
        }
        if (completion != null && (completion < 0 || completion > 100)) {
            throw new AuraHandledException('Completion must be between 0 and 100.');
        }
        if (String.isNotBlank(status) && !VALID_TASK_STATUSES.contains(status)) {
            throw new AuraHandledException('Invalid task status: ' + status);
        }

        List<Project_Task__c> tasks = [
            SELECT Id, Assigned_Developer__c
            FROM Project_Task__c
            WHERE Id = :taskId
            LIMIT 1
        ];
        if (tasks.isEmpty()) {
            throw new AuraHandledException('Task not found.');
        }
        if (!isAdminOrManager()) {
            Id ownDevId = findCurrentUserDeveloperId();
            if (ownDevId == null || tasks[0].Assigned_Developer__c != ownDevId) {
                throw new AuraHandledException('Access denied: You can only update your own assigned tasks.');
            }
        }

        SkilloraTaskController.updateTask(taskId, status, completion);
    }

    private static void computeProfileCompletion(Developer__c dev, Integer skillCount, PortalData data) {
        List<ChecklistItem> checklist = new List<ChecklistItem>();
        Integer done = 0;

        Boolean hasName = String.isNotBlank(dev.Name);
        Boolean hasEmail = String.isNotBlank(dev.Email__c);
        Boolean hasPhone = String.isNotBlank(dev.Phone__c);
        Boolean hasBio = String.isNotBlank(dev.Bio__c);
        Boolean hasExp = dev.Years_of_Experience__c != null;
        Boolean hasSkills = skillCount > 0;
        Boolean hasLinks = String.isNotBlank(dev.GitHub_URL__c) || String.isNotBlank(dev.LinkedIn_URL__c) || String.isNotBlank(dev.Portfolio_URL__c);

        checklist.add(makeCheck('Full Name & ID', hasName));
        checklist.add(makeCheck('Email Address', hasEmail));
        checklist.add(makeCheck('Phone Number', hasPhone));
        checklist.add(makeCheck('Professional Bio', hasBio));
        checklist.add(makeCheck('Experience Years', hasExp));
        checklist.add(makeCheck('At least 1 Technical Skill', hasSkills));
        checklist.add(makeCheck('GitHub / LinkedIn / Portfolio', hasLinks));

        for (ChecklistItem c : checklist) {
            if (c.completed) {
                done++;
            }
        }

        data.profileChecklist = checklist;
        data.profileCompletionPercent = Math.round((Decimal.valueOf(done) / Decimal.valueOf(checklist.size())) * 100);
    }

    private static ChecklistItem makeCheck(String label, Boolean done) {
        ChecklistItem c = new ChecklistItem();
        c.label = label;
        c.completed = done;
        return c;
    }

    private static ProfileInfo toProfile(Developer__c dev) {
        ProfileInfo p = new ProfileInfo();
        p.id = dev.Id;
        p.name = dev.Name;
        p.developerCode = dev.Developer_ID__c;
        p.email = dev.Email__c;
        p.phone = dev.Phone__c;
        p.bio = dev.Bio__c;
        p.experienceLevel = dev.Experience_Level__c;
        p.yearsOfExperience = dev.Years_of_Experience__c;
        p.rating = dev.Rating__c;
        p.profileStatus = dev.Profile_Status__c;
        p.availability = dev.Availability__c;
        p.githubUrl = dev.GitHub_URL__c;
        p.linkedinUrl = dev.LinkedIn_URL__c;
        p.portfolioUrl = dev.Portfolio_URL__c;
        p.joinedDate = dev.CreatedDate != null ? dev.CreatedDate.date() : null;
        return p;
    }

    public class MatchingProjectComparator implements Comparator<MatchingProjectItem> {
        public Integer compare(MatchingProjectItem a, MatchingProjectItem b) {
            Decimal sa = a.matchScore == null ? 0 : a.matchScore;
            Decimal sb = b.matchScore == null ? 0 : b.matchScore;
            if (sa != sb) {
                return sa > sb ? -1 : 1;
            }
            return 0;
        }
    }

    public class UserAccessContext {
        @AuraEnabled public Id userId;
        @AuraEnabled public String userName;
        @AuraEnabled public String userEmail;
        @AuraEnabled public String profileName;
        @AuraEnabled public Boolean isAdmin;
        @AuraEnabled public Id linkedDeveloperId;
        @AuraEnabled public List<DevOption> availableDeveloperOptions;
    }

    public class DevOption {
        @AuraEnabled public String value;
        @AuraEnabled public String label;
        @AuraEnabled public String availability;
    }

    public class PortalData {
        @AuraEnabled public Boolean hasProfile = false;
        @AuraEnabled public Boolean isAdminPreview = false;
        @AuraEnabled public ProfileInfo profile;
        @AuraEnabled public Integer profileCompletionPercent = 0;
        @AuraEnabled public List<ChecklistItem> profileChecklist = new List<ChecklistItem>();
        @AuraEnabled public List<DevSkillItem> skills = new List<DevSkillItem>();
        @AuraEnabled public List<MatchingProjectItem> matchingProjects = new List<MatchingProjectItem>();
        @AuraEnabled public List<AppItem> applications = new List<AppItem>();
        @AuraEnabled public List<AssignedProjectItem> ongoingProjects = new List<AssignedProjectItem>();
        @AuraEnabled public List<AssignedProjectItem> completedProjects = new List<AssignedProjectItem>();
        @AuraEnabled public List<TeamMembershipItem> teamMemberships = new List<TeamMembershipItem>();
        @AuraEnabled public List<TaskItem> tasks = new List<TaskItem>();
        @AuraEnabled public Integer completedTaskCount = 0;
        @AuraEnabled public Integer avgTaskCompletion = 0;
        @AuraEnabled public List<NotificationItem> notifications = new List<NotificationItem>();
    }

    public class ProfileInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String email;
        @AuraEnabled public String phone;
        @AuraEnabled public String bio;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public Decimal rating;
        @AuraEnabled public String profileStatus;
        @AuraEnabled public String availability;
        @AuraEnabled public String githubUrl;
        @AuraEnabled public String linkedinUrl;
        @AuraEnabled public String portfolioUrl;
        @AuraEnabled public Date joinedDate;
    }

    public class ChecklistItem {
        @AuraEnabled public String label;
        @AuraEnabled public Boolean completed;
    }

    public class DevSkillItem {
        @AuraEnabled public Id id;
        @AuraEnabled public Id skillId;
        @AuraEnabled public String skillName;
        @AuraEnabled public String category;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public Boolean certified;
        @AuraEnabled public Date lastUsed;
    }

    public class MatchingProjectItem {
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String description;
        @AuraEnabled public String category;
        @AuraEnabled public String priority;
        @AuraEnabled public Decimal teamSize;
        @AuraEnabled public Date deadline;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal budget;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public Integer matchedSkills;
        @AuraEnabled public Integer requiredSkills;
        @AuraEnabled public String matchedSkillNames;
        @AuraEnabled public Boolean alreadyApplied;
        @AuraEnabled public Boolean isEligible;
        @AuraEnabled public String ineligibilityReason;
    }

    public class AppItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String projectCategory;
        @AuraEnabled public Date projectDeadline;
        @AuraEnabled public String projectStatus;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public Date appliedDate;
        @AuraEnabled public Datetime submissionTimestamp;
        @AuraEnabled public String rejectionReason;
        @AuraEnabled public String coverMessage;
    }

    public class AssignedProjectItem {
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String category;
        @AuraEnabled public String status;
        @AuraEnabled public String priority;
        @AuraEnabled public Date deadline;
        @AuraEnabled public Decimal teamSize;
        @AuraEnabled public Boolean isOverdue;
        @AuraEnabled public Decimal daysRemaining;
        @AuraEnabled public String teamName;
        @AuraEnabled public String role;
    }

    public class TeamMembershipItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String memberName;
        @AuraEnabled public Id teamId;
        @AuraEnabled public String teamName;
        @AuraEnabled public String teamStatus;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String role;
        @AuraEnabled public Date joinDate;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public String memberStatus;
    }

    public class TaskItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String status;
        @AuraEnabled public String priority;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public Decimal completion;
    }

    public class NotificationItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String emailType;
        @AuraEnabled public String subject;
        @AuraEnabled public String status;
        @AuraEnabled public String errorMessage;
        @AuraEnabled public Datetime sentAt;
        @AuraEnabled public String relatedRecordId;
    }
}
