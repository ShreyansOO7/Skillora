public with sharing class SkilloraDeveloperTriggerHandler {

    /**
     * Ensures sensible default Profile Status and Availability values on registration.
     * Note: Developer_ID__c is an existing AutoNumber field (DEV-{0000}) managed by Salesforce.
     */
    public static void handleBeforeInsert(List<Developer__c> newDevelopers) {
        for (Developer__c dev : newDevelopers) {
            if (String.isBlank(dev.Profile_Status__c)) {
                dev.Profile_Status__c = 'Active';
            }
            if (String.isBlank(dev.Availability__c)) {
                dev.Availability__c = 'Available';
            }
            if (String.isNotBlank(dev.Email__c)) {
                dev.Email__c = dev.Email__c.trim();
            }
        }
    }

    /**
     * Sends registration confirmation email to the newly registered developer
     * (using Developer__c.Email__c) and an admin notification to sshreyans75@gmail.com.
     */
    public static void handleAfterInsert(List<Developer__c> newDevelopers) {
        if (newDevelopers == null || newDevelopers.isEmpty()) {
            return;
        }

        List<SkilloraEmailNotification.EmailRequest> requests =
            new List<SkilloraEmailNotification.EmailRequest>();

        for (Developer__c dev : newDevelopers) {
            if (String.isNotBlank(dev.Email__c)) {
                Map<String, String> tokens = new Map<String, String>{
                    'DEVELOPER_NAME'  => SkilloraEmailNotification.safeStr(dev.Name),
                    'DEVELOPER_ID'    => SkilloraEmailNotification.safeStr(dev.Developer_ID__c),
                    'DEVELOPER_EMAIL' => SkilloraEmailNotification.safeStr(dev.Email__c),
                    'PROFILE_STATUS'  => SkilloraEmailNotification.safeStr(dev.Profile_Status__c),
                    'AVAILABILITY'    => SkilloraEmailNotification.safeStr(dev.Availability__c)
                };

                SkilloraEmailNotification.EmailRequest welcomeReq =
                    new SkilloraEmailNotification.EmailRequest(
                        dev.Email__c,
                        SkilloraEmailNotification.TPL_DEV_WELCOME,
                        'Developer Registration',
                        dev.Id,
                        tokens
                    );
                welcomeReq.fallbackSubject = 'Welcome to Skillora - Developer Registration Confirmed (' + dev.Developer_ID__c + ')';
                welcomeReq.fallbackBody =
                    'Hello ' + dev.Name + ',\n\n' +
                    'Your Skillora developer profile has been registered.\n' +
                    'Developer ID: ' + dev.Developer_ID__c + '\n' +
                    'Profile Status: ' + dev.Profile_Status__c + '\n' +
                    'Availability: ' + dev.Availability__c + '\n\n' +
                    'Regards,\nSkillora Platform Team';
                requests.add(welcomeReq);
            }

            // Admin registration notification
            String adminSubject = 'Skillora Admin - New Developer Registered: ' + dev.Developer_ID__c;
            String adminBody =
                'A new developer has registered on Skillora.\n\n' +
                'Name: ' + SkilloraEmailNotification.safeStr(dev.Name) + '\n' +
                'Developer ID: ' + SkilloraEmailNotification.safeStr(dev.Developer_ID__c) + '\n' +
                'Email: ' + SkilloraEmailNotification.safeStr(dev.Email__c) + '\n' +
                'Experience Level: ' + SkilloraEmailNotification.safeStr(dev.Experience_Level__c) + '\n' +
                'Years of Experience: ' + SkilloraEmailNotification.safeStr(dev.Years_of_Experience__c) + '\n' +
                'Status: ' + SkilloraEmailNotification.safeStr(dev.Profile_Status__c) + '\n' +
                'Availability: ' + SkilloraEmailNotification.safeStr(dev.Availability__c);

            requests.add(SkilloraEmailNotification.buildAdminRequest(
                'Admin - Developer Registration',
                dev.Id,
                adminSubject,
                adminBody
            ));
        }

        SkilloraEmailNotification.sendBulk(requests);
    }
}
