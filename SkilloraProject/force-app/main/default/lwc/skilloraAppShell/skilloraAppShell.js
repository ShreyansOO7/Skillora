import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';

import skilloraLogo from '@salesforce/resourceUrl/SkilloraLogo';
import getCurrentUserAccess from '@salesforce/apex/SkilloraDeveloperPortalController.getCurrentUserAccess';
import getDirectoryDevelopers from '@salesforce/apex/SkilloraDashboardController.getDirectoryDevelopers';
import getDirectoryProjectSkills from '@salesforce/apex/SkilloraDashboardController.getDirectoryProjectSkills';
import getDirectoryApplications from '@salesforce/apex/SkilloraDashboardController.getDirectoryApplications';
import getDirectoryEmailLogs from '@salesforce/apex/SkilloraDashboardController.getDirectoryEmailLogs';
import getSettingsSnapshot from '@salesforce/apex/SkilloraDashboardController.getSettingsSnapshot';
import getProjects from '@salesforce/apex/SkilloraProjectController.getProjects';
import getMatches from '@salesforce/apex/SkilloraMatchingController.getMatches';

const ADMIN_NAV_GROUPS = [
    {
        label: 'CORE',
        items: [
            { id: 'dashboard', label: 'Dashboard', icon: 'utility:home' },
            { id: 'developers', label: 'Developers', icon: 'utility:people' },
            { id: 'skills', label: 'Skills', icon: 'utility:knowledge_base' },
            { id: 'devSkills', label: 'Developer Skills', icon: 'utility:ribbon' }
        ]
    },
    {
        label: 'DELIVERY',
        items: [
            { id: 'projects', label: 'Projects', icon: 'utility:work_order_type' },
            { id: 'projectSkills', label: 'Project Skills', icon: 'utility:puzzle' },
            { id: 'matching', label: 'Skill Matching', icon: 'utility:magicwand' },
            { id: 'applications', label: 'Applications', icon: 'utility:contract' },
            { id: 'teams', label: 'Teams', icon: 'utility:groups' },
            { id: 'teamMembers', label: 'Team Members', icon: 'utility:user_role' },
            { id: 'tasks', label: 'Tasks', icon: 'utility:task' }
        ]
    },
    {
        label: 'INSIGHTS',
        items: [
            { id: 'emailLogs', label: 'Email Logs', icon: 'utility:email' },
            { id: 'reports', label: 'Reports', icon: 'utility:chart' },
            { id: 'settings', label: 'Settings', icon: 'utility:settings' }
        ]
    }
];

const DEV_NAV_GROUPS = [
    {
        label: 'WORKSPACE',
        items: [
            { id: 'dev_dashboard', label: 'My Dashboard', icon: 'utility:home' },
            { id: 'dev_profile', label: 'My Profile', icon: 'utility:user' },
            { id: 'dev_skills', label: 'My Skills', icon: 'utility:ribbon' },
            { id: 'dev_projects', label: 'Available Projects', icon: 'utility:search' },
            { id: 'dev_applications', label: 'My Applications', icon: 'utility:contract' },
            { id: 'dev_teams', label: 'My Teams', icon: 'utility:groups' },
            { id: 'dev_tasks', label: 'My Tasks', icon: 'utility:task' },
            { id: 'dev_notifications', label: 'Notifications', icon: 'utility:notification' }
        ]
    },
    {
        label: 'ACCOUNT',
        items: [
            { id: 'settings', label: 'Settings', icon: 'utility:settings' }
        ]
    }
];

export default class SkilloraAppShell extends NavigationMixin(LightningElement) {
    skilloraLogo = skilloraLogo;

    isAdmin = true;
    portalMode = 'admin';
    activeSection = 'dashboard';
    userName = 'Skillora User';
    userEmail = '';
    profileName = '';
    linkedDeveloperId = null;

    // UI states
    isMobileMenuOpen = false;
    isNotifOpen = false;
    isProfileMenuOpen = false;
    globalSearch = '';
    isSearchOpen = false;

