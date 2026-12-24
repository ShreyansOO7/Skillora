import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getDashboardData from '@salesforce/apex/SkilloraDashboardController.getDashboardData';
import skilloraLogo from '@salesforce/resourceUrl/SkilloraLogo';

const DONUT_CIRC = 2 * Math.PI * 52; // r=52 -> 326.73
const AVAIL_COLORS = {
    Available: '#10b981',
    'Partially Available': '#3b82f6',
    Busy: '#f59e0b',
    Unavailable: '#f43f5e',
    Unspecified: '#94a3b8'
};
const PROJ_COLORS = {
    Open: '#10b981',
    'In Progress': '#3b82f6',
    'Team Formation': '#8b5cf6',
    Claimed: '#0ea5e9',
    Completed: '#4f46e5',
    Cancelled: '#f43f5e',
    Draft: '#94a3b8'
};

export default class SkilloraDashboard extends NavigationMixin(LightningElement) {
    @api embedded = false;
    skilloraLogo = skilloraLogo;

    wiredResult;

    // 12+ KPI counts
    skillCount = 0;
    developerCount = 0;
    activeDeveloperCount = 0;
    availableDeveloperCount = 0;
    unavailableDeveloperCount = 0;
    projectCount = 0;
    openProjectCount = 0;
    ongoingProjectCount = 0;
    completedProjectCount = 0;
    activeProjectCount = 0;
    applicationCount = 0;
    pendingApplicationCount = 0;
    acceptedApplicationCount = 0;
    rejectedApplicationCount = 0;
    teamCount = 0;
    taskCount = 0;

    // Charts & Lists
    availabilityDonutSegments = [];
    availabilityLegend = [];
    projectDonutSegments = [];
    projectStatusBreakdown = [];
    applicationStatusBreakdown = [];
    monthlyTrend = [];
    skillsDistribution = [];
    upcomingDeadlines = [];
    topRatedDevelopers = [];
    recentActivities = [];
    recentProjects = [];
    recentApplications = [];
    teamAllocations = [];

    isLoading = true;
    error;
    errorMessage = 'Please verify Apex class permissions and Salesforce object/field access.';

