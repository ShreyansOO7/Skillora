trigger AccoTrig on Account (after update) {
    Set<Id> accountIds = new Set<Id>();
    for (Account acc : Trigger.new) {
        Account oldAcc = Trigger.oldMap.get(acc.Id);
        if (acc.OwnerId != oldAcc.OwnerId) {
            accountIds.add(acc.Id);
        }
    }
    if (!accountIds.isEmpty()) {
        List<Contact> contactsToUpdate = [
            SELECT Id, OwnerId, AccountId
            FROM Contact
            WHERE AccountId IN :accountIds
        ];
        Map<Id, Account> accMap = new Map<Id, Account>(Trigger.new);
        for (Contact con : contactsToUpdate) {
            con.OwnerId = accMap.get(con.AccountId).OwnerId;
        }
        update contactsToUpdate;
    }
}