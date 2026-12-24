import { LightningElement, api, wire, track } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

import getCurrentUserAccess from '@salesforce/apex/SkilloraDeveloperPortalController.getCurrentUserAccess';
import getDeveloperPortalData from '@salesforce/apex/SkilloraDeveloperPortalController.getDeveloperPortalData';
import updateDeveloperProfile from '@salesforce/apex/SkilloraDeveloperPortalController.updateDeveloperProfile';
import updateDeveloperTaskProgress from '@salesforce/apex/SkilloraDeveloperPortalController.updateDeveloperTaskProgress';
import applyToProject from '@salesforce/apex/SkilloraApplicationController.applyToProject';
import getPickerOptions from '@salesforce/apex/SkilloraDeveloperSkillController.getPickerOptions';
import addDeveloperSkill from '@salesforce/apex/SkilloraDeveloperSkillController.addDeveloperSkill';
import deleteDeveloperSkill from '@salesforce/apex/SkilloraDeveloperSkillController.deleteDeveloperSkill';

export default class SkilloraDeveloperPortal extends NavigationMixin(LightningElement) {
    @api embedded = false;

    _section = 'dashboard';
    @api
    get activeSection() { return this._section; }
    set activeSection(val) {
        if (val) this._section = val;
    }

    isAdmin = false;
    selectedDeveloperId = null;
    @track devOptions = [];
    @track skillOptions = [];
    wiredPortalResult;

    isLoading = true;
    errorMessage = '';
    @track portal = null;

    // Edit Profile Modal
    isEditProfileOpen = false;
    isSaving = false;
    @track profileForm = {};

    // Add Skill Modal
    isAddSkillOpen = false;
    @track skillForm = { skillId: '', experienceLevel: 'Intermediate', yearsOfExperience: 1, certified: false };

    @wire(getPickerOptions)
    wiredSkillOpts({ data }) {
        if (data) {
            this.skillOptions = data.skills || [];
        }
    }

    @wire(getCurrentUserAccess)
    wiredAccess({ data, error }) {
        if (data) {
            this.isAdmin = data.isAdmin === true;
            this.devOptions = data.availableDeveloperOptions || [];
            if (!this.selectedDeveloperId && data.linkedDeveloperId) {
                this.selectedDeveloperId = data.linkedDeveloperId;
            }
            if (!data.linkedDeveloperId) {
                this.isLoading = false;
            }
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.isLoading = false;
        }
    }

    @wire(getDeveloperPortalData, { developerId: '$selectedDeveloperId' })
    wiredPortal(result) {
        this.wiredPortalResult = result;
        const { data, error } = result;
        if (!this.selectedDeveloperId && !error) {
            return;
        }
        this.isLoading = false;
        if (data) {
            this.portal = this.decoratePortal(data);
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.portal = null;
        }
    }