    @wire(getDashboardData)
    wiredDashboard(result) {
        this.wiredResult = result;
        const { data, error } = result;
        this.isLoading = false;

        if (data) {
            this.skillCount = data.skillCount || 0;
            this.developerCount = data.developerCount || 0;
            this.activeDeveloperCount = data.activeDeveloperCount || 0;
            this.availableDeveloperCount = data.availableDeveloperCount || 0;
            this.unavailableDeveloperCount = data.unavailableDeveloperCount || 0;
            this.projectCount = data.projectCount || 0;
            this.openProjectCount = data.openProjectCount || 0;
            this.ongoingProjectCount = data.ongoingProjectCount || 0;
            this.completedProjectCount = data.completedProjectCount || 0;
            this.activeProjectCount = data.activeProjectCount || 0;
            this.applicationCount = data.applicationCount || 0;
            this.pendingApplicationCount = data.pendingApplicationCount || 0;
            this.acceptedApplicationCount = data.acceptedApplicationCount || 0;
            this.rejectedApplicationCount = data.rejectedApplicationCount || 0;
            this.teamCount = data.teamCount || 0;
            this.taskCount = data.taskCount || 0;

            // Developer Availability Donut
            const availRaw = data.developerAvailabilityBreakdown || [];
            this.availabilityDonutSegments = this.buildDonutSegments(availRaw, this.developerCount, AVAIL_COLORS);
            this.availabilityLegend = availRaw.map(item => ({
                ...item,
                dotStyle: `background: ${AVAIL_COLORS[item.status] || '#64748b'};`
            }));

            // Project Status Donut & Breakdown
            const projRaw = data.projectStatusBreakdown || [];
            this.projectDonutSegments = this.buildDonutSegments(projRaw, this.projectCount, PROJ_COLORS);
            this.projectStatusBreakdown = projRaw.map(item => ({
                ...item,
                badgeClass: this.getProjectStatusBadge(item.status),
                barStyle: `width: ${Math.max(4, item.percentage || 0)}%; background: ${PROJ_COLORS[item.status] || '#3b82f6'};`
            }));

            // Application Status Breakdown
            this.applicationStatusBreakdown = (data.applicationStatusBreakdown || []).map(item => ({
                ...item,
                badgeClass: this.getAppStatusBadge(item.status),
                barClass: this.getAppStatusBar(item.status),
                barStyle: `width: ${Math.max(4, item.percentage || 0)}%;`
            }));

            // Monthly Project Creation Column Chart
            const rawTrend = data.monthlyProjectTrend || [];
            const maxMonth = rawTrend.reduce((mx, pt) => Math.max(mx, pt.count || 0), 1);
            this.monthlyTrend = rawTrend.map(pt => {
                const h = pt.count > 0 ? Math.max(12, Math.round((pt.count / maxMonth) * 100)) : 4;
                return {
                    ...pt,
                    colStyle: `height: ${h}%;`,
                    colClass: pt.count > 0 ? 'sk-col-bar sk-col-active' : 'sk-col-bar',
                    title: `${pt.label}: ${pt.count} project(s)`
                };
            });

            // Skills Distribution (Developers vs Projects)
            const rawDist = data.skillsDistribution || [];
            const maxDist = rawDist.reduce((mx, s) => Math.max(mx, s.developerCount || 0, s.projectCount || 0), 1);
            this.skillsDistribution = rawDist.map(s => ({
                ...s,
                devBarStyle: `width: ${s.developerCount > 0 ? Math.max(8, Math.round((s.developerCount / maxDist) * 100)) : 0}%;`,
                projBarStyle: `width: ${s.projectCount > 0 ? Math.max(8, Math.round((s.projectCount / maxDist) * 100)) : 0}%;`
            }));

            // Upcoming Deadlines
            this.upcomingDeadlines = (data.upcomingDeadlines || []).map(p => ({
                ...p,
                deadlineDisplay: p.deadline || 'TBD',
                daysLabel: p.isOverdue ? 'Overdue' : (p.daysRemaining != null ? `${p.daysRemaining}d left` : 'Active'),
                daysClass: p.isOverdue ? 'sk-badge sk-badge-rose' : (p.daysRemaining <= 5 ? 'sk-badge sk-badge-amber' : 'sk-badge sk-badge-emerald'),
                statusClass: this.getProjectStatusBadge(p.status)
            }));

            // Top Rated Developers
            this.topRatedDevelopers = (data.topRatedDevelopers || []).map(d => ({
                ...d,
                developerCode: d.developerCode || 'DEV',
                initials: this.getInitials(d.name),
                ratingDisplay: d.rating != null ? Number(d.rating).toFixed(1) : 'New',
                yearsDisplay: d.yearsOfExperience != null ? `${d.yearsOfExperience} yrs` : 'N/A',
                availClass: d.availability === 'Available' ? 'sk-badge sk-badge-emerald' : 'sk-badge sk-badge-rose'
            }));

            // Recent Activities
            this.recentActivities = (data.recentActivities || []).map(a => ({
                ...a,
                iconWrapClass: `sk-act-icon sk-act-${a.tone || 'indigo'}`
            }));

            // Recent Applications
            this.recentApplications = (data.recentApplications || []).map(a => ({
                ...a,
                developerName: a.developerName || 'Unknown',
                projectName: a.projectName || 'Unknown',
                scoreDisplay: a.matchScore != null ? `${Number(a.matchScore).toFixed(0)}%` : '—',
                statusClass: this.getAppStatusBadge(a.status)
            }));

            // Team Allocations
            this.teamAllocations = (data.teamAllocations || []).map(t => ({
                ...t,
                projectName: t.projectName || 'Unlinked',
                teamLeadName: t.teamLeadName || 'Unassigned',
                barClass: (t.fillPercentage || 0) >= 100 ? 'sk-bar-fill sk-fill-emerald' : 'sk-bar-fill sk-fill-gradient',
                barStyle: `width: ${Math.max(4, t.fillPercentage || 0)}%;`
            }));

            this.recentProjects = (data.recentProjects || []).map(p => ({
                ...p,
                category: p.category || 'General',
                deadlineDisplay: p.deadline || 'TBD',
                statusClass: this.getProjectStatusBadge(p.status),
                priorityClass: this.getPriorityBadge(p.priority)
            }));

            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.errorMessage = this.extractError(error);
        }
    }

    buildDonutSegments(items, total, colorMap) {
        const safeTotal = total > 0 ? total : 1;
        let offset = 0;
        return items.map(item => {
            const frac = (item.count || 0) / safeTotal;
            const len = frac * DONUT_CIRC;
            const seg = {
                status: item.status,
                dashArray: `${len} ${DONUT_CIRC}`,
                dashOffset: `${-offset}`,
                color: colorMap[item.status] || '#64748b'
            };
            offset += len;
            return seg;
        });
    }

