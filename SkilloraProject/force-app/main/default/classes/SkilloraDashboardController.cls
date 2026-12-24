public with sharing class SkilloraDashboardController {

    @AuraEnabled(cacheable=true)
    public static DashboardData getDashboardData() {
        DashboardData data = new DashboardData();

        // Governor-limit-safe aggregate counts (collapses 15 COUNT queries into just 6 SOQL calls total)
        data.skillCount = [SELECT COUNT() FROM Skill__c];
        data.teamCount = [SELECT COUNT() FROM Team__c];
        data.taskCount = [SELECT COUNT() FROM Project_Task__c];

        // 1. Developers aggregate (Profile_Status__c + Availability__c)
        Map<String, Integer> availBuckets = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT Profile_Status__c ps, Availability__c av, COUNT(Id) cnt
            FROM Developer__c
            GROUP BY Profile_Status__c, Availability__c
        ]) {
            String ps = ar.get('ps') == null ? '' : String.valueOf(ar.get('ps'));
            String av = ar.get('av') == null ? 'Unspecified' : String.valueOf(ar.get('av'));
            Integer cnt = (Integer) ar.get('cnt');
            data.developerCount += cnt;
            if (ps == 'Active') {
                data.activeDeveloperCount += cnt;
                if (av == 'Available') {
                    data.availableDeveloperCount += cnt;
                }
            }
            if (av == 'Unavailable' || av == 'Busy') {
                data.unavailableDeveloperCount += cnt;
            }
            availBuckets.put(av, (availBuckets.containsKey(av) ? availBuckets.get(av) : 0) + cnt);
        }
        data.developerAvailabilityBreakdown = buildStatusBreakdownFromMap(availBuckets, data.developerCount);

        // 2. Projects aggregate (Status__c)
        Map<String, Integer> projBuckets = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT Status__c st, COUNT(Id) cnt
            FROM Project__c
            GROUP BY Status__c
        ]) {
            String st = ar.get('st') == null ? 'Unspecified' : String.valueOf(ar.get('st'));
            Integer cnt = (Integer) ar.get('cnt');
            data.projectCount += cnt;
            if (st == 'Open') data.openProjectCount += cnt;
            if (st == 'Team Formation' || st == 'Claimed' || st == 'In Progress') data.ongoingProjectCount += cnt;
            if (st == 'Completed') data.completedProjectCount += cnt;
            if (st != 'Completed' && st != 'Cancelled') data.activeProjectCount += cnt;
            projBuckets.put(st, cnt);
        }
        data.projectStatusBreakdown = buildStatusBreakdownFromMap(projBuckets, data.projectCount);

        // 3. Applications aggregate (Status__c)
        Map<String, Integer> appBuckets = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT Status__c st, COUNT(Id) cnt
            FROM Application__c
            GROUP BY Status__c
        ]) {
            String st = ar.get('st') == null ? 'Unspecified' : String.valueOf(ar.get('st'));
            Integer cnt = (Integer) ar.get('cnt');
            data.applicationCount += cnt;
            if (st == 'Pending') data.pendingApplicationCount += cnt;
            if (st == 'Accepted') data.acceptedApplicationCount += cnt;
            if (st == 'Rejected') data.rejectedApplicationCount += cnt;
            appBuckets.put(st, cnt);
        }
        data.applicationStatusBreakdown = buildStatusBreakdownFromMap(appBuckets, data.applicationCount);

        data.recentProjects = getRecentProjects();
        data.availableDevelopers = getAvailableDevelopers();
        data.topRatedDevelopers = getTopRatedDevelopers();
        data.topSkills = getTopSkills();
        data.skillsDistribution = getSkillsDistribution();
        data.monthlyProjectTrend = getMonthlyProjectTrend();
        data.upcomingDeadlines = getUpcomingDeadlines();
        data.recentApplications = getRecentApplications();
        data.recentActivities = getRecentActivities();
        data.teamAllocations = getTeamAllocations();

        return data;
    }

    private static List<StatusCount> buildStatusBreakdownFromMap(Map<String, Integer> buckets, Integer totalCount) {
        List<StatusCount> result = new List<StatusCount>();
        Integer safeTotal = (totalCount == null || totalCount == 0) ? 1 : totalCount;
        for (String label : buckets.keySet()) {
            Integer cnt = buckets.get(label);
            StatusCount sc = new StatusCount();
            sc.status = label;
            sc.count = cnt;
            sc.percentage = ((Decimal.valueOf(cnt) / Decimal.valueOf(safeTotal)) * 100).setScale(0);
            result.add(sc);
        }
        result.sort(new StatusCountComparator());
        return result;
    }

    public class StatusCountComparator implements Comparator<StatusCount> {
        public Integer compare(StatusCount a, StatusCount b) {
            Integer ca = a.count == null ? 0 : a.count;
            Integer cb = b.count == null ? 0 : b.count;
            if (ca != cb) return ca > cb ? -1 : 1;
            return 0;
        }
    }

    /**
     * Read-only directory endpoints for the unified Skillora SaaS Shell.
     */
    @AuraEnabled(cacheable=true)
    public static List<DeveloperDirectoryRow> getDirectoryDevelopers() {
        List<DeveloperDirectoryRow> out = new List<DeveloperDirectoryRow>();
        List<Developer__c> devs = [
            SELECT Id, Name, Developer_ID__c, Email__c, Experience_Level__c,
                   Years_of_Experience__c, Rating__c, Profile_Status__c, Availability__c, CreatedDate
            FROM Developer__c
            ORDER BY CreatedDate DESC
            LIMIT 200
        ];
        Map<Id, Integer> skillCounts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Developer__c devId, COUNT(Id) cnt
            FROM Developer_Skill__c
            WHERE Developer__c != null
            GROUP BY Developer__c
        ]) {
            skillCounts.put((Id) ar.get('devId'), (Integer) ar.get('cnt'));
        }
        for (Developer__c d : devs) {
            DeveloperDirectoryRow r = new DeveloperDirectoryRow();
            r.id = d.Id;
            r.name = d.Name;
            r.developerCode = d.Developer_ID__c;
            r.email = d.Email__c;
            r.experienceLevel = d.Experience_Level__c;
            r.yearsOfExperience = d.Years_of_Experience__c;
            r.rating = d.Rating__c;
            r.profileStatus = d.Profile_Status__c;
            r.availability = d.Availability__c;
            r.skillCount = skillCounts.containsKey(d.Id) ? skillCounts.get(d.Id) : 0;
            out.add(r);
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static List<ProjectSkillDirectoryRow> getDirectoryProjectSkills() {
        List<ProjectSkillDirectoryRow> out = new List<ProjectSkillDirectoryRow>();
        for (Project_Skill__c ps : [
            SELECT Id, Project__c, Project__r.Name, Project__r.Status__c,
                   Skill__c, Skill__r.Name, Skill__r.Category__c,
                   Required_Level__c, Minimum_Experience__c, Priority__c, Weight__c
            FROM Project_Skill__c
            ORDER BY Project__r.Name ASC, Skill__r.Name ASC
            LIMIT 250
        ]) {
            ProjectSkillDirectoryRow r = new ProjectSkillDirectoryRow();
            r.id = ps.Id;
            r.projectId = ps.Project__c;
            r.projectName = ps.Project__r != null ? ps.Project__r.Name : '';
            r.projectStatus = ps.Project__r != null ? ps.Project__r.Status__c : '';
            r.skillId = ps.Skill__c;
            r.skillName = ps.Skill__r != null ? ps.Skill__r.Name : '';
            r.skillCategory = ps.Skill__r != null ? ps.Skill__r.Category__c : '';
            r.requiredLevel = ps.Required_Level__c;
            r.minimumExperience = ps.Minimum_Experience__c;
            r.priority = ps.Priority__c;
            r.weight = ps.Weight__c;
            out.add(r);
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static List<RecentApplicationInfo> getDirectoryApplications() {
        List<RecentApplicationInfo> out = new List<RecentApplicationInfo>();
        for (Application__c app : [
            SELECT Id, Name, Project__c, Project__r.Name,
                   Developer__c, Developer__r.Name, Developer__r.Developer_ID__c,
                   Status__c, Match_Score__c, Applied_Date__c, Submission_Timestamp__c, Rejection_Reason__c
            FROM Application__c
            ORDER BY Submission_Timestamp__c DESC NULLS LAST, CreatedDate DESC
            LIMIT 250
        ]) {
            RecentApplicationInfo info = new RecentApplicationInfo();
            info.id = app.Id;
            info.name = app.Name;
            info.projectId = app.Project__c;
            info.projectName = app.Project__r != null ? app.Project__r.Name : '';
            info.developerId = app.Developer__c;
            info.developerName = app.Developer__r != null ? app.Developer__r.Name : '';
            info.developerCode = app.Developer__r != null ? app.Developer__r.Developer_ID__c : '';
            info.status = app.Status__c;
            info.matchScore = app.Match_Score__c;
            info.appliedDate = app.Applied_Date__c;
            info.rejectionReason = app.Rejection_Reason__c;
            out.add(info);
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static List<EmailLogRow> getDirectoryEmailLogs() {
        List<EmailLogRow> out = new List<EmailLogRow>();
        if (!SkilloraDeveloperPortalController.isAdminOrManager()) {
            return out;
        }
        for (Email_Log__c e : [
            SELECT Id, Name, Email_Type__c, Recipient__c, Subject__c, Status__c,
                   Error_Message__c, Sent_At__c, Related_Record_Id__c, CreatedDate
            FROM Email_Log__c
            ORDER BY CreatedDate DESC
            LIMIT 150
        ]) {
            EmailLogRow r = new EmailLogRow();
            r.id = e.Id;
            r.name = e.Name;
            r.emailType = e.Email_Type__c;
            r.recipient = e.Recipient__c;
            r.subject = e.Subject__c;
            r.status = e.Status__c;
            r.errorMessage = e.Error_Message__c;
            r.sentAt = e.Sent_At__c != null ? e.Sent_At__c : e.CreatedDate;
            r.relatedRecordId = e.Related_Record_Id__c;
            out.add(r);
        }
        return out;
    }

    @AuraEnabled(cacheable=true)
    public static SettingsSnapshot getSettingsSnapshot() {
        SettingsSnapshot s = new SettingsSnapshot();
        s.orgName = UserInfo.getOrganizationName();
        s.userName = UserInfo.getName();
        s.userEmail = UserInfo.getUserEmail();
        s.isAdmin = SkilloraDeveloperPortalController.isAdminOrManager();

        System.OrgLimit singleEmail = System.OrgLimits.getMap().get('SingleEmail');
        if (singleEmail != null) {
            s.emailQuotaUsed = singleEmail.getValue();
            s.emailQuotaLimit = singleEmail.getLimit();
        }

        List<CronTrigger> jobs = [
            SELECT Id, CronJobDetail.Name, State, NextFireTime
            FROM CronTrigger
            WHERE CronJobDetail.Name LIKE '%Skillora%'
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
        s.scheduledJobs = new List<ScheduledJobRow>();
        for (CronTrigger ct : jobs) {
            ScheduledJobRow jr = new ScheduledJobRow();
            jr.id = ct.Id;
            jr.name = ct.CronJobDetail.Name;
            jr.state = ct.State;
            jr.nextFireTime = ct.NextFireTime != null ? ct.NextFireTime.format('yyyy-MM-dd HH:mm') : '—';
            s.scheduledJobs.add(jr);
        }
        s.aiConfig = SkilloraAiAssistantController.getAiConfigurationStatus();
        return s;
    }

    private static List<ProjectInfo> getRecentProjects() {
        List<ProjectInfo> result = new List<ProjectInfo>();
        for (Project__c p : [
            SELECT Id, Name, Category__c, Status__c, Priority__c, Team_Size__c, Deadline__c,
                   Is_Overdue__c, Assigned_Developer__r.Name, Assigned_Developer_ID__c
            FROM Project__c
            ORDER BY CreatedDate DESC
            LIMIT 6
        ]) {
            ProjectInfo info = new ProjectInfo();
            info.id = p.Id;
            info.name = p.Name;
            info.category = p.Category__c;
            info.status = p.Status__c;
            info.priority = p.Priority__c;
            info.teamSize = p.Team_Size__c;
            info.deadline = p.Deadline__c;
            info.isOverdue = p.Is_Overdue__c;
            info.assignedDeveloperName = p.Assigned_Developer__r != null ? p.Assigned_Developer__r.Name : null;
            info.assignedDeveloperCode = p.Assigned_Developer_ID__c;
            result.add(info);
        }
        return result;
    }

    private static List<ProjectInfo> getUpcomingDeadlines() {
        List<ProjectInfo> result = new List<ProjectInfo>();
        for (Project__c p : [
            SELECT Id, Name, Category__c, Status__c, Priority__c, Team_Size__c, Deadline__c,
                   Is_Overdue__c, Days_Remaining__c, Assigned_Developer__r.Name, Assigned_Developer_ID__c
            FROM Project__c
            WHERE Status__c NOT IN ('Completed', 'Cancelled')
            AND Deadline__c != null
            ORDER BY Deadline__c ASC
            LIMIT 6
        ]) {
            ProjectInfo info = new ProjectInfo();
            info.id = p.Id;
            info.name = p.Name;
            info.category = p.Category__c;
            info.status = p.Status__c;
            info.priority = p.Priority__c;
            info.teamSize = p.Team_Size__c;
            info.deadline = p.Deadline__c;
            info.isOverdue = p.Is_Overdue__c;
            info.daysRemaining = p.Days_Remaining__c;
            info.assignedDeveloperName = p.Assigned_Developer__r != null ? p.Assigned_Developer__r.Name : null;
            info.assignedDeveloperCode = p.Assigned_Developer_ID__c;
            result.add(info);
        }
        return result;
    }

    private static List<DeveloperInfo> getAvailableDevelopers() {
        List<DeveloperInfo> result = new List<DeveloperInfo>();
        for (Developer__c d : [
            SELECT Id, Name, Developer_ID__c, Experience_Level__c, Years_of_Experience__c,
                   Availability__c, Rating__c
            FROM Developer__c
            WHERE Profile_Status__c = 'Active'
            AND Availability__c = 'Available'
            ORDER BY Rating__c DESC NULLS LAST, Years_of_Experience__c DESC NULLS LAST, CreatedDate DESC
            LIMIT 6
        ]) {
            result.add(toDevInfo(d));
        }
        return result;
    }

    private static List<DeveloperInfo> getTopRatedDevelopers() {
        List<DeveloperInfo> result = new List<DeveloperInfo>();
        for (Developer__c d : [
            SELECT Id, Name, Developer_ID__c, Experience_Level__c, Years_of_Experience__c,
                   Availability__c, Rating__c
            FROM Developer__c
            WHERE Profile_Status__c = 'Active'
            ORDER BY Rating__c DESC NULLS LAST, Years_of_Experience__c DESC NULLS LAST, CreatedDate DESC
            LIMIT 6
        ]) {
            result.add(toDevInfo(d));
        }
        return result;
    }

    private static DeveloperInfo toDevInfo(Developer__c d) {
        DeveloperInfo info = new DeveloperInfo();
        info.id = d.Id;
        info.developerCode = d.Developer_ID__c;
        info.name = d.Name;
        info.experienceLevel = d.Experience_Level__c;
        info.yearsOfExperience = d.Years_of_Experience__c;
        info.availability = d.Availability__c;
        info.rating = d.Rating__c;
        return info;
    }

    private static List<SkillInfo> getTopSkills() {
        List<SkillInfo> result = new List<SkillInfo>();

        for (AggregateResult ar : [
            SELECT Skill__c skillId,
                   Skill__r.Name skillName,
                   Skill__r.Category__c skillCategory,
                   COUNT(Id) usageCount
            FROM Project_Skill__c
            WHERE Skill__c != null
            GROUP BY Skill__c, Skill__r.Name, Skill__r.Category__c
            ORDER BY COUNT(Id) DESC, Skill__r.Name ASC
            LIMIT 6
        ]) {
            SkillInfo info = new SkillInfo();
            info.id = (Id) ar.get('skillId');
            info.name = String.valueOf(ar.get('skillName'));
            info.category = ar.get('skillCategory') == null ? '' : String.valueOf(ar.get('skillCategory'));
            info.usageCount = (Integer) ar.get('usageCount');
            result.add(info);
        }

        if (result.isEmpty()) {
            for (Skill__c s : [
                SELECT Id, Name, Category__c
                FROM Skill__c
                WHERE Status__c = 'Active'
                ORDER BY CreatedDate DESC
                LIMIT 6
            ]) {
                SkillInfo info = new SkillInfo();
                info.id = s.Id;
                info.name = s.Name;
                info.category = s.Category__c;
                info.usageCount = 0;
                result.add(info);
            }
        }
        return result;
    }

    private static List<SkillDistInfo> getSkillsDistribution() {
        Map<Id, SkillDistInfo> mapById = new Map<Id, SkillDistInfo>();
        for (Skill__c s : [SELECT Id, Name, Category__c FROM Skill__c WHERE Status__c = 'Active' ORDER BY Name ASC LIMIT 30]) {
            SkillDistInfo sd = new SkillDistInfo();
            sd.id = s.Id;
            sd.name = s.Name;
            sd.category = String.isBlank(s.Category__c) ? 'Other' : s.Category__c;
            sd.developerCount = 0;
            sd.projectCount = 0;
            mapById.put(s.Id, sd);
        }
        for (AggregateResult ar : [
            SELECT Skill__c skillId, COUNT(Id) cnt
            FROM Developer_Skill__c
            WHERE Skill__c IN :mapById.keySet()
            GROUP BY Skill__c
        ]) {
            Id sId = (Id) ar.get('skillId');
            if (mapById.containsKey(sId)) {
                mapById.get(sId).developerCount = (Integer) ar.get('cnt');
            }
        }
        for (AggregateResult ar : [
            SELECT Skill__c skillId, COUNT(Id) cnt
            FROM Project_Skill__c
            WHERE Skill__c IN :mapById.keySet()
            GROUP BY Skill__c
        ]) {
            Id sId = (Id) ar.get('skillId');
            if (mapById.containsKey(sId)) {
                mapById.get(sId).projectCount = (Integer) ar.get('cnt');
            }
        }
        List<SkillDistInfo> listAll = new List<SkillDistInfo>(mapById.values());
        listAll.sort(new SkillDistComparator());
        List<SkillDistInfo> top = new List<SkillDistInfo>();
        for (Integer i = 0; i < Math.min(8, listAll.size()); i++) {
            top.add(listAll[i]);
        }
        return top;
    }

    private static List<MonthlyPoint> getMonthlyProjectTrend() {
        Map<String, Integer> buckets = new Map<String, Integer>();
        List<String> keys = new List<String>();
        List<String> labels = new List<String>();
        Date startAnchor = Date.today().toStartOfMonth().addMonths(-5);
        List<String> monthNames = new List<String>{ 'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec' };

        for (Integer i = 0; i < 6; i++) {
            Date d = startAnchor.addMonths(i);
            String key = d.year() + '-' + (d.month() < 10 ? '0' : '') + d.month();
            String lbl = monthNames[d.month() - 1] + ' ' + String.valueOf(d.year()).right(2);
            buckets.put(key, 0);
            keys.add(key);
            labels.add(lbl);
        }

        Datetime rangeStart = Datetime.newInstance(startAnchor, Time.newInstance(0, 0, 0, 0));
        for (Project__c p : [SELECT CreatedDate FROM Project__c WHERE CreatedDate >= :rangeStart]) {
            Integer yr = p.CreatedDate.year();
            Integer mo = p.CreatedDate.month();
            String key = yr + '-' + (mo < 10 ? '0' : '') + mo;
            if (buckets.containsKey(key)) {
                buckets.put(key, buckets.get(key) + 1);
            }
        }

        List<MonthlyPoint> out = new List<MonthlyPoint>();
        for (Integer i = 0; i < keys.size(); i++) {
            MonthlyPoint mp = new MonthlyPoint();
            mp.key = keys[i];
            mp.label = labels[i];
            mp.count = buckets.get(keys[i]);
            out.add(mp);
        }
        return out;
    }

    private static List<ActivityItem> getRecentActivities() {
        List<ActivityItem> all = new List<ActivityItem>();

        for (Project__c p : [SELECT Id, Name, Status__c, CreatedDate FROM Project__c ORDER BY CreatedDate DESC LIMIT 4]) {
            all.add(makeActivity(p.Id, 'Project__c', 'Project Created', p.Name + ' (' + p.Status__c + ')', 'utility:new', 'indigo', p.CreatedDate));
        }
        for (Application__c a : [SELECT Id, Name, Status__c, Developer__r.Name, Project__r.Name, CreatedDate FROM Application__c ORDER BY CreatedDate DESC LIMIT 4]) {
            String devN = a.Developer__r != null ? a.Developer__r.Name : 'Developer';
            String prjN = a.Project__r != null ? a.Project__r.Name : 'Project';
            all.add(makeActivity(a.Id, 'Application__c', 'Application ' + a.Status__c, devN + ' → ' + prjN, 'utility:contract', 'blue', a.CreatedDate));
        }
        for (Team__c t : [SELECT Id, Name, Status__c, CreatedDate FROM Team__c ORDER BY CreatedDate DESC LIMIT 3]) {
            all.add(makeActivity(t.Id, 'Team__c', 'Team Formed', t.Name + ' (' + t.Status__c + ')', 'utility:groups', 'teal', t.CreatedDate));
        }

        all.sort(new ActivityComparator());
        List<ActivityItem> top = new List<ActivityItem>();
        for (Integer i = 0; i < Math.min(8, all.size()); i++) {
            top.add(all[i]);
        }
        return top;
    }

    private static ActivityItem makeActivity(Id recId, String obj, String title, String detail, String icon, String tone, Datetime ts) {
        ActivityItem ai = new ActivityItem();
        ai.id = recId;
        ai.objectApiName = obj;
        ai.title = title;
        ai.detail = detail;
        ai.iconName = icon;
        ai.tone = tone;
        ai.timestamp = ts;
        ai.timeLabel = ts != null ? ts.format('dd MMM, hh:mm a') : '';
        return ai;
    }

    private static List<RecentApplicationInfo> getRecentApplications() {
        List<RecentApplicationInfo> result = new List<RecentApplicationInfo>();
        for (Application__c app : [
            SELECT Id, Name, Project__c, Project__r.Name,
                   Developer__c, Developer__r.Name, Developer__r.Developer_ID__c,
                   Status__c, Match_Score__c, Applied_Date__c, Rejection_Reason__c
            FROM Application__c
            ORDER BY CreatedDate DESC
            LIMIT 6
        ]) {
            RecentApplicationInfo info = new RecentApplicationInfo();
            info.id = app.Id;
            info.name = app.Name;
            info.projectId = app.Project__c;
            info.projectName = app.Project__r != null ? app.Project__r.Name : '';
            info.developerId = app.Developer__c;
            info.developerName = app.Developer__r != null ? app.Developer__r.Name : '';
            info.developerCode = app.Developer__r != null ? app.Developer__r.Developer_ID__c : '';
            info.status = app.Status__c;
            info.matchScore = app.Match_Score__c;
            info.appliedDate = app.Applied_Date__c;
            info.rejectionReason = app.Rejection_Reason__c;
            result.add(info);
        }
        return result;
    }

    private static List<TeamAllocationInfo> getTeamAllocations() {
        List<TeamAllocationInfo> result = new List<TeamAllocationInfo>();
        List<Team__c> teams = [
            SELECT Id, Name, Status__c, Project__c, Project__r.Name, Project__r.Team_Size__c,
                   Team_Lead__r.Name
            FROM Team__c
            ORDER BY CreatedDate DESC
            LIMIT 6
        ];
        if (teams.isEmpty()) {
            return result;
        }

        Set<Id> teamIds = new Set<Id>();
        for (Team__c t : teams) {
            teamIds.add(t.Id);
        }
        Map<Id, Integer> memberCounts = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Team__c teamId, COUNT(Id) cnt
            FROM Team_Member__c
            WHERE Team__c IN :teamIds
            AND Status__c IN ('Active', 'Invited')
            GROUP BY Team__c
        ]) {
            memberCounts.put((Id) ar.get('teamId'), (Integer) ar.get('cnt'));
        }

        for (Team__c t : teams) {
            TeamAllocationInfo info = new TeamAllocationInfo();
            info.id = t.Id;
            info.name = t.Name;
            info.projectId = t.Project__c;
            info.projectName = t.Project__r != null ? t.Project__r.Name : '';
            info.teamLeadName = t.Team_Lead__r != null ? t.Team_Lead__r.Name : 'Unassigned';
            info.status = t.Status__c;
            Integer cap = (t.Project__r != null && t.Project__r.Team_Size__c != null && t.Project__r.Team_Size__c > 0)
                ? t.Project__r.Team_Size__c.intValue()
                : 1;
            Integer cnt = memberCounts.containsKey(t.Id) ? memberCounts.get(t.Id) : 0;
            info.memberCount = cnt;
            info.capacity = cap;
            Decimal pct = (Decimal.valueOf(cnt) / Decimal.valueOf(cap)) * 100;
            info.fillPercentage = pct > 100 ? 100 : pct.setScale(0);
            result.add(info);
        }
        return result;
    }

    public class SkillDistComparator implements Comparator<SkillDistInfo> {
        public Integer compare(SkillDistInfo a, SkillDistInfo b) {
            Integer totA = (a.developerCount == null ? 0 : a.developerCount) + (a.projectCount == null ? 0 : a.projectCount);
            Integer totB = (b.developerCount == null ? 0 : b.developerCount) + (b.projectCount == null ? 0 : b.projectCount);
            if (totA != totB) return totA > totB ? -1 : 1;
            return 0;
        }
    }

    public class ActivityComparator implements Comparator<ActivityItem> {
        public Integer compare(ActivityItem a, ActivityItem b) {
            Long ta = a.timestamp != null ? a.timestamp.getTime() : 0;
            Long tb = b.timestamp != null ? b.timestamp.getTime() : 0;
            if (ta != tb) return ta > tb ? -1 : 1;
            return 0;
        }
    }

    public class DashboardData {
        @AuraEnabled public Integer skillCount;
        @AuraEnabled public Integer developerCount;
        @AuraEnabled public Integer activeDeveloperCount;
        @AuraEnabled public Integer projectCount;
        @AuraEnabled public Integer openProjectCount;
        @AuraEnabled public Integer ongoingProjectCount;
        @AuraEnabled public Integer completedProjectCount;
        @AuraEnabled public Integer teamCount;
        @AuraEnabled public Integer applicationCount;
        @AuraEnabled public Integer pendingApplicationCount;
        @AuraEnabled public Integer acceptedApplicationCount;
        @AuraEnabled public Integer rejectedApplicationCount;
        @AuraEnabled public Integer taskCount;
        @AuraEnabled public Integer activeProjectCount;
        @AuraEnabled public Integer availableDeveloperCount;
        @AuraEnabled public Integer unavailableDeveloperCount;
        @AuraEnabled public List<DeveloperInfo> availableDevelopers;
        @AuraEnabled public List<DeveloperInfo> topRatedDevelopers;
        @AuraEnabled public List<ProjectInfo> recentProjects;
        @AuraEnabled public List<ProjectInfo> upcomingDeadlines;
        @AuraEnabled public List<SkillInfo> topSkills;
        @AuraEnabled public List<SkillDistInfo> skillsDistribution;
        @AuraEnabled public List<StatusCount> developerAvailabilityBreakdown;
        @AuraEnabled public List<StatusCount> projectStatusBreakdown;
        @AuraEnabled public List<StatusCount> applicationStatusBreakdown;
        @AuraEnabled public List<MonthlyPoint> monthlyProjectTrend;
        @AuraEnabled public List<RecentApplicationInfo> recentApplications;
        @AuraEnabled public List<ActivityItem> recentActivities;
        @AuraEnabled public List<TeamAllocationInfo> teamAllocations;

        public DashboardData() {
            skillCount = 0; developerCount = 0; activeDeveloperCount = 0;
            projectCount = 0; openProjectCount = 0; ongoingProjectCount = 0; completedProjectCount = 0;
            teamCount = 0; applicationCount = 0; pendingApplicationCount = 0;
            acceptedApplicationCount = 0; rejectedApplicationCount = 0;
            taskCount = 0; activeProjectCount = 0; availableDeveloperCount = 0; unavailableDeveloperCount = 0;
            availableDevelopers = new List<DeveloperInfo>();
            topRatedDevelopers = new List<DeveloperInfo>();
            recentProjects = new List<ProjectInfo>();
            upcomingDeadlines = new List<ProjectInfo>();
            topSkills = new List<SkillInfo>();
            skillsDistribution = new List<SkillDistInfo>();
            developerAvailabilityBreakdown = new List<StatusCount>();
            projectStatusBreakdown = new List<StatusCount>();
            applicationStatusBreakdown = new List<StatusCount>();
            monthlyProjectTrend = new List<MonthlyPoint>();
            recentApplications = new List<RecentApplicationInfo>();
            recentActivities = new List<ActivityItem>();
            teamAllocations = new List<TeamAllocationInfo>();
        }
    }

    public class StatusCount {
        @AuraEnabled public String status;
        @AuraEnabled public Integer count;
        @AuraEnabled public Decimal percentage;
    }

    public class MonthlyPoint {
        @AuraEnabled public String key;
        @AuraEnabled public String label;
        @AuraEnabled public Integer count;
    }

    public class SkillDistInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String category;
        @AuraEnabled public Integer developerCount;
        @AuraEnabled public Integer projectCount;
    }

    public class ActivityItem {
        @AuraEnabled public Id id;
        @AuraEnabled public String objectApiName;
        @AuraEnabled public String title;
        @AuraEnabled public String detail;
        @AuraEnabled public String iconName;
        @AuraEnabled public String tone;
        @AuraEnabled public Datetime timestamp;
        @AuraEnabled public String timeLabel;
    }

    public class DeveloperInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String name;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public String availability;
        @AuraEnabled public Decimal rating;
    }

    public class ProjectInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String category;
        @AuraEnabled public String status;
        @AuraEnabled public String priority;
        @AuraEnabled public Decimal teamSize;
        @AuraEnabled public Date deadline;
        @AuraEnabled public Decimal daysRemaining;
        @AuraEnabled public Boolean isOverdue;
        @AuraEnabled public String assignedDeveloperName;
        @AuraEnabled public String assignedDeveloperCode;
    }

    public class SkillInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String category;
        @AuraEnabled public Integer usageCount;
    }

    public class RecentApplicationInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerName;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public Date appliedDate;
        @AuraEnabled public String rejectionReason;
    }

    public class TeamAllocationInfo {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String teamLeadName;
        @AuraEnabled public String status;
        @AuraEnabled public Integer memberCount;
        @AuraEnabled public Integer capacity;
        @AuraEnabled public Decimal fillPercentage;
    }

    public class DeveloperDirectoryRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String email;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public Decimal rating;
        @AuraEnabled public String profileStatus;
        @AuraEnabled public String availability;
        @AuraEnabled public Integer skillCount;
    }

    public class ProjectSkillDirectoryRow {
        @AuraEnabled public Id id;
        @AuraEnabled public Id projectId;
        @AuraEnabled public String projectName;
        @AuraEnabled public String projectStatus;
        @AuraEnabled public Id skillId;
        @AuraEnabled public String skillName;
        @AuraEnabled public String skillCategory;
        @AuraEnabled public String requiredLevel;
        @AuraEnabled public Decimal minimumExperience;
        @AuraEnabled public String priority;
        @AuraEnabled public Decimal weight;
    }

    public class EmailLogRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String emailType;
        @AuraEnabled public String recipient;
        @AuraEnabled public String subject;
        @AuraEnabled public String status;
        @AuraEnabled public String errorMessage;
        @AuraEnabled public Datetime sentAt;
        @AuraEnabled public String relatedRecordId;
    }

    public class ScheduledJobRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String state;
        @AuraEnabled public String nextFireTime;
    }

    public class SettingsSnapshot {
        @AuraEnabled public String orgName;
        @AuraEnabled public String userName;
        @AuraEnabled public String userEmail;
        @AuraEnabled public Boolean isAdmin;
        @AuraEnabled public Integer emailQuotaUsed;
        @AuraEnabled public Integer emailQuotaLimit;
        @AuraEnabled public List<ScheduledJobRow> scheduledJobs;
        @AuraEnabled public SkilloraAiAssistantController.AiConfigStatus aiConfig;
    }
}
