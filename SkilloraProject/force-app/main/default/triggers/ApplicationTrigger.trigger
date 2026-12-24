trigger ApplicationTrigger on Application__c (
    before insert,
    after insert,
    after update
) {
    if (Trigger.isBefore && Trigger.isInsert) {
        SkilloraProjectAllocationHandler.handleBeforeInsert(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isInsert) {
        // FCFS allocation handles validation, capacity locking, status updates,
        // team creation, availability updates, and notifications.
        SkilloraProjectAllocationHandler.handleClaims(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        List<Application__c> newlyAccepted = new List<Application__c>();
        List<Application__c> newlyRejected = new List<Application__c>();

        for (Application__c app : Trigger.new) {
            Application__c oldApp = Trigger.oldMap.get(app.Id);
            if (app.Status__c == 'Accepted' && oldApp.Status__c != 'Accepted') {
                newlyAccepted.add(app);
            } else if (app.Status__c == 'Rejected' && oldApp.Status__c != 'Rejected') {
                newlyRejected.add(app);
            }
        }

        if (!newlyAccepted.isEmpty()) {
            SkilloraApplicationHandler.createTeamMembers(newlyAccepted);
        }

        if (!newlyAccepted.isEmpty() || !newlyRejected.isEmpty()) {
            SkilloraProjectAllocationHandler.handleStatusChangeEmails(newlyAccepted, newlyRejected);
        }
    }
}
