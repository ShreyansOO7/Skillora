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

const ADMIN_NAV = [
    { id: 'dashboard', label: 'Dashboard', icon: 'utility:home' },
    { id: 'developers', label: 'Developers', icon: 'utility:people' },
    { id: 'skills', label: 'Skills', icon: 'utility:knowledge_base' },
    { id: 'devSkills', label: 'Developer Skills', icon: 'utility:ribbon' },
    { id: 'projects', label: 'Projects', icon: 'utility:work_order_type' },
    { id: 'projectSkills', label: 'Project Skills', icon: 'utility:puzzle' },
    { id: 'matching', label: 'Skill Matching', icon: 'utility:magicwand' },
    { id: 'applications', label: 'Applications', icon: 'utility:contract' },
    { id: 'teams', label: 'Teams', icon: 'utility:groups' },
    { id: 'teamMembers', label: 'Team Members', icon: 'utility:user_role' },
    { id: 'tasks', label: 'Project Tasks', icon: 'utility:task' },
    { id: 'emailLogs', label: 'Email Logs', icon: 'utility:email' },
    { id: 'reports', label: 'Reports', icon: 'utility:chart' },
    { id: 'settings', label: 'Settings', icon: 'utility:settings' }
];

const DEV_NAV = [
    { id: 'dev_dashboard', label: 'My Dashboard', icon: 'utility:home' },
    { id: 'dev_profile', label: 'My Profile', icon: 'utility:user' },
    { id: 'dev_skills', label: 'My Skills', icon: 'utility:ribbon' },
    { id: 'dev_projects', label: 'Available Projects', icon: 'utility:search' },
    { id: 'dev_applications', label: 'My Applications', icon: 'utility:contract' },
    { id: 'dev_teams', label: 'My Teams', icon: 'utility:groups' },
    { id: 'dev_tasks', label: 'My Tasks', icon: 'utility:task' },
    { id: 'dev_notifications', label: 'Notifications', icon: 'utility:notification' },
    { id: 'settings', label: 'Settings', icon: 'utility:settings' }
];

export default class SkilloraAppShell extends NavigationMixin(LightningElement) {
    skilloraLogo = skilloraLogo;

    isAdmin = true;
    portalMode = 'admin'; // 'admin' | 'developer'
    activeSection = 'dashboard';
    userName = '';
    userEmail = '';
    profileName = '';
    linkedDeveloperId = null;
    isMobileMenuOpen = false;

    // Directory datasets
    @track dirDevs = [];
    @track dirProjSkills = [];
    @track dirApps = [];
    @track dirEmailLogs = [];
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
    get roleBadge() { return this.isAdmin ? 'Admin Console' : 'Developer'; }
    get userInitials() {
        const parts = (this.userName || 'SK').trim().split(/\s+/);
        return parts.length >= 2 ? (parts[0][0] + parts[1][0]).toUpperCase() : (this.userName || 'SK').slice(0, 2).toUpperCase();
    }

    get navItems() {
        const base = this.isAdminMode ? ADMIN_NAV : DEV_NAV;
        return base.map(item => ({
            ...item,
            btnClass: item.id === this.activeSection ? 'sas-nav-btn sas-nav-active' : 'sas-nav-btn'
        }));
    }

    get sidebarClass() {
        return this.isMobileMenuOpen ? 'sas-sidebar sas-sidebar-open' : 'sas-sidebar';
    }

    get currentPageLabel() {
        const all = [...ADMIN_NAV, ...DEV_NAV];
        const found = all.find(i => i.id === this.activeSection);
        return found ? found.label : 'Skillora';
    }

    get adminSwitchClass() { return this.isAdminMode ? 'sas-mode-btn sas-mode-active' : 'sas-mode-btn'; }
    get devSwitchClass() { return this.isDevMode ? 'sas-mode-btn sas-mode-active' : 'sas-mode-btn'; }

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

    switchModeAdmin() {
        if (!this.isAdmin) return;
        this.portalMode = 'admin';
        this.activeSection = 'dashboard';
        this.dirSearch = '';
    }
    switchModeDev() {
        this.portalMode = 'developer';
        this.activeSection = 'dev_dashboard';
        this.dirSearch = '';
    }

    handleNavClick(e) {
        this.activeSection = e.currentTarget.dataset.id;
        this.dirSearch = '';
        this.isMobileMenuOpen = false;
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

    openAiChat() {
        const ai = this.template.querySelector('c-skillora-ai-assistant');
        if (ai) ai.openChat();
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
        this[NavigationMixin.Navigate]({ type: 'standard__recordPage', attributes: { recordId, objectApiName, actionName: 'view' } });
    }
    openReportsPage() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Report', actionName: 'home' } });
    }
    openDashboardsPage() {
        this[NavigationMixin.Navigate]({ type: 'standard__objectPage', attributes: { objectApiName: 'Dashboard', actionName: 'home' } });
    }
}
