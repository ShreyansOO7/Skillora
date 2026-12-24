@IsTest
private class SkilloraDeveloperTriggerTest {

    @IsTest
    static void testDeveloperRegistrationDefaultsAndUniqueId() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Test.startTest();
        Developer__c dev1 = new Developer__c(
            Name = 'Aarav Mehta',
            Email__c = 'aarav.mehta@skillora-test.com',
            Experience_Level__c = 'Intermediate',
            Years_of_Experience__c = 3,
            Rating__c = 4.5,
            Profile_Status__c = null,
            Availability__c = null
        );
        Developer__c dev2 = new Developer__c(
            Name = 'Priya Nair',
            Email__c = 'priya.nair@skillora-test.com',
            Experience_Level__c = 'Advanced',
            Years_of_Experience__c = 5,
            Rating__c = 4.8
        );
        insert new List<Developer__c>{ dev1, dev2 };
        Test.stopTest();

        List<Developer__c> saved = [
            SELECT Id, Name, Developer_ID__c, Profile_Status__c, Availability__c, Email__c
            FROM Developer__c
            WHERE Id IN :new Set<Id>{ dev1.Id, dev2.Id }
            ORDER BY Developer_ID__c ASC
        ];

        System.assertEquals(2, saved.size(), 'Both developers should be saved.');
        System.assert(saved[0].Developer_ID__c.startsWith('DEV-'), 'Developer ID should follow DEV-XXXX format.');
        System.assert(saved[1].Developer_ID__c.startsWith('DEV-'), 'Second Developer ID should follow DEV-XXXX format.');
        System.assertNotEquals(saved[0].Developer_ID__c, saved[1].Developer_ID__c, 'Developer IDs must be unique.');
        System.assertEquals('Active', saved[0].Profile_Status__c, 'Default Profile Status should be Active.');
        System.assertEquals('Available', saved[0].Availability__c, 'Default Availability should be Available.');

        // Verify Email_Log__c entries were created for welcome + admin emails
        List<Email_Log__c> logs = [
            SELECT Email_Type__c, Recipient__c, Status__c
            FROM Email_Log__c
            WHERE Related_Record_Id__c IN :new Set<String>{ String.valueOf(dev1.Id), String.valueOf(dev2.Id) }
        ];
        System.assert(logs.size() >= 4, 'Should log welcome + admin notifications for both developers.');
    }

    @IsTest
    static void testDeveloperWithoutEmailDoesNotFail() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Test.startTest();
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'No Email Dev', null, 'Active', 'Available', 'Beginner', 1, 3.0
        );
        Test.stopTest();

        System.assertNotEquals(null, dev.Id);
        System.assert(dev.Developer_ID__c.startsWith('DEV-'));

        List<Email_Log__c> devWelcomeLogs = [
            SELECT Id FROM Email_Log__c
            WHERE Related_Record_Id__c = :String.valueOf(dev.Id)
            AND Email_Type__c = 'Developer Registration'
        ];
        System.assertEquals(0, devWelcomeLogs.size(), 'No welcome email should be attempted when email is blank.');
    }

    @IsTest
    static void testAdminEmailLabelAndInvalidEmailSkipped() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        System.assert(String.isNotBlank(SkilloraEmailNotification.ADMIN_EMAIL), 'Admin email Custom Label must be configured.');
        SkilloraEmailNotification.EmailRequest adminReq = SkilloraEmailNotification.buildAdminRequest(
            'Audit Test', null, 'Test Subject', 'Test Body'
        );
        System.assertEquals(SkilloraEmailNotification.ADMIN_EMAIL, adminReq.recipientEmail);
        System.assertEquals('TBD', SkilloraEmailNotification.formatDate(null));
        System.assertNotEquals('TBD', SkilloraEmailNotification.formatDate(Date.today()));
        System.assertEquals('', SkilloraEmailNotification.safeStr(null));

        SkilloraEmailNotification.EmailRequest badReq = new SkilloraEmailNotification.EmailRequest(
            'not-an-email', null, 'Invalid Format Test', null, new Map<String, String>{ 'NAME' => 'Tester' }
        );
        badReq.fallbackSubject = 'Hello {{NAME}}';
        badReq.fallbackBody = 'Body {{NAME}}';

        Test.startTest();
        SkilloraEmailNotification.sendBulk(new List<SkilloraEmailNotification.EmailRequest>{ badReq });
        Test.stopTest();

        List<Email_Log__c> skippedLogs = [
            SELECT Status__c, Error_Message__c
            FROM Email_Log__c
            WHERE Email_Type__c = 'Invalid Format Test'
        ];
        System.assertEquals(1, skippedLogs.size(), 'Invalid email should be logged as Skipped.');
        System.assertEquals('Skipped', skippedLogs[0].Status__c);
    }
}
