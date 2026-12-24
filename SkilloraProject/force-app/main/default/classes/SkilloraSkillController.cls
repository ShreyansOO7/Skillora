public with sharing class SkilloraSkillController {

    private static final Set<String> VALID_STATUSES = new Set<String>{ 'Active', 'Inactive' };

    @AuraEnabled(cacheable=true)
    public static List<SkillRow> getSkillsWithUsage() {
        List<Skill__c> skills = [
            SELECT Id, Name, Category__c, Description__c, Status__c, CreatedDate, LastModifiedDate
            FROM Skill__c
            ORDER BY Name ASC
        ];

        Set<Id> skillIds = new Set<Id>();
        for (Skill__c s : skills) {
            skillIds.add(s.Id);
        }

        Map<Id, Integer> devCounts = new Map<Id, Integer>();
        Map<Id, Integer> availDevCounts = new Map<Id, Integer>();
        Map<Id, Integer> projCounts = new Map<Id, Integer>();

        if (!skillIds.isEmpty()) {
            for (AggregateResult ar : [
                SELECT Skill__c skillId, COUNT(Id) cnt
                FROM Developer_Skill__c
                WHERE Skill__c IN :skillIds
                GROUP BY Skill__c
            ]) {
                devCounts.put((Id) ar.get('skillId'), (Integer) ar.get('cnt'));
            }

            for (AggregateResult ar : [
                SELECT Skill__c skillId, COUNT(Id) cnt
                FROM Developer_Skill__c
                WHERE Skill__c IN :skillIds
                AND Developer__r.Profile_Status__c = 'Active'
                AND Developer__r.Availability__c = 'Available'
                GROUP BY Skill__c
            ]) {
                availDevCounts.put((Id) ar.get('skillId'), (Integer) ar.get('cnt'));
            }

            for (AggregateResult ar : [
                SELECT Skill__c skillId, COUNT(Id) cnt
                FROM Project_Skill__c
                WHERE Skill__c IN :skillIds
                GROUP BY Skill__c
            ]) {
                projCounts.put((Id) ar.get('skillId'), (Integer) ar.get('cnt'));
            }
        }

        List<SkillRow> rows = new List<SkillRow>();
        for (Skill__c s : skills) {
            SkillRow r = new SkillRow();
            r.id = s.Id;
            r.name = s.Name;
            r.category = String.isBlank(s.Category__c) ? 'Other' : s.Category__c;
            r.description = s.Description__c;
            r.status = String.isBlank(s.Status__c) ? 'Active' : s.Status__c;
            r.developerCount = devCounts.containsKey(s.Id) ? devCounts.get(s.Id) : 0;
            r.availableDeveloperCount = availDevCounts.containsKey(s.Id) ? availDevCounts.get(s.Id) : 0;
            r.projectCount = projCounts.containsKey(s.Id) ? projCounts.get(s.Id) : 0;
            r.canDelete = (r.developerCount == 0 && r.projectCount == 0);
            r.createdDate = s.CreatedDate;
            rows.add(r);
        }
        return rows;
    }

    @AuraEnabled(cacheable=true)
    public static List<String> getSkillCategories() {
        List<String> categories = new List<String>();
        Schema.DescribeFieldResult dfr = Skill__c.Category__c.getDescribe();
        for (Schema.PicklistEntry pe : dfr.getPicklistValues()) {
            if (pe.isActive()) {
                categories.add(pe.getValue());
            }
        }
        return categories;
    }

    @AuraEnabled
    public static Id createSkill(String name, String category, String description, String status) {
        if (String.isBlank(name)) {
            throw new AuraHandledException('Skill Name is required.');
        }
        String trimmedName = name.trim();
        String targetStatus = String.isBlank(status) ? 'Active' : status;
        if (!VALID_STATUSES.contains(targetStatus)) {
            throw new AuraHandledException('Invalid status: ' + targetStatus);
        }

        assertNoDuplicateSkill(trimmedName, null);

        Skill__c s = new Skill__c(
            Name = trimmedName,
            Category__c = String.isBlank(category) ? 'Other' : category,
            Description__c = description,
            Status__c = targetStatus
        );

        try {
            insert s;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
        return s.Id;
    }

    @AuraEnabled
    public static void updateSkill(Id skillId, String name, String category, String description, String status) {
        if (skillId == null) {
            throw new AuraHandledException('Skill ID is required.');
        }
        if (String.isBlank(name)) {
            throw new AuraHandledException('Skill Name is required.');
        }
        String trimmedName = name.trim();
        String targetStatus = String.isBlank(status) ? 'Active' : status;
        if (!VALID_STATUSES.contains(targetStatus)) {
            throw new AuraHandledException('Invalid status: ' + targetStatus);
        }

        List<Skill__c> existing = [SELECT Id FROM Skill__c WHERE Id = :skillId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Skill record not found.');
        }

        assertNoDuplicateSkill(trimmedName, skillId);

        Skill__c patch = new Skill__c(
            Id = skillId,
            Name = trimmedName,
            Category__c = String.isBlank(category) ? 'Other' : category,
            Description__c = description,
            Status__c = targetStatus
        );

        try {
            update patch;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void deleteSkill(Id skillId) {
        if (skillId == null) {
            throw new AuraHandledException('Skill ID is required.');
        }
        List<Skill__c> existing = [SELECT Id, Name FROM Skill__c WHERE Id = :skillId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Skill record not found.');
        }

        Integer devRefs = [SELECT COUNT() FROM Developer_Skill__c WHERE Skill__c = :skillId];
        Integer projRefs = [SELECT COUNT() FROM Project_Skill__c WHERE Skill__c = :skillId];

        if (devRefs > 0 || projRefs > 0) {
            throw new AuraHandledException(
                'Cannot delete "' + existing[0].Name + '" because it is linked to ' +
                devRefs + ' developer skill(s) and ' + projRefs +
                ' project requirement(s). Set its status to Inactive instead.'
            );
        }

        try {
            delete existing[0];
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    private static void assertNoDuplicateSkill(String trimmedName, Id excludeId) {
        String lower = trimmedName.toLowerCase();
        for (Skill__c s : [SELECT Id, Name FROM Skill__c WHERE Name != null]) {
            if (excludeId != null && s.Id == excludeId) {
                continue;
            }
            if (s.Name.trim().toLowerCase() == lower) {
                throw new AuraHandledException('A skill named "' + s.Name + '" already exists. Duplicate skills are not allowed.');
            }
        }
    }

    public class SkillRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String category;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public Integer developerCount;
        @AuraEnabled public Integer availableDeveloperCount;
        @AuraEnabled public Integer projectCount;
        @AuraEnabled public Boolean canDelete;
        @AuraEnabled public Datetime createdDate;
    }
}
