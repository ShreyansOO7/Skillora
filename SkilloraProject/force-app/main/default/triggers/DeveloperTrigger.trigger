trigger DeveloperTrigger on Developer__c (before insert, after insert) {
    if (Trigger.isBefore && Trigger.isInsert) {
        SkilloraDeveloperTriggerHandler.handleBeforeInsert(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isInsert) {
        SkilloraDeveloperTriggerHandler.handleAfterInsert(Trigger.new);
    }
}
