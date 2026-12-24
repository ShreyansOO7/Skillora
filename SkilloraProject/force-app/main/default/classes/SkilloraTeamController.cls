public with sharing class SkilloraTeamController {

    private static final Set<String> VALID_TEAM_STATUSES = new Set<String>{
        'Forming', 'Active', 'Completed', 'Disbanded'
    };

    private static final Set<String> VALID_ROLES = new Set<String>{
        'Team Lead',
        'Frontend Developer',
        'Backend Developer',
        'Database Developer',
        'UI/UX Designer',
        'Tester',
        'AI/ML Engineer',
        'DevOps Engineer',
        'Other'
    };

    @AuraEnabled(cacheable=true)
    public static TeamInfo getProjectTeam(Id projectId) {
        if (projectId == null) {
            return null;
        }

        List<Team__c> teams = [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Project__r.Status__c,
                   Project__r.Team_Size__c,
                   Team_Lead__c,
                   Team_Lead__r.Name,
                   Team_Description__c,
                   Status__c,
                   Formation_Date__c
            FROM Team__c
            WHERE Project__c = :projectId
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];

        if (teams.isEmpty()) {
            return null;
        }

        Team__c team = teams[0];
        List<MemberInfo> members = getMembers(team.Id);
        return buildTeamInfo(team, members);
    }

    /**
     * Returns all Team__c records with their project details and assigned members (bulkified).
     */
    @AuraEnabled(cacheable=true)
    public static List<TeamInfo> getAllTeams() {
        List<Team__c> teams = [
            SELECT Id,
                   Name,
                   Project__c,
                   Project__r.Name,
                   Project__r.Status__c,
                   Project__r.Team_Size__c,
                   Team_Lead__c,
                   Team_Lead__r.Name,
                   Team_Description__c,
                   Status__c,
                   Formation_Date__c
            FROM Team__c
            ORDER BY CreatedDate DESC
        ];

        Set<Id> teamIds = new Set<Id>();
        for (Team__c t : teams) {
            teamIds.add(t.Id);
        }

        Map<Id, List<MemberInfo>> membersByTeam = new Map<Id, List<MemberInfo>>();
        if (!teamIds.isEmpty()) {
            for (Team_Member__c member : [
                SELECT Id,
                       Name,
                       Team__c,
                       Team__r.Name,
                       Team__r.Project__c,
                       Team__r.Project__r.Name,
                       Developer__c,
                       Developer__r.Name,
                       Developer__r.Developer_ID__c,
                       Developer__r.Email__c,
                       Role__c,
                       Joined_Date__c,
                       Match_Score__c,
                       Status__c
                FROM Team_Member__c
                WHERE Team__c IN :teamIds
                ORDER BY Joined_Date__c ASC NULLS LAST, CreatedDate ASC
            ]) {
                if (!membersByTeam.containsKey(member.Team__c)) {
                    membersByTeam.put(member.Team__c, new List<MemberInfo>());
                }
                membersByTeam.get(member.Team__c).add(toMemberInfo(member));
            }
        }

        List<TeamInfo> result = new List<TeamInfo>();
        for (Team__c team : teams) {
            List<MemberInfo> members = membersByTeam.containsKey(team.Id)
                ? membersByTeam.get(team.Id)
                : new List<MemberInfo>();
            result.add(buildTeamInfo(team, members));
        }
        return result;
    }

    /**
     * Returns all Team_Member__c records across teams with full Project -> Team -> Developer details.
     */
    @AuraEnabled(cacheable=true)
    public static List<MemberInfo> getAllTeamMembers() {
        List<MemberInfo> result = new List<MemberInfo>();
        for (Team_Member__c member : [
            SELECT Id,
                   Name,
                   Team__c,
                   Team__r.Name,
                   Team__r.Project__c,
                   Team__r.Project__r.Name,
                   Developer__c,
                   Developer__r.Name,
                   Developer__r.Developer_ID__c,
                   Developer__r.Email__c,
                   Role__c,
                   Joined_Date__c,
                   Match_Score__c,
                   Status__c
            FROM Team_Member__c
            ORDER BY CreatedDate DESC
        ]) {
            result.add(toMemberInfo(member));
        }
        return result;
    }

    /**
     * Returns Active developers for picklist selection in Team Member / Task modals.
     */
    @AuraEnabled(cacheable=true)
    public static List<DeveloperOption> getActiveDevelopers() {
        List<DeveloperOption> result = new List<DeveloperOption>();
        for (Developer__c dev : [
            SELECT Id, Name, Developer_ID__c, Email__c, Availability__c, Profile_Status__c
            FROM Developer__c
            WHERE Profile_Status__c = 'Active'
            ORDER BY Name ASC
        ]) {
            DeveloperOption opt = new DeveloperOption();
            opt.id = dev.Id;
            opt.name = dev.Name;
            opt.developerCode = dev.Developer_ID__c;
            opt.email = dev.Email__c;
            opt.availability = dev.Availability__c;
            opt.label = dev.Name + (String.isNotBlank(dev.Developer_ID__c) ? ' (' + dev.Developer_ID__c + ')' : '');
            result.add(opt);
        }
        return result;
    }

    @AuraEnabled
    public static void updateTeamStatus(Id teamId, String status) {
        if (teamId == null) {
            throw new AuraHandledException('Team ID is required.');
        }
        if (!VALID_TEAM_STATUSES.contains(status)) {
            throw new AuraHandledException('Invalid team status: ' + status);
        }
        List<Team__c> existing = [SELECT Id FROM Team__c WHERE Id = :teamId LIMIT 1];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Team not found.');
        }
        update new Team__c(Id = teamId, Status__c = status);
    }

    @AuraEnabled
    public static Id createTeam(Id projectId, String teamName, Id teamLeadId) {
        if (projectId == null) {
            throw new AuraHandledException('Project is required.');
        }

        List<Team__c> existing = [
            SELECT Id
            FROM Team__c
            WHERE Project__c = :projectId
            LIMIT 1
        ];
        if (!existing.isEmpty()) {
            throw new AuraHandledException('A team already exists for this project.');
        }

        Team__c team = new Team__c(
            Name = String.isBlank(teamName) ? 'Project Team' : teamName.trim(),
            Project__c = projectId,
            Team_Lead__c = teamLeadId,
            Status__c = 'Forming',
            Formation_Date__c = Date.today()
        );

        insert team;
        return team.Id;
    }

    /**
     * Adds a member using valid picklist values, enforces project team capacity,
     * prevents duplicate membership, and updates developer availability.
     */
    @AuraEnabled
    public static Id addMember(Id teamId, Id developerId, String role) {
        if (teamId == null || developerId == null) {
            throw new AuraHandledException('Team and Developer are required.');
        }

        List<Team__c> teams = [
            SELECT Id, Project__c, Project__r.Team_Size__c
            FROM Team__c
            WHERE Id = :teamId
            LIMIT 1
        ];
        if (teams.isEmpty()) {
            throw new AuraHandledException('Team not found.');
        }
        Team__c team = teams[0];

        // Lock parent project to protect capacity
        List<Project__c> lockedProj = [
            SELECT Id, Team_Size__c
            FROM Project__c
            WHERE Id = :team.Project__c
            FOR UPDATE
        ];
        Integer capacity = (lockedProj.isEmpty() || lockedProj[0].Team_Size__c == null || lockedProj[0].Team_Size__c < 1)
            ? 1
            : lockedProj[0].Team_Size__c.intValue();

        // Check duplicate
        List<Team_Member__c> duplicate = [
            SELECT Id
            FROM Team_Member__c
            WHERE Team__c = :teamId
            AND Developer__c = :developerId
            AND Status__c IN ('Active', 'Invited')
            LIMIT 1
        ];
        if (!duplicate.isEmpty()) {
            throw new AuraHandledException('Developer is already a team member.');
        }

        // Check capacity
        Integer activeCount = [
            SELECT COUNT()
            FROM Team_Member__c
            WHERE Team__c = :teamId
            AND Status__c IN ('Active', 'Invited')
        ];
        if (activeCount >= capacity) {
            throw new AuraHandledException('Project team has reached maximum capacity (' + capacity + ').');
        }

        // Verify developer is Active
        List<Developer__c> devs = [
            SELECT Id, Profile_Status__c, Availability__c
            FROM Developer__c
            WHERE Id = :developerId
            LIMIT 1
        ];
        if (devs.isEmpty() || devs[0].Profile_Status__c != 'Active') {
            throw new AuraHandledException('Only Active developers can be added to a team.');
        }

        String validRole = String.isBlank(role) ? 'Backend Developer' : role;
        if (validRole == 'Developer' || !VALID_ROLES.contains(validRole)) {
            validRole = 'Backend Developer';
        }

        Team_Member__c member = new Team_Member__c(
            Team__c = teamId,
            Developer__c = developerId,
            Role__c = validRole,
            Joined_Date__c = Date.today(),
            Status__c = 'Active'
        );

        insert member;
        SkilloraAvailabilityService.markDevelopersUnavailable(new Set<Id>{ developerId });
        return member.Id;
    }

    @AuraEnabled
    public static void removeMember(Id teamMemberId) {
        if (teamMemberId == null) {
            return;
        }

        List<Team_Member__c> records = [
            SELECT Id, Developer__c, Status__c
            FROM Team_Member__c
            WHERE Id = :teamMemberId
            LIMIT 1
        ];
        if (records.isEmpty()) {
            return;
        }

        Team_Member__c member = records[0];
        update new Team_Member__c(Id = member.Id, Status__c = 'Removed');

        if (member.Developer__c != null) {
            SkilloraAvailabilityService.refreshDeveloperAvailability(new Set<Id>{ member.Developer__c });
        }
    }

    private static List<MemberInfo> getMembers(Id teamId) {
        List<MemberInfo> result = new List<MemberInfo>();

        for (Team_Member__c member : [
            SELECT Id,
                   Name,
                   Team__c,
                   Team__r.Name,
                   Team__r.Project__c,
                   Team__r.Project__r.Name,
                   Developer__c,
                   Developer__r.Name,
                   Developer__r.Developer_ID__c,
                   Developer__r.Email__c,
                   Role__c,
                   Joined_Date__c,
                   Match_Score__c,
                   Status__c
            FROM Team_Member__c
            WHERE Team__c = :teamId
            ORDER BY Joined_Date__c ASC NULLS LAST, CreatedDate ASC
        ]) {
            result.add(toMemberInfo(member));
        }

        return result;
    }

    private static TeamInfo buildTeamInfo(Team__c team, List<MemberInfo> members) {
        TeamInfo result = new TeamInfo();
        result.id = team.Id;
        result.name = team.Name;
        result.projectId = team.Project__c;
        result.projectName = team.Project__r != null ? team.Project__r.Name : '';
        result.projectStatus = team.Project__r != null ? team.Project__r.Status__c : '';
        result.teamLeadId = team.Team_Lead__c;
        result.teamLeadName = team.Team_Lead__r != null ? team.Team_Lead__r.Name : '';
        result.description = team.Team_Description__c;
        result.status = team.Status__c;
        result.formationDate = team.Formation_Date__c;
        result.capacity = team.Project__r != null ? team.Project__r.Team_Size__c : null;
        result.members = members == null ? new List<MemberInfo>() : members;
        Integer active = 0;
        for (MemberInfo m : result.members) {
            if (m.status == 'Active' || m.status == 'Invited') {
                active++;
            }
        }
        result.activeMemberCount = active;
        result.memberCount = result.members.size();
        return result;
    }

    private static MemberInfo toMemberInfo(Team_Member__c member) {
        MemberInfo info = new MemberInfo();
        info.id = member.Id;
        info.memberName = member.Name;
        info.teamId = member.Team__c;
        info.teamName = member.Team__r != null ? member.Team__r.Name : null;
        info.projectId = (member.Team__r != null) ? member.Team__r.Project__c : null;
        info.projectName = (member.Team__r != null && member.Team__r.Project__r != null)
            ? member.Team__r.Project__r.Name
            : null;
        info.developerId = member.Developer__c;
        info.developerName = member.Developer__r != null ? member.Developer__r.Name : null;
        info.developerCode = member.Developer__r != null ? member.Developer__r.Developer_ID__c : null;
        info.developerEmail = member.Developer__r != null ? member.Developer__r.Email__c : null;
        info.role = member.Role__c;
        info.joinDate = member.Joined_Date__c;
        info.matchScore = member.Match_Score__c;
        info.status = member.Status__c;
        return info;
    }

    public class TeamInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String projectStatus;
        @AuraEnabled public Id teamLeadId;
        @AuraEnabled public String teamLeadName;
        @AuraEnabled public String description;
        @AuraEnabled public String status;
        @AuraEnabled public Date formationDate;
        @AuraEnabled public Decimal capacity;
        @AuraEnabled public Integer activeMemberCount;
        @AuraEnabled public Integer memberCount;
        @AuraEnabled public List<MemberInfo> members;
    }

    public class MemberInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String memberName;
        @AuraEnabled public Id teamId;
        @AuraEnabled public String teamName;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerName;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String developerEmail;
        @AuraEnabled public String role;
        @AuraEnabled public Date joinDate;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public String status;
    }

    public class DeveloperOption {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String email;
        @AuraEnabled public String availability;
        @AuraEnabled public String label;
    }
}