    // Directory datasets
    @track dirDevs = [];
    @track dirProjSkills = [];
    @track dirApps = [];
    @track dirEmailLogs = [];
    @track allProjectsRaw = [];
    @track projectOptions = [];
    selectedMatchProjectId = '';
    @track matchResults = [];
    settingsData = null;

    dirSearch = '';
    appStatusFilter = 'All';
    wiredDevsResult;
    wiredProjSkillsResult;
    wiredAppsResult;
    wiredEmailResult;
    wiredSettingsResult;

    @wire(getCurrentUserAccess)
    wiredUser({ data }) {
        if (data) {
            this.isAdmin = data.isAdmin === true;
            this.userName = data.userName || 'Skillora User';
            this.userEmail = data.userEmail || '';
            this.profileName = data.profileName || '';
            this.linkedDeveloperId = data.linkedDeveloperId || null;
            if (!this.isAdmin) {
                this.portalMode = 'developer';
                this.activeSection = 'dev_dashboard';
            }
        }
    }

    @wire(getDirectoryDevelopers)
    wiredDevs(res) { this.wiredDevsResult = res; if (res.data) this.dirDevs = res.data; }

    @wire(getDirectoryProjectSkills)
    wiredPS(res) { this.wiredProjSkillsResult = res; if (res.data) this.dirProjSkills = res.data; }

    @wire(getDirectoryApplications)
    wiredApps(res) { this.wiredAppsResult = res; if (res.data) this.dirApps = res.data; }

    @wire(getDirectoryEmailLogs)
    wiredEmails(res) { this.wiredEmailResult = res; if (res.data) this.dirEmailLogs = res.data; }

    @wire(getSettingsSnapshot)
    wiredSettings(res) { this.wiredSettingsResult = res; if (res.data) this.settingsData = res.data; }

    @wire(getProjects)
    wiredProjects({ data }) {
        if (data) {
            this.allProjectsRaw = data;
            this.projectOptions = data.map(p => ({ label: `${p.name} (${p.status})`, value: p.id }));
            if (!this.selectedMatchProjectId && data.length > 0) {
                const openProj = data.find(p => p.status === 'Open') || data[0];
                this.selectedMatchProjectId = openProj.id;
                this.loadMatches();
            }
        }
    }

    get isAdminMode() { return this.portalMode === 'admin'; }
    get isDevMode() { return this.portalMode === 'developer'; }
    get roleBadge() { return this.isAdminMode ? 'Admin Console' : 'Developer Portal'; }
    get userInitials() {
        const parts = (this.userName || 'SK').trim().split(/\s+/);
        return parts.length >= 2 ? (parts[0][0] + parts[1][0]).toUpperCase() : (this.userName || 'SK').slice(0, 2).toUpperCase();
    }

    get navGroups() {
        const groups = this.isAdminMode ? ADMIN_NAV_GROUPS : DEV_NAV_GROUPS;
        return groups.map(g => ({
            label: g.label,
            items: g.items.map(item => ({
                ...item,
                btnClass: item.id === this.activeSection ? 'sas-nav-btn sas-nav-active' : 'sas-nav-btn'
            }))
        }));
    }

    get sidebarClass() {
        return this.isMobileMenuOpen ? 'sas-sidebar sas-sidebar-open' : 'sas-sidebar';
    }

    get hasAnyOverlay() {
        return this.isMobileMenuOpen || this.isNotifOpen || this.isProfileMenuOpen || this.showSearchDropdown;
    }

    get currentPageLabel() {
        const groups = [...ADMIN_NAV_GROUPS, ...DEV_NAV_GROUPS];
        for (const g of groups) {
            const found = g.items.find(i => i.id === this.activeSection);
            if (found) return found.label;
        }
        return 'Dashboard';
    }

    get adminSwitchClass() { return this.isAdminMode ? 'sas-mode-btn sas-mode-active' : 'sas-mode-btn'; }
    get devSwitchClass() { return this.isDevMode ? 'sas-mode-btn sas-mode-active' : 'sas-mode-btn'; }

