public with sharing class SkilloraProjectController {

    @AuraEnabled(cacheable=true)
    public static List<ProjectInfo> getProjects() {
        List<ProjectInfo> result = new List<ProjectInfo>();

        for (Project__c project : [
            SELECT Id,
                   Name,
                   Description__c,
                   Category__c,
                   Team_Size__c,
                   Start_Date__c,
                   Deadline__c,
                   Budget__c,
                   Priority__c,
                   Status__c,
                   Is_Overdue__c,
                   Days_Remaining__c,
                   Assigned_Developer__c,
                   Assigned_Developer_ID__c
            FROM Project__c
            ORDER BY CreatedDate DESC
        ]) {
            result.add(toProjectInfo(project));
        }

        return result;
    }

    @AuraEnabled(cacheable=true)
    public static ProjectInfo getProject(Id projectId) {
        if (projectId == null) {
            return null;
        }

        List<Project__c> projects = [
            SELECT Id,
                   Name,
                   Description__c,
                   Category__c,
                   Team_Size__c,
                   Start_Date__c,
                   Deadline__c,
                   Budget__c,
                   Priority__c,
                   Status__c,
                   Is_Overdue__c,
                   Days_Remaining__c,
                   Assigned_Developer__c,
                   Assigned_Developer_ID__c
            FROM Project__c
            WHERE Id = :projectId
            LIMIT 1
        ];

        return projects.isEmpty() ? null : toProjectInfo(projects[0]);
    }

    @AuraEnabled(cacheable=true)
    public static List<ProjectSkillInfo> getProjectSkills(Id projectId) {
        List<ProjectSkillInfo> result = new List<ProjectSkillInfo>();
        if (projectId == null) {
            return result;
        }

        for (Project_Skill__c ps : [
            SELECT Id,
                   Project__c,
                   Skill__c,
                   Skill__r.Name,
                   Required_Level__c,
                   Minimum_Experience__c,
                   Priority__c,
                   Weight__c
            FROM Project_Skill__c
            WHERE Project__c = :projectId
            ORDER BY CreatedDate ASC
        ]) {
            ProjectSkillInfo info = new ProjectSkillInfo();
            info.id = ps.Id;
            info.skillId = ps.Skill__c;
            info.skillName = ps.Skill__r != null ? ps.Skill__r.Name : '';
            info.requiredLevel = ps.Required_Level__c;
            info.minimumExperience = ps.Minimum_Experience__c;
            info.priority = ps.Priority__c;
            info.weight = ps.Weight__c;
            result.add(info);
        }

        return result;
    }

    @AuraEnabled
    public static Id createProject(
        String projectName,
        String description,
        String category,
        Decimal teamSize,
        Date startDate,
        Date deadline,
        Decimal budget,
        String priority
    ) {
        if (String.isBlank(projectName)) {
            throw new AuraHandledException('Project Name is required.');
        }
        if (teamSize != null && (teamSize < 1 || teamSize > 50)) {
            throw new AuraHandledException('Team Size must be between 1 and 50.');
        }
        if (startDate != null && deadline != null && deadline < startDate) {
            throw new AuraHandledException('Project Deadline cannot be earlier than Start Date.');
        }
        if (budget != null && budget < 0) {
            throw new AuraHandledException('Budget cannot be negative.');
        }

        Project__c project = new Project__c(
            Name = projectName.trim(),
            Description__c = description,
            Category__c = category,
            Team_Size__c = teamSize == null ? 1 : teamSize,
            Start_Date__c = startDate == null ? Date.today() : startDate,
            Deadline__c = deadline,
            Budget__c = budget,
            Priority__c = String.isBlank(priority) ? 'Medium' : priority,
            Status__c = 'Open',
            Project_Owner__c = UserInfo.getUserId()
        );

        try {
            insert project;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }

        return project.Id;
    }

    @AuraEnabled
    public static void updateProject(Id projectId, String status, String priority) {
        if (projectId == null) {
            throw new AuraHandledException('Project ID is required.');
        }

        List<Project__c> projects = [
            SELECT Id, Status__c, Priority__c
            FROM Project__c
            WHERE Id = :projectId
            LIMIT 1
        ];
        if (projects.isEmpty()) {
            throw new AuraHandledException('Project not found.');
        }

        Project__c project = projects[0];
        if (String.isNotBlank(status)) {
            project.Status__c = status;
        }
        if (String.isNotBlank(priority)) {
            project.Priority__c = priority;
        }

        try {
            update project;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    private static ProjectInfo toProjectInfo(Project__c project) {
        ProjectInfo info = new ProjectInfo();
        info.id = project.Id;
        info.name = project.Name;
        info.description = project.Description__c;
        info.category = project.Category__c;
        info.teamSize = project.Team_Size__c;
        info.startDate = project.Start_Date__c;
        info.deadline = project.Deadline__c;
        info.budget = project.Budget__c;
        info.priority = project.Priority__c;
        info.status = project.Status__c;
        info.isOverdue = project.Is_Overdue__c;
        info.daysRemaining = project.Days_Remaining__c;
        info.assignedDeveloperId = project.Assigned_Developer__c;
        info.assignedDeveloperCode = project.Assigned_Developer_ID__c;
        return info;
    }

    public class ProjectInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String description;
        @AuraEnabled public String category;
        @AuraEnabled public Decimal teamSize;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date deadline;
        @AuraEnabled public Decimal budget;
        @AuraEnabled public String priority;
        @AuraEnabled public String status;
        @AuraEnabled public Boolean isOverdue;
        @AuraEnabled public Decimal daysRemaining;
        @AuraEnabled public Id assignedDeveloperId;
        @AuraEnabled public String assignedDeveloperCode;
    }

    public class ProjectSkillInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public Id skillId;
        @AuraEnabled public String skillName;
        @AuraEnabled public String requiredLevel;
        @AuraEnabled public Decimal minimumExperience;
        @AuraEnabled public String priority;
        @AuraEnabled public Decimal weight;
    }
}
