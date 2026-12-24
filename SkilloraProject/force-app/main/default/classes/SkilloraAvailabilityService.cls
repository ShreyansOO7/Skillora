public with sharing class SkilloraAvailabilityService {

    public static final Set<String> CLOSED_PROJECT_STATUSES = new Set<String>{
        'Completed',
        'Cancelled'
    };

    /**
     * Marks the given developers as Unavailable (only if Active).
     */
    public static void markDevelopersUnavailable(Set<Id> developerIds) {
        if (developerIds == null || developerIds.isEmpty()) {
            return;
        }

        List<Developer__c> toUpdate = new List<Developer__c>();
        for (Developer__c dev : [
            SELECT Id, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Id IN :developerIds
            AND Profile_Status__c = 'Active'
        ]) {
            if (dev.Availability__c != 'Unavailable') {
                toUpdate.add(new Developer__c(
                    Id = dev.Id,
                    Availability__c = 'Unavailable'
                ));
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    /**
     * Returns developer Ids that are currently assigned to at least one ongoing project.
     * A project is ongoing when Status is not Completed/Cancelled AND (Deadline is null or >= today).
     * Optionally exclude a specific project Id (e.g., the project currently being applied to).
     */
    public static Set<Id> getDevelopersWithOngoingProjects(Set<Id> developerIds) {
        return getDevelopersWithOngoingProjects(developerIds, null);
    }

    public static Map<Id, Set<Id>> getOngoingProjectIdsByDeveloper(Set<Id> developerIds) {
        Map<Id, Set<Id>> result = new Map<Id, Set<Id>>();
        if (developerIds == null || developerIds.isEmpty()) {
            return result;
        }

        Date today = Date.today();

        // 1. Check active Team_Member__c assignments
        for (Team_Member__c tm : [
            SELECT Developer__c, Team__r.Project__c
            FROM Team_Member__c
            WHERE Developer__c IN :developerIds
            AND Status__c IN ('Active', 'Invited')
            AND Team__r.Project__c != null
            AND Team__r.Project__r.Status__c NOT IN :CLOSED_PROJECT_STATUSES
            AND (Team__r.Project__r.Deadline__c = null OR Team__r.Project__r.Deadline__c >= :today)
        ]) {
            if (!result.containsKey(tm.Developer__c)) {
                result.put(tm.Developer__c, new Set<Id>());
            }
            result.get(tm.Developer__c).add(tm.Team__r.Project__c);
        }

        // 2. Check direct Project__c.Assigned_Developer__c assignments
        for (Project__c proj : [
            SELECT Id, Assigned_Developer__c
            FROM Project__c
            WHERE Assigned_Developer__c IN :developerIds
            AND Status__c NOT IN :CLOSED_PROJECT_STATUSES
            AND (Deadline__c = null OR Deadline__c >= :today)
        ]) {
            if (!result.containsKey(proj.Assigned_Developer__c)) {
                result.put(proj.Assigned_Developer__c, new Set<Id>());
            }
            result.get(proj.Assigned_Developer__c).add(proj.Id);
        }

        return result;
    }

    public static Set<Id> getDevelopersWithOngoingProjects(Set<Id> developerIds, Id excludeProjectId) {
        Set<Id> busyDevs = new Set<Id>();
        Map<Id, Set<Id>> ongoingMap = getOngoingProjectIdsByDeveloper(developerIds);
        for (Id devId : ongoingMap.keySet()) {
            Set<Id> projects = ongoingMap.get(devId);
            if (excludeProjectId == null) {
                if (!projects.isEmpty()) {
                    busyDevs.add(devId);
                }
            } else {
                for (Id pId : projects) {
                    if (pId != excludeProjectId) {
                        busyDevs.add(devId);
                        break;
                    }
                }
            }
        }
        return busyDevs;
    }

    /**
     * Re-evaluates Availability__c for the specified developers.
     * - Active developers with >= 1 ongoing project -> Unavailable
     * - Active developers with 0 ongoing projects (currently Unavailable/Busy) -> Available
     * - Inactive / Pending Verification developers are never reactivated.
     */
    public static Integer refreshDeveloperAvailability(Set<Id> developerIds) {
        if (developerIds == null || developerIds.isEmpty()) {
            return 0;
        }

        Map<Id, Set<Id>> ongoingMap = getOngoingProjectIdsByDeveloper(developerIds);
        List<Developer__c> toUpdate = new List<Developer__c>();

        for (Developer__c dev : [
            SELECT Id, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Id IN :developerIds
            AND Profile_Status__c = 'Active'
        ]) {
            Boolean hasOngoing = ongoingMap.containsKey(dev.Id) && !ongoingMap.get(dev.Id).isEmpty();
            if (hasOngoing) {
                if (dev.Availability__c != 'Unavailable') {
                    toUpdate.add(new Developer__c(
                        Id = dev.Id,
                        Availability__c = 'Unavailable'
                    ));
                }
            } else {
                if (dev.Availability__c == 'Unavailable' || dev.Availability__c == 'Busy') {
                    toUpdate.add(new Developer__c(
                        Id = dev.Id,
                        Availability__c = 'Available'
                    ));
                }
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
        return toUpdate.size();
    }

    /**
     * Collects all developers associated with the specified projects and refreshes their availability.
     */
    public static void refreshAvailabilityForProjects(Set<Id> projectIds) {
        if (projectIds == null || projectIds.isEmpty()) {
            return;
        }

        Set<Id> devIds = new Set<Id>();

        for (Team_Member__c tm : [
            SELECT Developer__c
            FROM Team_Member__c
            WHERE Team__r.Project__c IN :projectIds
            AND Developer__c != null
        ]) {
            devIds.add(tm.Developer__c);
        }

        for (Project__c proj : [
            SELECT Assigned_Developer__c
            FROM Project__c
            WHERE Id IN :projectIds
            AND Assigned_Developer__c != null
        ]) {
            devIds.add(proj.Assigned_Developer__c);
        }

        if (!devIds.isEmpty()) {
            refreshDeveloperAvailability(devIds);
        }
    }
}
