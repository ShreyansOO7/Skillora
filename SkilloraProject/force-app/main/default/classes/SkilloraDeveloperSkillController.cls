public with sharing class SkilloraDeveloperSkillController {

    private static final Set<String> VALID_LEVELS = new Set<String>{
        'Beginner', 'Intermediate', 'Advanced', 'Expert'
    };

    @AuraEnabled(cacheable=true)
    public static List<DeveloperSkillRow> getDeveloperSkills(Id developerId, Id skillId) {
        String baseQuery =
            'SELECT Id, Name, Developer__c, Developer__r.Name, Developer__r.Developer_ID__c, ' +
            'Developer__r.Profile_Status__c, Developer__r.Availability__c, Developer__r.Rating__c, ' +
            'Skill__c, Skill__r.Name, Skill__r.Category__c, Skill__r.Status__c, ' +
            'Experience_Level__c, Years_of_Experience__c, Certified__c, Last_Used__c ' +
            'FROM Developer_Skill__c WHERE Developer__c != null AND Skill__c != null';

        if (developerId != null) {
            baseQuery += ' AND Developer__c = :developerId';
        }
        if (skillId != null) {
            baseQuery += ' AND Skill__c = :skillId';
        }
        baseQuery += ' ORDER BY Skill__r.Name ASC, Developer__r.Name ASC';

        List<DeveloperSkillRow> result = new List<DeveloperSkillRow>();
        for (Developer_Skill__c ds : Database.query(baseQuery)) {
            result.add(toRow(ds));
        }
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<SkillGroupSummary> getSkillsGroupedSummary() {
        Map<Id, SkillGroupSummary> groups = new Map<Id, SkillGroupSummary>();

        for (Developer_Skill__c ds : [
            SELECT Id, Name,
                   Developer__c, Developer__r.Name, Developer__r.Developer_ID__c,
                   Developer__r.Profile_Status__c, Developer__r.Availability__c, Developer__r.Rating__c,
                   Skill__c, Skill__r.Name, Skill__r.Category__c, Skill__r.Status__c,
                   Experience_Level__c, Years_of_Experience__c, Certified__c, Last_Used__c
            FROM Developer_Skill__c
            WHERE Developer__c != null AND Skill__c != null
            ORDER BY Skill__r.Name ASC, Developer__r.Availability__c ASC, Developer__r.Name ASC
        ]) {
            if (!groups.containsKey(ds.Skill__c)) {
                SkillGroupSummary grp = new SkillGroupSummary();
                grp.skillId = ds.Skill__c;
                grp.skillName = ds.Skill__r != null ? ds.Skill__r.Name : 'Unknown Skill';
                grp.category = (ds.Skill__r != null && String.isNotBlank(ds.Skill__r.Category__c))
                    ? ds.Skill__r.Category__c
                    : 'Other';
                grp.totalDevelopers = 0;
                grp.availableDevelopers = 0;
                grp.unavailableDevelopers = 0;
                grp.certifiedCount = 0;
                grp.developers = new List<DeveloperSkillRow>();
                groups.put(ds.Skill__c, grp);
            }

            SkillGroupSummary grp = groups.get(ds.Skill__c);
            DeveloperSkillRow row = toRow(ds);
            grp.developers.add(row);
            grp.totalDevelopers++;
            if (row.profileStatus == 'Active' && row.availability == 'Available') {
                grp.availableDevelopers++;
            } else {
                grp.unavailableDevelopers++;
            }
            if (row.certified == true) {
                grp.certifiedCount++;
            }
        }

        List<SkillGroupSummary> out = new List<SkillGroupSummary>(groups.values());
        for (SkillGroupSummary grp : out) {
            grp.availabilityPercent = grp.totalDevelopers > 0
                ? Math.round((Decimal.valueOf(grp.availableDevelopers) / Decimal.valueOf(grp.totalDevelopers)) * 100)
                : 0;
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static PickerOptions getPickerOptions() {
        PickerOptions opts = new PickerOptions();
        opts.developers = new List<OptionItem>();
        opts.skills = new List<OptionItem>();

        for (Developer__c d : [
            SELECT Id, Name, Developer_ID__c, Availability__c, Profile_Status__c
            FROM Developer__c
            ORDER BY Name ASC
        ]) {
            OptionItem item = new OptionItem();
            item.value = d.Id;
            item.label = d.Name + (String.isNotBlank(d.Developer_ID__c) ? ' (' + d.Developer_ID__c + ')' : '');
            item.meta = d.Availability__c;
            opts.developers.add(item);
        }

        for (Skill__c s : [
            SELECT Id, Name, Category__c, Status__c
            FROM Skill__c
            WHERE Status__c = 'Active'
            ORDER BY Name ASC
        ]) {
            OptionItem item = new OptionItem();
            item.value = s.Id;
            item.label = s.Name + (String.isNotBlank(s.Category__c) ? ' • ' + s.Category__c : '');
            item.meta = s.Category__c;
            opts.skills.add(item);
        }

        return opts;
    }

    @AuraEnabled
    public static Id addDeveloperSkill(
        Id developerId,
        Id skillId,
        String experienceLevel,
        Decimal yearsOfExperience,
        Boolean certified,
        Date lastUsed
    ) {
        if (developerId == null || skillId == null) {
            throw new AuraHandledException('Developer and Skill are required.');
        }
        String level = String.isBlank(experienceLevel) ? 'Intermediate' : experienceLevel;
        if (!VALID_LEVELS.contains(level)) {
            throw new AuraHandledException('Invalid proficiency level: ' + level);
        }
        if (yearsOfExperience != null && yearsOfExperience < 0) {
            throw new AuraHandledException('Years of Experience cannot be negative.');
        }

        List<Developer_Skill__c> dup = [
            SELECT Id
            FROM Developer_Skill__c
            WHERE Developer__c = :developerId
            AND Skill__c = :skillId
            LIMIT 1
        ];
        if (!dup.isEmpty()) {
            throw new AuraHandledException('This developer already has the selected skill. Edit the existing entry instead.');
        }

        Developer_Skill__c ds = new Developer_Skill__c(
            Developer__c = developerId,
            Skill__c = skillId,
            Experience_Level__c = level,
            Years_of_Experience__c = yearsOfExperience,
            Certified__c = certified == true,
            Last_Used__c = lastUsed
        );

        try {
            // Existing DeveloperSkillTrigger fires automatically to notify newly matching Open projects.
            insert ds;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
        return ds.Id;
    }

    @AuraEnabled
    public static void updateDeveloperSkill(
        Id recordId,
        String experienceLevel,
        Decimal yearsOfExperience,
        Boolean certified,
        Date lastUsed
    ) {
        if (recordId == null) {
            throw new AuraHandledException('Developer Skill ID is required.');
        }
        String level = String.isBlank(experienceLevel) ? 'Intermediate' : experienceLevel;
        if (!VALID_LEVELS.contains(level)) {
            throw new AuraHandledException('Invalid proficiency level: ' + level);
        }
        if (yearsOfExperience != null && yearsOfExperience < 0) {
            throw new AuraHandledException('Years of Experience cannot be negative.');
        }

        List<Developer_Skill__c> existing = [SELECT Id FROM Developer_Skill__c WHERE Id = :recordId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Developer Skill record not found.');
        }

        Developer_Skill__c patch = new Developer_Skill__c(
            Id = recordId,
            Experience_Level__c = level,
            Years_of_Experience__c = yearsOfExperience,
            Certified__c = certified == true,
            Last_Used__c = lastUsed
        );

        try {
            update patch;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    @AuraEnabled
    public static void deleteDeveloperSkill(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Developer Skill ID is required.');
        }
        List<Developer_Skill__c> existing = [SELECT Id FROM Developer_Skill__c WHERE Id = :recordId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Developer Skill record not found.');
        }
        try {
            delete existing[0];
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }

    private static DeveloperSkillRow toRow(Developer_Skill__c ds) {
        DeveloperSkillRow r = new DeveloperSkillRow();
        r.id = ds.Id;
        r.recordName = ds.Name;
        r.developerId = ds.Developer__c;
        r.developerName = ds.Developer__r != null ? ds.Developer__r.Name : '';
        r.developerCode = ds.Developer__r != null ? ds.Developer__r.Developer_ID__c : '';
        r.profileStatus = ds.Developer__r != null ? ds.Developer__r.Profile_Status__c : '';
        r.availability = ds.Developer__r != null ? ds.Developer__r.Availability__c : '';
        r.developerRating = ds.Developer__r != null ? ds.Developer__r.Rating__c : null;
        r.skillId = ds.Skill__c;
        r.skillName = ds.Skill__r != null ? ds.Skill__r.Name : '';
        r.skillCategory = (ds.Skill__r != null && String.isNotBlank(ds.Skill__r.Category__c))
            ? ds.Skill__r.Category__c
            : 'Other';
        r.experienceLevel = String.isBlank(ds.Experience_Level__c) ? 'Beginner' : ds.Experience_Level__c;
        r.yearsOfExperience = ds.Years_of_Experience__c;
        r.certified = ds.Certified__c == true;
        r.lastUsed = ds.Last_Used__c;
        return r;
    }

    public class DeveloperSkillRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String recordName;
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerName;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String profileStatus;
        @AuraEnabled public String availability;
        @AuraEnabled public Decimal developerRating;
        @AuraEnabled public Id skillId;
        @AuraEnabled public String skillName;
        @AuraEnabled public String skillCategory;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public Boolean certified;
        @AuraEnabled public Date lastUsed;
    }

    public class SkillGroupSummary {
        @AuraEnabled public Id skillId;
        @AuraEnabled public String skillName;
        @AuraEnabled public String category;
        @AuraEnabled public Integer totalDevelopers;
        @AuraEnabled public Integer availableDevelopers;
        @AuraEnabled public Integer unavailableDevelopers;
        @AuraEnabled public Integer certifiedCount;
        @AuraEnabled public Integer availabilityPercent;
        @AuraEnabled public List<DeveloperSkillRow> developers;
    }

    public class PickerOptions {
        @AuraEnabled public List<OptionItem> developers;
        @AuraEnabled public List<OptionItem> skills;
    }

    public class OptionItem {
        @AuraEnabled public String value;
        @AuraEnabled public String label;
        @AuraEnabled public String meta;
    }
}