    decoratePortal(d) {
        const prof = d.profile || {};
        const completion = d.profileCompletionPercent || 0;
        const ringCirc = 2 * Math.PI * 36;
        const ringOffset = ringCirc - (completion / 100) * ringCirc;
        return {
            ...d,
            profile: {
                ...prof,
                initials: this.getInitials(prof.name),
                developerCodeDisplay: prof.developerCode || 'DEV',
                bioDisplay: prof.bio || 'Add a short professional summary to stand out for matching projects.',
                phoneDisplay: prof.phone || 'Not added',
                expDisplay: prof.experienceLevel || 'Developer',
                yearsDisplay: prof.yearsOfExperience != null ? `${prof.yearsOfExperience} yrs` : 'Not specified',
                ratingDisplay: prof.rating != null ? Number(prof.rating).toFixed(1) : 'New',
                availClass: prof.availability === 'Available' ? 'dp-badge dp-badge-emerald' : 'dp-badge dp-badge-rose',
                statusClass: prof.profileStatus === 'Active' ? 'dp-badge dp-badge-indigo' : 'dp-badge dp-badge-slate'
            },
            ringDashArray: `${ringCirc}`,
            ringDashOffset: `${ringOffset}`,
            skills: (d.skills || []).map(s => ({
                ...s,
                yearsDisplay: s.yearsOfExperience != null ? `${s.yearsOfExperience} yrs` : '—',
                levelClass: this.getLevelBadge(s.experienceLevel)
            })),
            matchingProjects: (d.matchingProjects || []).map(p => ({
                ...p,
                scoreDisplay: p.matchScore != null ? `${Number(p.matchScore).toFixed(0)}%` : '0%',
                barStyle: `width: ${Math.max(4, Math.min(100, p.matchScore || 0))}%;`,
                deadlineDisplay: p.deadline || 'TBD',
                priorityClass: this.getPriorityBadge(p.priority),
                applyLabel: p.alreadyApplied ? 'Applied' : (p.isEligible ? 'Apply Now' : 'Not Eligible'),
                applyDisabled: !p.isEligible
            })),
            applications: (d.applications || []).map(a => ({
                ...a,
                scoreDisplay: a.matchScore != null ? `${Number(a.matchScore).toFixed(0)}%` : '—',
                statusClass: this.getAppBadge(a.status),
                dateDisplay: a.appliedDate || '—'
            })),
            ongoingProjects: (d.ongoingProjects || []).map(p => ({
                ...p,
                deadlineDisplay: p.deadline || 'TBD',
                statusClass: 'dp-badge dp-badge-blue'
            })),
            completedProjects: (d.completedProjects || []).map(p => ({
                ...p,
                deadlineDisplay: p.deadline || '—',
                statusClass: 'dp-badge dp-badge-emerald'
            })),
            teamMemberships: (d.teamMemberships || []).map(t => ({
                ...t,
                joinDisplay: t.joinDate || '—',
                scoreDisplay: t.matchScore != null ? `${Number(t.matchScore).toFixed(0)}%` : '—',
                statusClass: t.memberStatus === 'Active' ? 'dp-badge dp-badge-emerald' : 'dp-badge dp-badge-slate'
            })),
            tasks: (d.tasks || []).map(t => {
                const comp = t.completion != null ? Number(t.completion) : 0;
                return {
                    ...t,
                    dueDisplay: t.dueDate || 'TBD',
                    completionDisplay: comp,
                    barStyle: `width: ${Math.max(4, Math.min(100, comp))}%;`,
                    statusClass: this.getTaskBadge(t.status),
                    priorityClass: this.getPriorityBadge(t.priority),
                    canComplete: t.status !== 'Completed'
                };
            }),
            notifications: (d.notifications || []).map(n => ({
                ...n,
                statusClass: n.status === 'Sent' ? 'dp-badge dp-badge-emerald' : 'dp-badge dp-badge-rose',
                timeDisplay: n.sentAt ? new Date(n.sentAt).toLocaleString() : '—'
            }))
        };
    }

    get hasProfile() { return this.portal && this.portal.hasProfile; }
    get showAdminSwitcher() { return this.isAdmin && this.devOptions.length > 0; }
    get showInternalTabs() { return !this.embedded; }

    get isSecDashboard() { return this._section === 'dashboard'; }
    get isSecProfile() { return this._section === 'profile'; }
    get isSecSkills() { return this._section === 'skills'; }
    get isSecProjects() { return this._section === 'projects'; }
    get isSecApplications() { return this._section === 'applications'; }
    get isSecTeams() { return this._section === 'teams'; }
    get isSecTasks() { return this._section === 'tasks'; }
    get isSecNotifications() { return this._section === 'notifications'; }

