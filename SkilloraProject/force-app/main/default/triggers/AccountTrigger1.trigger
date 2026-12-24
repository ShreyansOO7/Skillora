trigger AccountTrigger1 on Account (after insert) {
    if (Trigger.isInsert && Trigger.isAfter) {
        AccountTriggerHandler1.creatingContact(Trigger.new);
    }
}