    get availabilityRate() {
        return this.developerCount ? Math.round((this.availableDeveloperCount / this.developerCount) * 100) : 0;
    }
    get allocationRate() {
        return this.applicationCount ? Math.round((this.acceptedApplicationCount / this.applicationCount) * 100) : 0;
    }
    get hasAvailDonut() { return this.availabilityDonutSegments.length > 0; }
    get hasProjDonut() { return this.projectDonutSegments.length > 0; }
    get hasMonthlyTrend() { return this.monthlyTrend.length > 0; }
    get hasSkillsDist() { return this.skillsDistribution.length > 0; }
    get hasDeadlines() { return this.upcomingDeadlines.length > 0; }
    get hasTopRated() { return this.topRatedDevelopers.length > 0; }
    get hasActivities() { return this.recentActivities.length > 0; }
    get hasApps() { return this.recentApplications.length > 0; }
    get hasTeams() { return this.teamAllocations.length > 0; }
    get hasAppBreakdown() { return this.applicationStatusBreakdown.length > 0; }
    get hasRecentProjects() { return this.recentProjects.length > 0; }
    get todayLabel() {
        return new Date().toLocaleDateString(undefined, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' });
    }

    getInitials(name) {
        if (!name) return 'DV';
        const parts = name.trim().split(/\s+/);
        return parts.length >= 2 ? (parts[0][0] + parts[1][0]).toUpperCase() : name.slice(0, 2).toUpperCase();
    }

    getProjectStatusBadge(status) {
        const map = {
            Open: 'sk-badge sk-badge-emerald',
            Completed: 'sk-badge sk-badge-indigo',
            Claimed: 'sk-badge sk-badge-blue',
            'In Progress': 'sk-badge sk-badge-amber',
            'Team Formation': 'sk-badge sk-badge-violet',
            Cancelled: 'sk-badge sk-badge-rose',
            Draft: 'sk-badge sk-badge-slate'
        };
        return map[status] || 'sk-badge sk-badge-slate';
    }

    getAppStatusBadge(status) {
        const map = {
            Accepted: 'sk-badge sk-badge-emerald',
            Rejected: 'sk-badge sk-badge-rose',
            Pending: 'sk-badge sk-badge-amber',
            Shortlisted: 'sk-badge sk-badge-indigo',
            Withdrawn: 'sk-badge sk-badge-slate'
        };
        return map[status] || 'sk-badge sk-badge-slate';
    }

    getAppStatusBar(status) {
        const map = {
            Accepted: 'sk-bar-fill sk-fill-emerald',
            Rejected: 'sk-bar-fill sk-fill-rose',
            Pending: 'sk-bar-fill sk-fill-amber',
            Shortlisted: 'sk-bar-fill sk-fill-indigo'
        };
        return map[status] || 'sk-bar-fill sk-fill-slate';
    }

    getPriorityBadge(p) {
        const map = { Critical: 'sk-badge sk-badge-rose', High: 'sk-badge sk-badge-amber', Medium: 'sk-badge sk-badge-blue' };
        return map[p] || 'sk-badge sk-badge-slate';
    }

    extractError(error) {
        if (!error) return 'An unknown error occurred.';
        if (Array.isArray(error.body)) return error.body.map(e => e.message).join(', ');
        if (error.body && error.body.message) return error.body.message;
        return error.message || 'Unable to retrieve dashboard data.';
    }

    navigateSection(section, fallbackObj, fallbackTab) {
        if (this.embedded) {
            this.dispatchEvent(new CustomEvent('sectionchange', { detail: { section } }));
            return;
        }
        if (fallbackTab) {
            this[NavigationMixin.Navigate]({ type: 'standard__navItemPage', attributes: { apiName: fallbackTab } });
        } else if (fallbackObj) {
            this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: fallbackObj, actionName: 'list' }, state: { filterName: 'Recent' } });
        }
    }

    handleOpenRecord(e) {
        e.stopPropagation();
        const recordId = e.currentTarget.dataset.id;
        const objectApiName = e.currentTarget.dataset.object;
        if (!recordId || !objectApiName) return;
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId, objectApiName, actionName: 'view' } });
    }

    handleNewProject() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Project__c', actionName: 'new' } });
    }
    handleNewDeveloper() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Developer__c', actionName: 'new' } });
    }

    goDevelopers() { this.navigateSection('developers', 'Developer__c'); }
    goProjects() { this.navigateSection('projects', 'Project__c', 'Skillora_Projects'); }
    goSkills() { this.navigateSection('skills', 'Skill__c', 'Skillora_Skills'); }
    goDevSkills() { this.navigateSection('devSkills', 'Developer_Skill__c', 'Skillora_Developer_Skills'); }
    goApplications() { this.navigateSection('applications', 'Application__c'); }
    goTeams() { this.navigateSection('teams', 'Team__c', 'Skillora_Teams'); }
    goTasks() { this.navigateSection('tasks', 'Project_Task__c', 'Skillora_Project_Tasks'); }
    goEmailLogs() { this.navigateSection('emailLogs', 'Email_Log__c'); }

    refreshDashboard() {
        this.isLoading = true;
        refreshApex(this.wiredResult)
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({ title: 'Dashboard Refreshed', message: 'Live Salesforce metrics updated.', variant: 'success' }));
            })
            .catch(err => {
                this.error = err;
                this.errorMessage = this.extractError(err);
            })
            .finally(() => { this.isLoading = false; });
    }
}