    get tabDashboardClass() { return this.isSecDashboard ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabProfileClass() { return this.isSecProfile ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabSkillsClass() { return this.isSecSkills ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabProjectsClass() { return this.isSecProjects ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabApplicationsClass() { return this.isSecApplications ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabTeamsClass() { return this.isSecTeams ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabTasksClass() { return this.isSecTasks ? 'dp-tab dp-tab-active' : 'dp-tab'; }
    get tabNotificationsClass() { return this.isSecNotifications ? 'dp-tab dp-tab-active' : 'dp-tab'; }

    get skillCount() { return this.portal ? this.portal.skills.length : 0; }
    get matchCount() { return this.portal ? this.portal.matchingProjects.filter(p => p.matchScore > 0).length : 0; }
    get appCount() { return this.portal ? this.portal.applications.length : 0; }
    get ongoingCount() { return this.portal ? this.portal.ongoingProjects.length : 0; }
    get completedCount() { return this.portal ? this.portal.completedProjects.length : 0; }
    get taskCount() { return this.portal ? this.portal.tasks.length : 0; }
    get notifCount() { return this.portal ? this.portal.notifications.length : 0; }

    get availabilityOptions() {
        return [
            { label: 'Available', value: 'Available' },
            { label: 'Partially Available', value: 'Partially Available' },
            { label: 'Busy', value: 'Busy' },
            { label: 'Unavailable', value: 'Unavailable' }
        ];
    }
    get levelOptions() {
        return [
            { label: 'Beginner', value: 'Beginner' },
            { label: 'Intermediate', value: 'Intermediate' },
            { label: 'Advanced', value: 'Advanced' },
            { label: 'Expert', value: 'Expert' }
        ];
    }

    handleDevSwitch(e) {
        this.isLoading = true;
        this.selectedDeveloperId = e.detail.value;
        this.dispatchEvent(new CustomEvent('developerchange', { detail: { developerId: this.selectedDeveloperId } }));
    }

    handleTabClick(e) {
        this._section = e.currentTarget.dataset.section;
    }

    handleRefresh() {
        if (!this.wiredPortalResult) return;
        this.isLoading = true;
        refreshApex(this.wiredPortalResult).finally(() => { this.isLoading = false; });
    }

    openEditProfile() {
        const p = this.portal.profile;
        this.profileForm = {
            phone: p.phone || '',
            bio: p.bio || '',
            experienceLevel: p.experienceLevel || 'Intermediate',
            yearsOfExperience: p.yearsOfExperience != null ? p.yearsOfExperience : 0,
            availability: p.availability || 'Available',
            githubUrl: p.githubUrl || '',
            linkedinUrl: p.linkedinUrl || '',
            portfolioUrl: p.portfolioUrl || ''
        };
        this.isEditProfileOpen = true;
    }
    closeEditProfile() { this.isEditProfileOpen = false; }
    stopProp(e) { e.stopPropagation(); }

    handleProfileChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.detail && e.detail.value !== undefined ? e.detail.value : e.target.value;
        this.profileForm = { ...this.profileForm, [field]: val };
    }

    saveProfile() {
        this.isSaving = true;
        const f = this.profileForm;
        updateDeveloperProfile({
            developerId: this.portal.profile.id,
            phone: f.phone,
            bio: f.bio,
            experienceLevel: f.experienceLevel,
            yearsOfExperience: f.yearsOfExperience !== '' && f.yearsOfExperience != null ? Number(f.yearsOfExperience) : null,
            availability: f.availability,
            githubUrl: f.githubUrl,
            linkedinUrl: f.linkedinUrl,
            portfolioUrl: f.portfolioUrl
        })
            .then(() => {
                this.toast('Profile Updated', 'Your developer profile changes have been saved.', 'success');
                this.isEditProfileOpen = false;
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    openAddSkill() {
        this.skillForm = { skillId: '', experienceLevel: 'Intermediate', yearsOfExperience: 1, certified: false };
        this.isAddSkillOpen = true;
    }
    closeAddSkill() { this.isAddSkillOpen = false; }

    handleSkillFormChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.target.type === 'checkbox' ? e.target.checked : (e.detail && e.detail.value !== undefined ? e.detail.value : e.target.value);
        this.skillForm = { ...this.skillForm, [field]: val };
    }

    saveNewSkill() {
        if (!this.skillForm.skillId) {
            this.toast('Validation Error', 'Select a skill first.', 'error');
            return;
        }
        this.isSaving = true;
        addDeveloperSkill({
            developerId: this.portal.profile.id,
            skillId: this.skillForm.skillId,
            experienceLevel: this.skillForm.experienceLevel,
            yearsOfExperience: Number(this.skillForm.yearsOfExperience || 0),
            certified: this.skillForm.certified === true,
            lastUsed: new Date().toISOString().split('T')[0]
        })
            .then(() => {
                this.toast('Skill Added', 'Your profile skills and project matches are updated.', 'success');
                this.isAddSkillOpen = false;
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Could Not Add Skill', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    handleRemoveSkill(e) {
        const id = e.currentTarget.dataset.id;
        this.isLoading = true;
        deleteDeveloperSkill({ recordId: id })
            .then(() => {
                this.toast('Skill Removed', 'Skill deleted from your profile.', 'success');
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Remove Failed', this.extractError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    handleApply(e) {
        const projectId = e.currentTarget.dataset.projectid;
        const score = Number(e.currentTarget.dataset.score || 0);
        this.isLoading = true;
        applyToProject({
            projectId,
            developerId: this.portal.profile.id,
            matchScore: score,
            coverMessage: 'Applied via Skillora Developer Portal'
        })
            .then(() => {
                this.toast('Application Submitted', 'FCFS allocation processed automatically!', 'success');
                this._section = 'applications';
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Application Blocked', this.extractError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    handleTaskComplete(e) {
        const taskId = e.currentTarget.dataset.id;
        this.isLoading = true;
        updateDeveloperTaskProgress({ taskId, status: 'Completed', completion: 100 })
            .then(() => {
                this.toast('Task Completed', 'Great job! Marked 100% Completed.', 'success');
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    handleTaskHalf(e) {
        const taskId = e.currentTarget.dataset.id;
        this.isLoading = true;
        updateDeveloperTaskProgress({ taskId, status: 'In Progress', completion: 50 })
            .then(() => {
                this.toast('Task Updated', 'Progress set to 50% In Progress.', 'success');
                return refreshApex(this.wiredPortalResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    openRecord(e) {
        const recordId = e.currentTarget.dataset.id;
        const objectApiName = e.currentTarget.dataset.object;
        if (!recordId || !objectApiName) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName, actionName: 'view' }
        });
    }

    getInitials(name) {
        if (!name) return 'DV';
        const parts = name.trim().split(/\s+/);
        return parts.length >= 2 ? (parts[0][0] + parts[1][0]).toUpperCase() : name.slice(0, 2).toUpperCase();
    }
    getLevelBadge(lvl) {
        const map = { Expert: 'dp-badge dp-badge-violet', Advanced: 'dp-badge dp-badge-indigo', Intermediate: 'dp-badge dp-badge-blue', Beginner: 'dp-badge dp-badge-slate' };
        return map[lvl] || 'dp-badge dp-badge-slate';
    }
    getAppBadge(s) {
        const map = { Accepted: 'dp-badge dp-badge-emerald', Rejected: 'dp-badge dp-badge-rose', Pending: 'dp-badge dp-badge-amber', Shortlisted: 'dp-badge dp-badge-indigo' };
        return map[s] || 'dp-badge dp-badge-slate';
    }
    getTaskBadge(s) {
        const map = { Completed: 'dp-badge dp-badge-emerald', 'In Progress': 'dp-badge dp-badge-blue', Blocked: 'dp-badge dp-badge-rose' };
        return map[s] || 'dp-badge dp-badge-slate';
    }
    getPriorityBadge(p) {
        const map = { Critical: 'dp-badge dp-badge-rose', High: 'dp-badge dp-badge-amber', Medium: 'dp-badge dp-badge-blue' };
        return map[p] || 'dp-badge dp-badge-slate';
    }
    extractError(error) {
        if (!error) return 'An unexpected error occurred.';
        if (Array.isArray(error.body)) return error.body.map(e => e.message).join(', ');
        if (error.body && error.body.message) return error.body.message;
        return error.message || 'Operation failed.';
    }
    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
