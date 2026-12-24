public with sharing class SkilloraApplicationController {

    private static final Set<String> ALLOWED_STATUSES = new Set<String>{
        'Pending',
        'Shortlisted',
        'Accepted',
        'Rejected',
        'Withdrawn'
    };

    @AuraEnabled
    public static Id applyToProject(
        Id projectId,
        Id developerId,
        Decimal matchScore,
        String coverMessage
    ) {
        if (projectId == null || developerId == null) {
            throw new AuraHandledException('Project and Developer are required.');
        }

        List<Application__c> existing = [
            SELECT Id, Status__c
            FROM Application__c
            WHERE Project__c = :projectId
            AND Developer__c = :developerId
            AND Status__c != 'Withdrawn'
            LIMIT 1
        ];
        if (!existing.isEmpty()) {
            throw new AuraHandledException('You have already applied to this project.');
        }

        // Compute authoritative match score server-side if not provided
        Decimal finalScore = matchScore;
        if (finalScore == null) {
            Map<String, Decimal> scoreMap = SkilloraMatchingController.getScoreMap(new Set<Id>{ projectId });
            String key = projectId + '-' + developerId;
            if (scoreMap.containsKey(key)) {
                finalScore = scoreMap.get(key);
            }
        }

        Application__c application = new Application__c(
            Project__c = projectId,
            Developer__c = developerId,
            Applied_Date__c = Date.today(),
            Submission_Timestamp__c = System.now(),
            Status__c = 'Pending',
            Match_Score__c = finalScore,
            Cover_Message__c = coverMessage
        );

        try {
            insert application;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }

        return application.Id;
    }

    /**
     * Returns project applications ordered strictly by FCFS submission timestamp.
     */
    @AuraEnabled(cacheable=true)
    public static List<ApplicationInfo> getProjectApplications(Id projectId) {
        List<ApplicationInfo> result = new List<ApplicationInfo>();
        if (projectId == null) {
            return result;
        }

        for (Application__c app : [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Developer__c,
                   Developer__r.Name,
                   Developer__r.Developer_ID__c,
                   Applied_Date__c,
                   Submission_Timestamp__c,
                   Status__c,
                   Match_Score__c,
                   Rejection_Reason__c,
                   Cover_Message__c
            FROM Application__c
            WHERE Project__c = :projectId
            ORDER BY Submission_Timestamp__c ASC NULLS LAST, CreatedDate ASC, Id ASC
        ]) {
            result.add(toInfo(app));
        }

        return result;
    }

    @AuraEnabled
    public static void updateStatus(Id applicationId, String status) {
        if (applicationId == null) {
            throw new AuraHandledException('Application ID is required.');
        }
        if (!ALLOWED_STATUSES.contains(status)) {
            throw new AuraHandledException('Invalid application status: ' + status);
        }

        List<Application__c> apps = [
            SELECT Id, Status__c
            FROM Application__c
            WHERE Id = :applicationId
            LIMIT 1
        ];
        if (apps.isEmpty()) {
            throw new AuraHandledException('Application record not found.');
        }

        apps[0].Status__c = status;
        update apps[0];
    }

    @AuraEnabled(cacheable=true)
    public static List<ApplicationInfo> getDeveloperApplications(Id developerId) {
        List<ApplicationInfo> result = new List<ApplicationInfo>();
        if (developerId == null) {
            return result;
        }

        for (Application__c app : [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Developer__c,
                   Developer__r.Name,
                   Developer__r.Developer_ID__c,
                   Applied_Date__c,
                   Submission_Timestamp__c,
                   Status__c,
                   Match_Score__c,
                   Rejection_Reason__c,
                   Cover_Message__c
            FROM Application__c
            WHERE Developer__c = :developerId
            ORDER BY CreatedDate DESC
        ]) {
            result.add(toInfo(app));
        }

        return result;
    }

    private static ApplicationInfo toInfo(Application__c app) {
        ApplicationInfo info = new ApplicationInfo();
        info.id = app.Id;
        info.applicationName = app.Name;
        info.projectId = app.Project__c;
        info.projectName = app.Project__r != null ? app.Project__r.Name : null;
        info.developerId = app.Developer__c;
        info.developerName = app.Developer__r != null ? app.Developer__r.Name : null;
        info.developerCode = app.Developer__r != null ? app.Developer__r.Developer_ID__c : null;
        info.appliedDate = app.Applied_Date__c;
        info.submissionTimestamp = app.Submission_Timestamp__c;
        info.status = app.Status__c;
        info.matchScore = app.Match_Score__c;
        info.rejectionReason = app.Rejection_Reason__c;
        info.coverMessage = app.Cover_Message__c;
        return info;
    }

    public class ApplicationInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String applicationName;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerName;
        @AuraEnabled public String developerCode;
        @AuraEnabled public Date appliedDate;
        @AuraEnabled public Datetime submissionTimestamp;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public String rejectionReason;
        @AuraEnabled public String coverMessage;
    }
}
