trigger DeveloperSkillTrigger on Developer_Skill__c (after insert, after update) {

    Set<Id> affectedSkillIds = new Set<Id>();

    for (Developer_Skill__c ds : Trigger.new) {
        if (ds.Developer__c == null || ds.Skill__c == null) {
            continue;
        }

        if (Trigger.isInsert) {
            affectedSkillIds.add(ds.Skill__c);
        } else if (Trigger.isUpdate) {
            Developer_Skill__c oldDs = Trigger.oldMap.get(ds.Id);
            Boolean relevantChange =
                ds.Developer__c != oldDs.Developer__c ||
                ds.Skill__c != oldDs.Skill__c ||
                ds.Experience_Level__c != oldDs.Experience_Level__c ||
                ds.Years_of_Experience__c != oldDs.Years_of_Experience__c ||
                ds.Certified__c != oldDs.Certified__c;

            if (relevantChange) {
                affectedSkillIds.add(ds.Skill__c);
            }
        }
    }

    if (affectedSkillIds.isEmpty()) {
        return;
    }

    // Find all Open projects requiring any of the affected skills.
    // SkilloraProjectEmailHandler enforces persistent Email_Log__c deduplication,
    // so only newly eligible developers receive Project Notification emails.
    Set<Id> openProjectIds = new Set<Id>();
    for (Project_Skill__c ps : [
        SELECT Project__c
        FROM Project_Skill__c
        WHERE Skill__c IN :affectedSkillIds
        AND Project__c != null
        AND Project__r.Status__c = 'Open'
    ]) {
        openProjectIds.add(ps.Project__c);
    }

    if (!openProjectIds.isEmpty()) {
        SkilloraProjectEmailHandler.sendProjectNotifications(openProjectIds);
    }
}
