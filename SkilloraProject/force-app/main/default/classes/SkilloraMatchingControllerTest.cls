@IsTest
private class SkilloraMatchingControllerTest {

    @IsTest
    static void testSkillMatchingScoringOrderingAndEligibility() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c apexSkill = SkilloraTestDataFactory.createSkill('Apex', 'Salesforce');
        Skill__c lwcSkill = SkilloraTestDataFactory.createSkill('LWC', 'Frontend');
        Skill__c pythonSkill = SkilloraTestDataFactory.createSkill('Python', 'Programming');

        Project__c proj = SkilloraTestDataFactory.createProject(
            'SF Enterprise App', 'Draft', 2, Date.today(), Date.today().addDays(30), 'Salesforce'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, apexSkill.Id, 'Advanced', 3, 60);
        SkilloraTestDataFactory.addProjectSkill(proj.Id, lwcSkill.Id, 'Intermediate', 2, 40);

        // Strong certified available match
        Developer__c devBest = SkilloraTestDataFactory.createDeveloper(
            'Best Match', 'best@skillora-test.com', 'Active', 'Available', 'Expert', 5, 4.9
        );
        SkilloraTestDataFactory.addDeveloperSkill(devBest.Id, apexSkill.Id, 'Expert', 5, true);
        SkilloraTestDataFactory.addDeveloperSkill(devBest.Id, lwcSkill.Id, 'Advanced', 3, true);

        // Partial match (lower exp + missing LWC)
        Developer__c devPartial = SkilloraTestDataFactory.createDeveloper(
            'Partial Match', 'partial@skillora-test.com', 'Active', 'Available', 'Intermediate', 2, 4.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(devPartial.Id, apexSkill.Id, 'Intermediate', 1, false);

        // Zero matching skills — regression test ensuring NO +5 availability bonus!
        Developer__c devNoMatch = SkilloraTestDataFactory.createDeveloper(
            'No Match Dev', 'nomatch@skillora-test.com', 'Active', 'Available', 'Expert', 6, 5.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(devNoMatch.Id, pythonSkill.Id, 'Expert', 6, true);

        // Inactive developer — should be excluded completely
        Developer__c devInactive = SkilloraTestDataFactory.createDeveloper(
            'Inactive Dev', 'inactive@skillora-test.com', 'Inactive', 'Available', 'Expert', 8, 5.0
        );
        SkilloraTestDataFactory.addDeveloperSkill(devInactive.Id, apexSkill.Id, 'Expert', 8, true);

        // Unavailable developer — scored but marked ineligible
        Developer__c devUnavailable = SkilloraTestDataFactory.createDeveloper(
            'Unavailable Dev', 'unavail@skillora-test.com', 'Active', 'Unavailable', 'Expert', 6, 4.7
        );
        SkilloraTestDataFactory.addDeveloperSkill(devUnavailable.Id, apexSkill.Id, 'Expert', 6, false);

        Test.startTest();
        List<SkilloraMatchingController.DeveloperMatch> matches =
            SkilloraMatchingController.getMatches(proj.Id);
        Test.stopTest();

        System.assertEquals(4, matches.size(), 'Inactive developer should be excluded.');
        System.assertEquals(devBest.Id, matches[0].developerId, 'Highest score should appear first.');
        System.assertEquals(true, matches[0].isEligible, 'Best match should be eligible.');
        System.assertEquals(100.00, matches[0].matchScore, 'Full match + bonus caps at 100.');

        Map<Id, SkilloraMatchingController.DeveloperMatch> byDev = new Map<Id, SkilloraMatchingController.DeveloperMatch>();
        for (SkilloraMatchingController.DeveloperMatch m : matches) {
            byDev.put(m.developerId, m);
        }

        System.assertEquals(0, byDev.get(devNoMatch.Id).matchScore, '0 matched skills must yield score 0 (no +5 bonus).');
        System.assertEquals(false, byDev.get(devNoMatch.Id).isEligible, 'Developer with 0 matched skills must be ineligible.');
        System.assertEquals(false, byDev.get(devUnavailable.Id).isEligible, 'Unavailable developer must be ineligible.');
        System.assert(byDev.get(devPartial.Id).matchScore > 0 && byDev.get(devPartial.Id).matchScore < byDev.get(devBest.Id).matchScore,
            'Partial match should score between 0 and best match.');
    }

    @IsTest
    static void testGetMatchesNullOrNoSkills() {
        Project__c proj = SkilloraTestDataFactory.createProject(
            'Skillless Project', 'Draft', 2, Date.today(), Date.today().addDays(15), 'Other'
        );

        Test.startTest();
        System.assertEquals(0, SkilloraMatchingController.getMatches(null).size());
        System.assertEquals(0, SkilloraMatchingController.getMatches(proj.Id).size());
        System.assertEquals(0, SkilloraMatchingController.getMatchesByProject(new Set<Id>()).size());
        Test.stopTest();
    }
}
