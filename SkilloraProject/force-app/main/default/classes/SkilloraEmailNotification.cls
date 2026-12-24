public with sharing class SkilloraEmailNotification {

    public static final String ADMIN_EMAIL = System.Label.Skillora_Admin_Email;

    // Template DeveloperNames
    public static final String TPL_DEV_WELCOME        = 'Skillora_Developer_Welcome';
    public static final String TPL_PROJECT_NOTIFY     = 'Skillora_Project_Notification';
    public static final String TPL_APP_SUBMITTED      = 'Skillora_Application_Submitted';
    public static final String TPL_APP_ACCEPTED       = 'Skillora_Application_Accepted';
    public static final String TPL_APP_REJECTED       = 'Skillora_Application_Rejected';
    public static final String TPL_TEAM_ALLOCATION    = 'Skillora_Team_Allocation';
    public static final String TPL_PROJECT_COMPLETED  = 'Skillora_Project_Completed';

    // Per-transaction deduplication keys to prevent duplicate emails during trigger recursion
    @TestVisible
    private static Set<String> sentKeys = new Set<String>();

    // Cached EmailTemplates loaded lazily once per transaction
    private static Map<String, EmailTemplate> templateCache;

    @TestVisible
    private static Integer emailsDispatchedInTest = 0;

    public class EmailRequest {
        public String recipientEmail;
        public String templateDeveloperName;
        public String emailType;
        public Id relatedRecordId;
        public String fallbackSubject;
        public String fallbackBody;
        public Map<String, String> tokens;
        public Boolean notifyAdminCopy = false;

        public EmailRequest(
            String recipientEmail,
            String templateDeveloperName,
            String emailType,
            Id relatedRecordId,
            Map<String, String> tokens
        ) {
            this.recipientEmail = recipientEmail;
            this.templateDeveloperName = templateDeveloperName;
            this.emailType = emailType;
            this.relatedRecordId = relatedRecordId;
            this.tokens = tokens == null ? new Map<String, String>() : tokens;
        }
    }

    /**
     * Bulkified, deduplicated, exception-safe email dispatcher.
     * Logs every sent, failed, or skipped email into Email_Log__c.
     */
    public static void sendBulk(List<EmailRequest> requests) {
        if (requests == null || requests.isEmpty()) {
            return;
        }

        ensureTemplatesLoaded();

        List<Messaging.SingleEmailMessage> messages = new List<Messaging.SingleEmailMessage>();
        List<Email_Log__c> pendingLogs = new List<Email_Log__c>();
        List<Email_Log__c> skippedLogs = new List<Email_Log__c>();

        for (EmailRequest req : requests) {
            if (req == null) {
                continue;
            }

            if (String.isBlank(req.recipientEmail) || !isValidEmailFormat(req.recipientEmail)) {
                skippedLogs.add(buildLog(
                    req.recipientEmail,
                    req.fallbackSubject,
                    req.emailType,
                    'Skipped',
                    req.relatedRecordId,
                    'Blank or invalid email address.'
                ));
                continue;
            }

            String normalizedEmail = req.recipientEmail.trim().toLowerCase();
            String dedupKey = req.emailType + '|' + String.valueOf(req.relatedRecordId) + '|' + normalizedEmail;
            if (sentKeys.contains(dedupKey)) {
                continue;
            }

            String subject = req.fallbackSubject;
            String body = req.fallbackBody;

            if (String.isNotBlank(req.templateDeveloperName) && templateCache.containsKey(req.templateDeveloperName)) {
                EmailTemplate tpl = templateCache.get(req.templateDeveloperName);
                subject = applyTokens(tpl.Subject, req.tokens);
                body = applyTokens(tpl.Body, req.tokens);
            } else {
                subject = applyTokens(subject, req.tokens);
                body = applyTokens(body, req.tokens);
            }

            if (String.isBlank(subject)) {
                subject = 'Skillora Notification';
            }
            if (String.isBlank(body)) {
                body = 'Please log in to Skillora for details.';
            }

            // Respect org email invocation governor limits
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{ req.recipientEmail.trim() });
            mail.setSubject(truncate(subject, 255));
            mail.setPlainTextBody(body);
            mail.setSaveAsActivity(false);
            messages.add(mail);

            sentKeys.add(dedupKey);
            pendingLogs.add(buildLog(
                req.recipientEmail.trim(),
                truncate(subject, 255),
                req.emailType,
                'Sent',
                req.relatedRecordId,
                null
            ));
        }

        if (!messages.isEmpty()) {
            try {
                if (Limits.getEmailInvocations() >= Limits.getLimitEmailInvocations()) {
                    for (Email_Log__c logRec : pendingLogs) {
                        logRec.Status__c = 'Failed';
                        logRec.Error_Message__c = 'Email invocation governor limit reached.';
                    }
                } else {
                    List<Messaging.SendEmailResult> results = Messaging.sendEmail(messages, false);
                    for (Integer i = 0; i < results.size(); i++) {
                        Messaging.SendEmailResult res = results[i];
                        if (res.isSuccess()) {
                            pendingLogs[i].Status__c = 'Sent';
                            emailsDispatchedInTest++;
                        } else {
                            List<String> errs = new List<String>();
                            for (Messaging.SendEmailError err : res.getErrors()) {
                                errs.add(err.getStatusCode() + ': ' + err.getMessage());
                            }
                            pendingLogs[i].Status__c = 'Failed';
                            pendingLogs[i].Error_Message__c = String.join(errs, ' | ');
                        }
                    }
                }
            } catch (Exception ex) {
                for (Email_Log__c logRec : pendingLogs) {
                    logRec.Status__c = 'Failed';
                    logRec.Error_Message__c = ex.getTypeName() + ': ' + ex.getMessage();
                }
            }
        }

        List<Email_Log__c> allLogs = new List<Email_Log__c>();
        allLogs.addAll(pendingLogs);
        allLogs.addAll(skippedLogs);
        persistLogs(allLogs);
    }

    /**
     * Convenience helper for sending an administrative notification to sshreyans75@gmail.com.
     */
    public static EmailRequest buildAdminRequest(
        String emailType,
        Id relatedRecordId,
        String subject,
        String body
    ) {
        EmailRequest req = new EmailRequest(
            ADMIN_EMAIL,
            null,
            emailType,
            relatedRecordId,
            null
        );
        req.fallbackSubject = subject;
        req.fallbackBody = body;
        return req;
    }

    // Legacy compatibility helpers (delegate to unified sendBulk)
    public static void sendEmailToDeveloper(String developerEmail, String projectName) {
        if (String.isBlank(developerEmail)) {
            return;
        }
        sendEmailToDevelopers(new List<String>{ developerEmail }, projectName);
    }

    public static void sendEmailToDevelopers(List<String> developerEmails, String projectName) {
        if (developerEmails == null || developerEmails.isEmpty()) {
            return;
        }
        List<EmailRequest> reqs = new List<EmailRequest>();
        for (String email : developerEmails) {
            if (String.isBlank(email)) {
                continue;
            }
            EmailRequest req = new EmailRequest(
                email,
                TPL_PROJECT_NOTIFY,
                'Project Notification',
                null,
                new Map<String, String>{
                    'DEVELOPER_NAME'   => 'Developer',
                    'PROJECT_NAME'     => safeStr(projectName),
                    'PROJECT_CATEGORY' => 'N/A',
                    'TEAM_SIZE'        => 'N/A',
                    'PROJECT_DEADLINE' => 'TBD',
                    'MATCH_SCORE'      => 'N/A'
                }
            );
            req.fallbackSubject = 'Skillora - New Project Available: ' + safeStr(projectName);
            req.fallbackBody = 'Hello Developer,\n\nA new project (' + safeStr(projectName) + ') is available on Skillora.\nPlease log in and apply early — allocation follows FCFS.';
            reqs.add(req);
        }
        sendBulk(reqs);
    }

    private static void ensureTemplatesLoaded() {
        if (templateCache != null) {
            return;
        }
        templateCache = new Map<String, EmailTemplate>();
        Set<String> names = new Set<String>{
            TPL_DEV_WELCOME,
            TPL_PROJECT_NOTIFY,
            TPL_APP_SUBMITTED,
            TPL_APP_ACCEPTED,
            TPL_APP_REJECTED,
            TPL_TEAM_ALLOCATION,
            TPL_PROJECT_COMPLETED
        };
        try {
            for (EmailTemplate tpl : [
                SELECT DeveloperName, Subject, Body
                FROM EmailTemplate
                WHERE DeveloperName IN :names
            ]) {
                templateCache.put(tpl.DeveloperName, tpl);
            }
        } catch (Exception ex) {
            System.debug('SkilloraEmailNotification template load error: ' + ex.getMessage());
        }
    }

    private static String applyTokens(String input, Map<String, String> tokens) {
        if (String.isBlank(input) || tokens == null || tokens.isEmpty()) {
            return input;
        }
        String result = input;
        for (String key : tokens.keySet()) {
            String value = tokens.get(key) == null ? '' : tokens.get(key);
            result = result.replace('{{' + key + '}}', value);
        }
        return result;
    }

    private static Boolean isValidEmailFormat(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        String trimmed = email.trim();
        return System.Pattern.matches('^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$', trimmed);
    }

    private static Email_Log__c buildLog(
        String recipient,
        String subject,
        String emailType,
        String status,
        Id relatedRecordId,
        String errorMessage
    ) {
        return new Email_Log__c(
            Recipient__c = truncate(recipient, 255),
            Subject__c = truncate(subject, 255),
            Email_Type__c = truncate(emailType, 100),
            Status__c = status,
            Related_Record_Id__c = relatedRecordId == null ? null : String.valueOf(relatedRecordId),
            Error_Message__c = errorMessage,
            Sent_At__c = System.now()
        );
    }

    private static void persistLogs(List<Email_Log__c> logs) {
        if (logs == null || logs.isEmpty()) {
            return;
        }
        try {
            Database.insert(logs, false);
        } catch (Exception ex) {
            System.debug('SkilloraEmailNotification log insert error: ' + ex.getMessage());
        }
    }

    public static String safeStr(Object val) {
        return val == null ? '' : String.valueOf(val);
    }

    public static String formatDate(Date d) {
        return d == null ? 'TBD' : String.valueOf(d);
    }

    private static String truncate(String val, Integer maxLen) {
        if (val == null) {
            return null;
        }
        return val.length() <= maxLen ? val : val.substring(0, maxLen);
    }

    @TestVisible
    private static void resetTestState() {
        sentKeys.clear();
        emailsDispatchedInTest = 0;
        templateCache = null;
    }
}
