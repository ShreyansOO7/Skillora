public with sharing class SkilloraAvailabilityBatch implements Database.Batchable<SObject>, Database.Stateful {

    public Integer developersUpdated = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Profile_Status__c = 'Active'
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Developer__c> scope) {
        Set<Id> devIds = new Set<Id>();
        for (Developer__c dev : scope) {
            devIds.add(dev.Id);
        }
        developersUpdated += SkilloraAvailabilityService.refreshDeveloperAvailability(devIds);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('SkilloraAvailabilityBatch completed. Developers updated: ' + developersUpdated);
    }
}
