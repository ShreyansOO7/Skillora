trigger ProjectTrigger on Project__c (after insert, after update) {

    Set<Id> openProjectIds = new Set<Id>();
    Set<Id> completedProjectIds = new Set<Id>();
    Set<Id> availabilityRefreshProjectIds = new Set<Id>();

    for (Project__c proj : Trigger.new) {
        if (Trigger.isInsert) {
            if (proj.Status__c == 'Open') {
                openProjectIds.add(proj.Id);
            }
        } else if (Trigger.isUpdate) {
            Project__c oldProj = Trigger.oldMap.get(proj.Id);

            if (proj.Status__c == 'Open' && oldProj.Status__c != 'Open') {
                openProjectIds.add(proj.Id);
            }

            Boolean becameCompleted = proj.Status__c == 'Completed' && oldProj.Status__c != 'Completed';
            Boolean becameCancelled = proj.Status__c == 'Cancelled' && oldProj.Status__c != 'Cancelled';
            Boolean deadlineChanged = proj.Deadline__c != oldProj.Deadline__c;

            if (becameCompleted) {
                completedProjectIds.add(proj.Id);
                availabilityRefreshProjectIds.add(proj.Id);
            } else if (becameCancelled || deadlineChanged) {
                availabilityRefreshProjectIds.add(proj.Id);
            }
        }
    }

    // Bulkified invocations (no SOQL / DML / email inside loops)
    if (!openProjectIds.isEmpty()) {
        SkilloraProjectEmailHandler.sendProjectNotifications(openProjectIds);
    }

    if (!availabilityRefreshProjectIds.isEmpty()) {
        SkilloraAvailabilityService.refreshAvailabilityForProjects(availabilityRefreshProjectIds);
    }

    if (!completedProjectIds.isEmpty()) {
        SkilloraProjectEmailHandler.sendProjectCompletionNotifications(completedProjectIds);
    }
}
