public with sharing class SkilloraTaskController {

    private static final Set<String> VALID_STATUSES = new Set<String>{
        'Not Started', 'In Progress', 'Blocked', 'Completed'
    };

    private static final Set<String> VALID_PRIORITIES = new Set<String>{
        'Low', 'Medium', 'High', 'Critical'
    };

    /**
     * Returns all Project_Task__c records belonging to a specific project.
     */
    @AuraEnabled(cacheable=true)
    public static List<TaskInfo> getProjectTasks(Id projectId) {
        List<TaskInfo> result = new List<TaskInfo>();
        if (projectId == null) {
            return result;
        }

        for (Project_Task__c task : [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Assigned_Developer__c,
                   Assigned_Developer__r.Name,
                   Assigned_Developer__r.Developer_ID__c,
                   Assigned_Developer__r.Email__c,
                   Status__c,
                   Priority__c,
                   Start_Date__c,
                   Due_Date__c,
                   Completion__c
            FROM Project_Task__c
            WHERE Project__c = :projectId
            ORDER BY Due_Date__c ASC NULLS LAST, CreatedDate DESC
        ]) {
            result.add(toTaskInfo(task));
        }

        return result;
    }

    /**
     * Returns all Project_Task__c records across all projects.
     */
    @AuraEnabled(cacheable=true)
    public static List<TaskInfo> getAllTasks() {
        List<TaskInfo> result = new List<TaskInfo>();
        for (Project_Task__c task : [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Assigned_Developer__c,
                   Assigned_Developer__r.Name,
                   Assigned_Developer__r.Developer_ID__c,
                   Assigned_Developer__r.Email__c,
                   Status__c,
                   Priority__c,
                   Start_Date__c,
                   Due_Date__c,
                   Completion__c
            FROM Project_Task__c
            ORDER BY Due_Date__c ASC NULLS LAST, CreatedDate DESC
        ]) {
            result.add(toTaskInfo(task));
        }
        return result;
    }

    @AuraEnabled
    public static Id createTask(
        Id projectId,
        String taskName,
        Id developerId,
        String description,
        String priority,
        Date startDate,
        Date dueDate
    ) {
        if (projectId == null || String.isBlank(taskName) || developerId == null) {
            throw new AuraHandledException('Project, Task Name, and Assigned Developer are required.');
        }
        if (startDate != null && dueDate != null && dueDate < startDate) {
            throw new AuraHandledException('Due Date cannot be earlier than Start Date.');
        }

        String validPriority = String.isBlank(priority) ? 'Medium' : priority;
        if (!VALID_PRIORITIES.contains(validPriority)) {
            throw new AuraHandledException('Invalid task priority: ' + priority);
        }

        // Note: Project_Task__c has no Description__c field in existing metadata.
        // Kept the description parameter for signature compatibility without inventing new fields.
        Project_Task__c task = new Project_Task__c(
            Name = taskName.trim(),
            Project__c = projectId,
            Assigned_Developer__c = developerId,
            Priority__c = validPriority,
            Start_Date__c = startDate,
            Due_Date__c = dueDate,
            Status__c = 'Not Started',
            Completion__c = 0
        );

        try {
            insert task;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }

        return task.Id;
    }

    @AuraEnabled
    public static void editTask(
        Id taskId,
        String taskName,
        Id developerId,
        String priority,
        String status,
        Date startDate,
        Date dueDate,
        Decimal completion
    ) {
        if (taskId == null) {
            throw new AuraHandledException('Task ID is required.');
        }
        if (String.isBlank(taskName)) {
            throw new AuraHandledException('Task Name is required.');
        }
        if (startDate != null && dueDate != null && dueDate < startDate) {
            throw new AuraHandledException('Due Date cannot be earlier than Start Date.');
        }
        if (completion != null && (completion < 0 || completion > 100)) {
            throw new AuraHandledException('Completion must be between 0 and 100.');
        }
        if (String.isNotBlank(status) && !VALID_STATUSES.contains(status)) {
            throw new AuraHandledException('Invalid task status: ' + status);
        }
        if (String.isNotBlank(priority) && !VALID_PRIORITIES.contains(priority)) {
            throw new AuraHandledException('Invalid task priority: ' + priority);
        }

        List<Project_Task__c> existing = [SELECT Id FROM Project_Task__c WHERE Id = :taskId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Project Task not found.');
        }

        Project_Task__c patch = new Project_Task__c(
            Id = taskId,
            Name = taskName.trim(),
            Assigned_Developer__c = developerId,
            Start_Date__c = startDate,
            Due_Date__c = dueDate
        );
        if (String.isNotBlank(priority)) {
            patch.Priority__c = priority;
        }
        if (completion != null) {
            patch.Completion__c = completion;
        }
        if (completion == 100) {
            patch.Status__c = 'Completed';
        } else if (String.isNotBlank(status)) {
            patch.Status__c = status;
        } else if (completion != null && completion > 0) {
            patch.Status__c = 'In Progress';
        }

        try {
            update patch;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void updateTask(Id taskId, String status, Decimal completion) {
        if (taskId == null) {
            return;
        }
        if (completion != null && (completion < 0 || completion > 100)) {
            throw new AuraHandledException('Completion must be between 0 and 100.');
        }
        if (String.isNotBlank(status) && !VALID_STATUSES.contains(status)) {
            throw new AuraHandledException('Invalid task status: ' + status);
        }

        List<Project_Task__c> tasks = [
            SELECT Id, Status__c, Completion__c
            FROM Project_Task__c
            WHERE Id = :taskId
            LIMIT 1
        ];
        if (tasks.isEmpty()) {
            throw new AuraHandledException('Project Task not found.');
        }

        Project_Task__c patch = new Project_Task__c(Id = taskId);
        if (completion != null) {
            patch.Completion__c = completion;
            if (completion == 100) {
                patch.Status__c = 'Completed';
            } else if (completion > 0 && String.isBlank(status)) {
                patch.Status__c = 'In Progress';
            }
        }
        if (String.isNotBlank(status)) {
            patch.Status__c = status;
        }

        try {
            update patch;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void deleteTask(Id taskId) {
        if (taskId == null) {
            throw new AuraHandledException('Task ID is required.');
        }
        List<Project_Task__c> tasks = [SELECT Id FROM Project_Task__c WHERE Id = :taskId LIMIT 1];
        if (tasks.isEmpty()) {
            throw new AuraHandledException('Project Task not found.');
        }
        try {
            delete tasks[0];
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    private static TaskInfo toTaskInfo(Project_Task__c task) {
        TaskInfo info = new TaskInfo();
        info.id = task.Id;
        info.name = task.Name;
        info.projectId = task.Project__c;
        info.projectName = task.Project__r != null ? task.Project__r.Name : null;
        info.developerId = task.Assigned_Developer__c;
        info.developerName = task.Assigned_Developer__r != null
            ? task.Assigned_Developer__r.Name
            : null;
        info.developerCode = task.Assigned_Developer__r != null
            ? task.Assigned_Developer__r.Developer_ID__c
            : null;
        info.developerEmail = task.Assigned_Developer__r != null
            ? task.Assigned_Developer__r.Email__c
            : null;
        info.status = task.Status__c;
        info.priority = task.Priority__c;
        info.startDate = task.Start_Date__c;
        info.dueDate = task.Due_Date__c;
        info.completion = task.Completion__c;
        return info;
    }

    public class TaskInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerName;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String developerEmail;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public String priority;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date dueDate;
        @AuraEnabled public Decimal completion;
    }
}