    // Global Search results (live Salesforce data)
    get globalSearchResults() {
        const q = (this.globalSearch || '').trim().toLowerCase();
        if (q.length < 2) return [];
        const results = [];

        this.allProjectsRaw
            .filter(p => (p.name || '').toLowerCase().includes(q) || (p.category || '').toLowerCase().includes(q))
            .slice(0, 3)
            .forEach(p => results.push({
                id: p.id,
                objectApiName: 'Project__c',
                title: p.name,
                meta: `Project • ${p.status}`,
                icon: 'utility:work_order_type'
            }));

        this.dirDevs
            .filter(d => (d.name || '').toLowerCase().includes(q) || (d.developerCode || '').toLowerCase().includes(q))
            .slice(0, 3)
            .forEach(d => results.push({
                id: d.id,
                objectApiName: 'Developer__c',
                title: d.name,
                meta: `${d.developerCode || 'DEV'} • ${d.availability || ''}`,
                icon: 'utility:people'
            }));

        this.dirApps
            .filter(a => (a.name || '').toLowerCase().includes(q) || (a.developerName || '').toLowerCase().includes(q))
            .slice(0, 2)
            .forEach(a => results.push({
                id: a.id,
                objectApiName: 'Application__c',
                title: `${a.name} — ${a.developerName || ''}`,
                meta: `Application • ${a.status || ''}`,
                icon: 'utility:contract'
            }));

        return results;
    }

    get showSearchDropdown() {
        return this.isSearchOpen && (this.globalSearch || '').trim().length >= 2;
    }

    get hasSearchResults() {
        return this.globalSearchResults.length > 0;
    }

    // Header Notification Bell items (real Pending apps + latest Email Logs / Alerts)
    get headerNotifications() {
        const items = [];
        this.dirApps
            .filter(a => a.status === 'Pending')
            .slice(0, 3)
            .forEach(a => items.push({
                id: a.id,
                objectApiName: 'Application__c',
                title: `Pending: ${a.developerName || 'Developer'}`,
                sub: `${a.name} • ${a.projectName || ''}`,
                toneClass: 'sas-notif-dot sas-dot-amber'
            }));

        this.dirEmailLogs
            .filter(e => e.status !== 'Sent')
            .slice(0, 2)
            .forEach(e => items.push({
                id: e.id,
                objectApiName: 'Email_Log__c',
                title: `Email Issue: ${e.emailType || 'Alert'}`,
                sub: e.subject || e.errorMessage || e.name,
                toneClass: 'sas-notif-dot sas-dot-rose'
            }));

        if (items.length < 4) {
            this.dirApps.slice(0, 4 - items.length).forEach(a => {
                if (!items.some(i => i.id === a.id)) {
                    items.push({
                        id: a.id,
                        objectApiName: 'Application__c',
                        title: `Application ${a.status}`,
                        sub: `${a.developerName || ''} → ${a.projectName || ''}`,
                        toneClass: 'sas-notif-dot sas-dot-blue'
                    });
                }
            });
        }
        return items;
    }

    get notifBadgeCount() {
        const pending = this.dirApps.filter(a => a.status === 'Pending').length;
        const emailFails = this.dirEmailLogs.filter(e => e.status !== 'Sent').length;
        const total = pending + emailFails;
        return total > 9 ? '9+' : (total > 0 ? String(total) : '');
    }

    get hasNotifBadge() {
        return Boolean(this.notifBadgeCount);
    }

    get hasHeaderNotifications() {
        return this.headerNotifications.length > 0;
    }

    // Active view flags
    get isViewDashboard() { return this.activeSection === 'dashboard'; }
    get isViewDevelopers() { return this.activeSection === 'developers'; }
    get isViewSkills() { return this.activeSection === 'skills'; }
    get isViewDevSkills() { return this.activeSection === 'devSkills'; }
    get isViewProjects() { return this.activeSection === 'projects'; }
    get isViewProjectSkills() { return this.activeSection === 'projectSkills'; }
    get isViewMatching() { return this.activeSection === 'matching'; }
    get isViewApplications() { return this.activeSection === 'applications'; }
    get isViewTeams() { return this.activeSection === 'teams'; }
    get isViewTeamMembers() { return this.activeSection === 'teamMembers'; }
    get isViewTasks() { return this.activeSection === 'tasks'; }
    get isViewEmailLogs() { return this.activeSection === 'emailLogs'; }
    get isViewReports() { return this.activeSection === 'reports'; }
    get isViewSettings() { return this.activeSection === 'settings'; }
    get isViewDeveloperPortal() { return this.activeSection.startsWith('dev_'); }
    get developerPortalSection() { return this.activeSection.replace('dev_', ''); }

