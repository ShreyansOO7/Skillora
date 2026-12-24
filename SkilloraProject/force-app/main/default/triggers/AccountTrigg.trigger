trigger AccountTrigg on Account (before delete) {
    for(Account acc : Trigger.old) {
        List<Contact> conList = [ SELECT Id FROM Contact WHERE AccountId = :acc.Id ];
        if(conList.size() > 0) {
            acc.addError('Cannot delete Account.');
        }
    }
}