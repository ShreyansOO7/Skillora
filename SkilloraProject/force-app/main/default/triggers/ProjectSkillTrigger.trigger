trigger ProjectSkillTrigger on Project_Skill__c (after insert, after update) {

    Set<Id> affectedProjectIds = new Set<Id>();

    for (Project_Skill__c ps : Trigger.new) {
        if (ps.Project__c == null || ps.Skill__c == null) {
            continue;
        }

        if (Trigger.isInsert) {
            affectedProjectIds.add(ps.Project__c);
        } else if (Trigger.isUpdate) {
            Project_Skill__c oldPs = Trigger.oldMap.get(ps.Id);
            Boolean relevantChange =
                ps.Project__c != oldPs.Project__c ||
                ps.Skill__c != oldPs.Skill__c ||
                ps.Required_Level__c != oldPs.Required_Level__c ||
                ps.Minimum_Experience__c != oldPs.Minimum_Experience__c ||
                ps.Weight__c != oldPs.Weight__c;

            if (relevantChange) {
                affectedProjectIds.add(ps.Project__c);
            }
        }
    }

    if (!affectedProjectIds.isEmpty()) {
        SkilloraProjectEmailHandler.sendProjectNotifications(affectedProjectIds);
    }
}