    // Directory filtering
    get filteredDevs() {
        const q = this.dirSearch;
        return this.dirDevs
            .filter(d => !q || (d.name || '').toLowerCase().includes(q) || (d.developerCode || '').toLowerCase().includes(q) || (d.email || '').toLowerCase().includes(q))
            .map(d => ({
                ...d,
                availClass: d.availability === 'Available' ? 'sas-badge sas-badge-emerald' : 'sas-badge sas-badge-rose',
                statusClass: d.profileStatus === 'Active' ? 'sas-badge sas-badge-indigo' : 'sas-badge sas-badge-slate',
                ratingDisplay: d.rating != null ? Number(d.rating).toFixed(1) : 'New'
            }));
    }

    get filteredProjSkills() {
        const q = this.dirSearch;
        return this.dirProjSkills.filter(ps => !q || (ps.projectName || '').toLowerCase().includes(q) || (ps.skillName || '').toLowerCase().includes(q) || (ps.skillCategory || '').toLowerCase().includes(q));
    }

    get appStatusOptions() {
        return [
            { label: 'All Statuses', value: 'All' },
            { label: 'Pending', value: 'Pending' },
            { label: 'Accepted', value: 'Accepted' },
            { label: 'Rejected', value: 'Rejected' },
            { label: 'Shortlisted', value: 'Shortlisted' }
        ];
    }

    get filteredApps() {
        const q = this.dirSearch;
        return this.dirApps
            .filter(a => (this.appStatusFilter === 'All' || a.status === this.appStatusFilter) &&
                (!q || (a.name || '').toLowerCase().includes(q) || (a.developerName || '').toLowerCase().includes(q) || (a.projectName || '').toLowerCase().includes(q)))
            .map(a => ({
                ...a,
                scoreDisplay: a.matchScore != null ? `${Number(a.matchScore).toFixed(0)}%` : '—',
                statusClass: a.status === 'Accepted' ? 'sas-badge sas-badge-emerald' : (a.status === 'Rejected' ? 'sas-badge sas-badge-rose' : 'sas-badge sas-badge-amber')
            }));
    }

    get filteredEmailLogs() {
        const q = this.dirSearch;
        return this.dirEmailLogs
            .filter(e => !q || (e.name || '').toLowerCase().includes(q) || (e.recipient || '').toLowerCase().includes(q) || (e.subject || '').toLowerCase().includes(q) || (e.emailType || '').toLowerCase().includes(q))
            .map(e => ({
                ...e,
                timeDisplay: e.sentAt ? new Date(e.sentAt).toLocaleString() : '—',
                statusClass: e.status === 'Sent' ? 'sas-badge sas-badge-emerald' : 'sas-badge sas-badge-rose'
            }));
    }

    get emailQuotaPct() {
        if (!this.settingsData || !this.settingsData.emailQuotaLimit) return 0;
        return Math.min(100, Math.round((this.settingsData.emailQuotaUsed / this.settingsData.emailQuotaLimit) * 100));
    }
    get emailQuotaBarStyle() { return `width: ${Math.max(4, this.emailQuotaPct)}%;`; }
    get hasMatchResults() { return this.matchResults.length > 0; }

    // Header actions
    closeAllPopovers() {
        this.isMobileMenuOpen = false;
        this.isNotifOpen = false;
        this.isProfileMenuOpen = false;
        this.isSearchOpen = false;
    }

    handleGlobalSearchInput(e) {
        this.globalSearch = e.target.value || '';
        this.isSearchOpen = true;
        this.isNotifOpen = false;
        this.isProfileMenuOpen = false;
    }

