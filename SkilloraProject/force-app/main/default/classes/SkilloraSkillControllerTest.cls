@IsTest
private class SkilloraSkillControllerTest {

    @IsTest
    static void testSkillCrudDuplicateAndSafeDelete() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Test.startTest();
        List<String> cats = SkilloraSkillController.getSkillCategories();
        System.assert(cats.size() > 0, 'Categories should load from picklist describe.');

        Id skillId = SkilloraSkillController.createSkill('Rust', 'Programming', 'Systems programming language', 'Active');
        System.assertNotEquals(null, skillId);

        // Case-insensitive duplicate prevention
        Boolean dupThrown = false;
        try {
            SkilloraSkillController.createSkill('rust', 'Programming', 'Dup', 'Active');
        } catch (AuraHandledException ex) {
            dupThrown = true;
        }
        System.assertEquals(true, dupThrown, 'Duplicate skill name must be rejected.');

        SkilloraSkillController.updateSkill(skillId, 'Rust Lang', 'Backend', 'Updated desc', 'Active');

        // Link to a developer skill -> safe delete must block
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'Rust Dev', 'rustdev@skillora-test.com', 'Active', 'Available', 'Advanced', 3, 4.7
        );
        Id dsId = SkilloraDeveloperSkillController.addDeveloperSkill(
            dev.Id, skillId, 'Advanced', 3, true, Date.today()
        );
        System.assertNotEquals(null, dsId);

        // Duplicate developer-skill pair must block
        Boolean dupDsThrown = false;
        try {
            SkilloraDeveloperSkillController.addDeveloperSkill(dev.Id, skillId, 'Expert', 4, false, Date.today());
        } catch (AuraHandledException ex) {
            dupDsThrown = true;
        }
        System.assertEquals(true, dupDsThrown, 'Duplicate developer-skill pair must be rejected.');

        // Safe delete check
        Boolean safeDelThrown = false;
        try {
            SkilloraSkillController.deleteSkill(skillId);
        } catch (AuraHandledException ex) {
            safeDelThrown = true;
        }
        System.assertEquals(true, safeDelThrown, 'Referenced skill must not be deleted.');

        // Usage counts & grouped summary
        List<SkilloraSkillController.SkillRow> skillRows = SkilloraSkillController.getSkillsWithUsage();
        Boolean found = false;
        for (SkilloraSkillController.SkillRow r : skillRows) {
            if (r.id == skillId) {
                found = true;
                System.assertEquals(1, r.developerCount);
                System.assertEquals(1, r.availableDeveloperCount);
                System.assertEquals(false, r.canDelete);
            }
        }
        System.assertEquals(true, found);

        System.assert(SkilloraDeveloperSkillController.getDeveloperSkills(dev.Id, skillId).size() == 1);
        System.assert(SkilloraDeveloperSkillController.getSkillsGroupedSummary().size() >= 1);
        System.assert(SkilloraDeveloperSkillController.getPickerOptions().developers.size() >= 1);

        SkilloraDeveloperSkillController.updateDeveloperSkill(dsId, 'Expert', 4, true, Date.today());
        SkilloraDeveloperSkillController.deleteDeveloperSkill(dsId);

        // Now unreferenced skill deletes cleanly
        SkilloraSkillController.deleteSkill(skillId);
        System.assertEquals(0, [SELECT COUNT() FROM Skill__c WHERE Id = :skillId]);
        Test.stopTest();
    }
}