    handleGlobalSearchFocus() {
        this.isSearchOpen = true;
    }

    clearGlobalSearch() {
        this.globalSearch = '';
        this.isSearchOpen = false;
    }

    toggleNotif(e) {
        e.stopPropagation();
        this.isNotifOpen = !this.isNotifOpen;
        this.isProfileMenuOpen = false;
        this.isSearchOpen = false;
    }

    toggleProfileMenu(e) {
        e.stopPropagation();
        this.isProfileMenuOpen = !this.isProfileMenuOpen;
        this.isNotifOpen = false;
        this.isSearchOpen = false;
    }

    switchModeAdmin() {
        if (!this.isAdmin) return;
        this.portalMode = 'admin';
        this.activeSection = 'dashboard';
        this.dirSearch = '';
        this.closeAllPopovers();
    }

    switchModeDev() {
        this.portalMode = 'developer';
        this.activeSection = 'dev_dashboard';
        this.dirSearch = '';
        this.closeAllPopovers();
    }

    goSettingsFromMenu() {
        this.activeSection = 'settings';
        this.closeAllPopovers();
    }

    goReportsFromMenu() {
        this.activeSection = 'reports';
        this.closeAllPopovers();
    }

    goEmailLogsFromMenu() {
        this.activeSection = 'emailLogs';
        this.closeAllPopovers();
    }

    handleNavClick(e) {
        this.activeSection = e.currentTarget.dataset.id;
        this.dirSearch = '';
        this.closeAllPopovers();
    }

    handleChildSectionChange(e) {
        if (e.detail && e.detail.section) {
            this.activeSection = e.detail.section;
            this.dirSearch = '';
        }
    }

    handleDevPortalChange(e) {
        if (e.detail && e.detail.developerId) {
            this.linkedDeveloperId = e.detail.developerId;
        }
    }

    toggleMobileMenu() { this.isMobileMenuOpen = !this.isMobileMenuOpen; }
    handleDirSearch(e) { this.dirSearch = (e.target.value || '').trim().toLowerCase(); }
    handleAppStatusChange(e) { this.appStatusFilter = e.detail.value; }

    handleMatchProjectChange(e) {
        this.selectedMatchProjectId = e.detail.value;
        this.loadMatches();
    }

    loadMatches() {
        if (!this.selectedMatchProjectId) return;
        getMatches({ projectId: this.selectedMatchProjectId })
            .then(res => {
                this.matchResults = (res || []).map(m => ({
                    ...m,
                    scoreDisplay: `${Number(m.matchScore || 0).toFixed(0)}%`,
                    barStyle: `width: ${Math.max(4, Math.min(100, m.matchScore || 0))}%;`,
                    eligClass: m.isEligible ? 'sas-badge sas-badge-emerald' : 'sas-badge sas-badge-slate',
                    eligLabel: m.isEligible ? 'Eligible' : 'Ineligible'
                }));
            })
            .catch(() => { this.matchResults = []; });
    }

    handleRefreshCurrent() {
        Promise.all([
            this.wiredDevsResult ? refreshApex(this.wiredDevsResult) : null,
            this.wiredProjSkillsResult ? refreshApex(this.wiredProjSkillsResult) : null,
            this.wiredAppsResult ? refreshApex(this.wiredAppsResult) : null,
            this.wiredEmailResult ? refreshApex(this.wiredEmailResult) : null,
            this.wiredSettingsResult ? refreshApex(this.wiredSettingsResult) : null
        ]);
        if (this.isViewMatching) this.loadMatches();
    }

    openNewRecord(e) {
        const objectApiName = e.currentTarget.dataset.object;
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName, actionName: 'new' } });
    }

    openRecord(e) {
        const recordId = e.currentTarget.dataset.id;
        const objectApiName = e.currentTarget.dataset.object;
        this.closeAllPopovers();
        if (!recordId || !objectApiName) return;
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId, objectApiName, actionName: 'view' } });
    }

    openReportsPage() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Report', actionName: 'home' } });
    }

    openDashboardsPage() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Dashboard', actionName: 'home' } });
    }
}
