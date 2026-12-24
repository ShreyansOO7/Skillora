import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getProjects from '@salesforce/apex/SkilloraProjectController.getProjects';
import getProjectSkills from '@salesforce/apex/SkilloraProjectController.getProjectSkills';
import createProject from '@salesforce/apex/SkilloraProjectController.createProject';
import getMatches from '@salesforce/apex/SkilloraMatchingController.getMatches';
import getProjectApplications from '@salesforce/apex/SkilloraApplicationController.getProjectApplications';
import applyToProject from '@salesforce/apex/SkilloraApplicationController.applyToProject';
import updateApplicationStatus from '@salesforce/apex/SkilloraApplicationController.updateStatus';
import getProjectTeam from '@salesforce/apex/SkilloraTeamController.getProjectTeam';
import getActiveDevelopers from '@salesforce/apex/SkilloraTeamController.getActiveDevelopers';
import removeMember from '@salesforce/apex/SkilloraTeamController.removeMember';
import getProjectTasks from '@salesforce/apex/SkilloraTaskController.getProjectTasks';
import createTask from '@salesforce/apex/SkilloraTaskController.createTask';
import editTask from '@salesforce/apex/SkilloraTaskController.editTask';
import updateTask from '@salesforce/apex/SkilloraTaskController.updateTask';
import deleteTask from '@salesforce/apex/SkilloraTaskController.deleteTask';

export default class SkilloraProjectList extends NavigationMixin(LightningElement) {
    wiredProjectsResult;
    @track projects = [];

    // Filter & UI state
    searchKey = '';
    selectedStatus = 'All';
    selectedPriority = 'All';
    onlyOverdue = false;
    sortBy = 'newest';
    viewMode = 'card';
    isLoading = true;
    errorMessage = '';

    // Create Project Modal
    isCreateModalOpen = false;
    isSaving = false;
    @track newProject = this.emptyProjectForm();

    // Workspace Modal
    isWorkspaceOpen = false;
    isWsLoading = false;
    activeTab = 'overview';
    activeProject = {};
    @track wsSkills = [];
    @track wsMatches = [];
    @track wsApps = [];
    wsTeam = null;
    @track wsTasks = [];
    @track developerOptions = [];

    // Workspace Task Create / Edit / Delete
    isWsTaskModalOpen = false;
    isWsTaskEdit = false;
    @track wsTaskForm = this.emptyTaskForm();
    isWsDeleteOpen = false;
    pendingDeleteTaskId = null;
    pendingDeleteTaskName = '';

    @wire(getActiveDevelopers)
    wiredDevOptions({ data }) {
        if (data) {
            this.developerOptions = data.map(d => ({ label: d.label, value: d.id }));
        }
    }

    @wire(getProjects)
    wiredProjects(result) {
        this.wiredProjectsResult = result;
        const { data, error } = result;
        this.isLoading = false;

        if (data) {
            this.projects = data.map(p => this.decorateProject(p));
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.projects = [];
        }
    }

    decorateProject(p) {
        let timelineLabel = 'No Deadline';
        let timelineClass = 'sp-timeline-neutral';
        if (p.isOverdue) {
            timelineLabel = 'Overdue';
            timelineClass = 'sp-timeline-danger';
        } else if (p.status === 'Completed') {
            timelineLabel = 'Completed';
            timelineClass = 'sp-timeline-done';
        } else if (p.daysRemaining != null) {
            timelineLabel = p.daysRemaining === 0
                ? 'Due Today'
                : `${p.daysRemaining}d left`;
            timelineClass = p.daysRemaining <= 3 ? 'sp-timeline-warn' : 'sp-timeline-ok';
        }

        return {
            ...p,
            categoryDisplay: p.category || 'General',
            descriptionDisplay: p.description || 'No description provided for this project.',
            teamSizeDisplay: p.teamSize != null ? p.teamSize : '—',
            priorityDisplay: p.priority || 'Medium',
            startDateDisplay: p.startDate || '—',
            deadlineDisplay: p.deadline || 'TBD',
            budgetDisplay: p.budget != null ? `$${Number(p.budget).toLocaleString()}` : '—',
            leadDisplay: p.assignedDeveloperCode || 'Unassigned',
            timelineLabel,
            timelineClass,
            statusClass: this.getStatusBadge(p.status),
            priorityBadgeClass: this.getPriorityBadge(p.priority),
            priorityTextClass: this.getPriorityText(p.priority)
        };
    }

    // KPI counts
    get totalCount() { return this.projects.length; }
    get openCount() { return this.projects.filter(p => p.status === 'Open').length; }
    get claimedCount() { return this.projects.filter(p => p.status === 'Claimed').length; }
    get inProgressCount() { return this.projects.filter(p => p.status === 'In Progress').length; }
    get completedCount() { return this.projects.filter(p => p.status === 'Completed').length; }
    get overdueCount() { return this.projects.filter(p => p.isOverdue).length; }

    // Filter options
    get statusOptions() {
        return [
            { label: 'All Statuses', value: 'All' },
            { label: 'Draft', value: 'Draft' },
            { label: 'Open', value: 'Open' },
            { label: 'Team Formation', value: 'Team Formation' },
            { label: 'Claimed', value: 'Claimed' },
            { label: 'In Progress', value: 'In Progress' },
            { label: 'Completed', value: 'Completed' },
            { label: 'Cancelled', value: 'Cancelled' }
        ];
    }

    get priorityOptions() {
        return [
            { label: 'All Priorities', value: 'All' },
            { label: 'Critical', value: 'Critical' },
            { label: 'High', value: 'High' },
            { label: 'Medium', value: 'Medium' },
            { label: 'Low', value: 'Low' }
        ];
    }

    get createPriorityOptions() {
        return this.priorityOptions.filter(o => o.value !== 'All');
    }

    get categoryOptions() {
        return [
            { label: 'Salesforce', value: 'Salesforce' },
            { label: 'Web Development', value: 'Web Development' },
            { label: 'Mobile Development', value: 'Mobile Development' },
            { label: 'AI/ML', value: 'AI/ML' },
            { label: 'Data Science', value: 'Data Science' },
            { label: 'Cloud', value: 'Cloud' },
            { label: 'Cyber Security', value: 'Cyber Security' },
            { label: 'Other', value: 'Other' }
        ];
    }

    get sortOptions() {
        return [
            { label: 'Sort: Newest', value: 'newest' },
            { label: 'Sort: Deadline', value: 'deadline' },
            { label: 'Sort: Team Size', value: 'teamSize' },
            { label: 'Sort: Name (A–Z)', value: 'name' }
        ];
    }

    get hasActiveFilters() {
        return Boolean(this.searchKey) || this.selectedStatus !== 'All' || this.selectedPriority !== 'All' || this.onlyOverdue;
    }

    get filteredProjects() {
        let list = [...this.projects];

        if (this.searchKey) {
            const q = this.searchKey;
            list = list.filter(p =>
                (p.name || '').toLowerCase().includes(q) ||
                (p.category || '').toLowerCase().includes(q) ||
                (p.description || '').toLowerCase().includes(q) ||
                (p.assignedDeveloperCode || '').toLowerCase().includes(q)
            );
        }
        if (this.selectedStatus !== 'All') {
            list = list.filter(p => p.status === this.selectedStatus);
        }
        if (this.selectedPriority !== 'All') {
            list = list.filter(p => p.priority === this.selectedPriority);
        }
        if (this.onlyOverdue) {
            list = list.filter(p => p.isOverdue);
        }

        if (this.sortBy === 'deadline') {
            list.sort((a, b) => (a.deadline || '9999-12-31').localeCompare(b.deadline || '9999-12-31'));
        } else if (this.sortBy === 'teamSize') {
            list.sort((a, b) => (b.teamSize || 0) - (a.teamSize || 0));
        } else if (this.sortBy === 'name') {
            list.sort((a, b) => (a.name || '').localeCompare(b.name || ''));
        }

        return list;
    }

    get hasFilteredProjects() { return this.filteredProjects.length > 0; }
    get isCardView() { return this.viewMode === 'card'; }
    get isTableView() { return this.viewMode === 'table'; }
    get cardToggleClass() { return this.isCardView ? 'sp-toggle-btn sp-toggle-active' : 'sp-toggle-btn'; }
    get tableToggleClass() { return this.isTableView ? 'sp-toggle-btn sp-toggle-active' : 'sp-toggle-btn'; }
    get saveButtonLabel() { return this.isSaving ? 'Creating...' : 'Create Project'; }

    // Workspace tab getters
    get isTabOverview() { return this.activeTab === 'overview'; }
    get isTabSkills() { return this.activeTab === 'skills'; }
    get isTabMatching() { return this.activeTab === 'matching'; }
    get isTabApps() { return this.activeTab === 'apps'; }
    get isTabTeam() { return this.activeTab === 'team'; }
    get isTabMembers() { return this.activeTab === 'members'; }
    get isTabTasks() { return this.activeTab === 'tasks'; }

    get tabOverviewClass() { return this.isTabOverview ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabSkillsClass() { return this.isTabSkills ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabMatchingClass() { return this.isTabMatching ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabAppsClass() { return this.isTabApps ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabTeamClass() { return this.isTabTeam ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabMembersClass() { return this.isTabMembers ? 'sp-tab sp-tab-active' : 'sp-tab'; }
    get tabTasksClass() { return this.isTabTasks ? 'sp-tab sp-tab-active' : 'sp-tab'; }

    get wsSkillsCount() { return this.wsSkills.length; }
    get wsAppsCount() { return this.wsApps.length; }
    get wsMembersCount() { return this.wsTeam && this.wsTeam.members ? this.wsTeam.members.length : 0; }
    get wsTasksCount() { return this.wsTasks.length; }

    get taskStatusOptions() {
        return [
            { label: 'Not Started', value: 'Not Started' },
            { label: 'In Progress', value: 'In Progress' },
            { label: 'Blocked', value: 'Blocked' },
            { label: 'Completed', value: 'Completed' }
        ];
    }

    get wsTaskEyebrow() { return this.isWsTaskEdit ? 'EDIT PROJECT TASK' : 'NEW PROJECT TASK'; }
    get wsTaskTitle() { return this.isWsTaskEdit ? 'Update Project Task' : 'Create Project Task'; }
    get wsTaskSaveLabel() { return this.isSaving ? 'Saving...' : (this.isWsTaskEdit ? 'Save Changes' : 'Create Task'); }

    get hasWsSkills() { return this.wsSkills.length > 0; }
    get hasWsMatches() { return this.wsMatches.length > 0; }
    get hasWsApps() { return this.wsApps.length > 0; }
    get hasWsTeam() { return Boolean(this.wsTeam); }
    get hasWsTeamMembers() { return this.wsTeam && this.wsTeam.members && this.wsTeam.members.length > 0; }
    get hasWsTasks() { return this.wsTasks.length > 0; }

    // Filter handlers
    handleSearch(event) {
        this.searchKey = event.target.value ? event.target.value.trim().toLowerCase() : '';
    }

    handleStatusChange(event) {
        this.onlyOverdue = false;
        this.selectedStatus = event.detail.value;
    }

    handlePriorityChange(event) {
        this.selectedPriority = event.detail.value;
    }

    handleSortChange(event) {
        this.sortBy = event.detail.value;
    }

    handleQuickStatus(event) {
        this.onlyOverdue = false;
        this.selectedStatus = event.currentTarget.dataset.status;
    }

    handleQuickOverdue() {
        this.selectedStatus = 'All';
        this.onlyOverdue = !this.onlyOverdue;
    }

    clearFilters() {
        this.searchKey = '';
        this.selectedStatus = 'All';
        this.selectedPriority = 'All';
        this.onlyOverdue = false;
    }

    showCardView() { this.viewMode = 'card'; }
    showTableView() { this.viewMode = 'table'; }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredProjectsResult)
            .catch(err => { this.errorMessage = this.extractError(err); })
            .finally(() => { this.isLoading = false; });
    }

    // Create Project Modal
    emptyProjectForm() {
        const today = new Date().toISOString().split('T')[0];
        return {
            projectName: '',
            description: '',
            category: 'Salesforce',
            priority: 'Medium',
            teamSize: 2,
            budget: null,
            startDate: today,
            deadline: ''
        };
    }

    openCreateModal() {
        this.newProject = this.emptyProjectForm();
        this.isCreateModalOpen = true;
    }

    closeCreateModal() {
        this.isCreateModalOpen = false;
    }

    handleFormChange(event) {
        const field = event.currentTarget.dataset.field;
        const val = event.detail && event.detail.value !== undefined ? event.detail.value : event.target.value;
        this.newProject = { ...this.newProject, [field]: val };
    }

    handleCreateProject() {
        const { projectName, description, category, teamSize, startDate, deadline, budget, priority } = this.newProject;
        if (!projectName || !projectName.trim()) {
            this.toast('Validation Error', 'Project Name is required.', 'error');
            return;
        }
        const sizeNum = Number(teamSize);
        if (!sizeNum || sizeNum < 1 || sizeNum > 50) {
            this.toast('Validation Error', 'Team Size must be between 1 and 50.', 'error');
            return;
        }
        if (startDate && deadline && deadline < startDate) {
            this.toast('Validation Error', 'Deadline cannot be earlier than Start Date.', 'error');
            return;
        }

        this.isSaving = true;
        createProject({
            projectName: projectName.trim(),
            description,
            category,
            teamSize: sizeNum,
            startDate: startDate || null,
            deadline: deadline || null,
            budget: budget ? Number(budget) : null,
            priority
        })
            .then(() => {
                this.toast('Project Created', `"${projectName.trim()}" is now Open on Skillora.`, 'success');
                this.isCreateModalOpen = false;
                return refreshApex(this.wiredProjectsResult);
            })
            .catch(err => this.toast('Error Creating Project', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    // Unified Workspace Modal
    openWorkspace(event) {
        const projId = event.currentTarget.dataset.id;
        const found = this.projects.find(p => p.id === projId);
        if (!found) {
            return;
        }
        this.activeProject = found;
        this.activeTab = 'overview';
        this.isWorkspaceOpen = true;
        this.loadOverviewCounts();
    }

    loadOverviewCounts() {
        const projectId = this.activeProject.id;
        if (!projectId) return;
        this.isWsLoading = true;
        Promise.all([
            this.fetchSkills(projectId),
            this.fetchApps(projectId),
            this.fetchTeam(projectId),
            this.fetchTasks(projectId)
        ])
            .catch(err => this.toast('Workspace Error', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    fetchSkills(projectId) {
        return getProjectSkills({ projectId }).then(res => {
            this.wsSkills = (res || []).map(sk => ({
                ...sk,
                requiredLevel: sk.requiredLevel || 'Any',
                minExpDisplay: sk.minimumExperience != null ? `${sk.minimumExperience} yrs` : 'N/A',
                weightDisplay: sk.weight != null ? sk.weight : 1
            }));
        });
    }

    fetchApps(projectId) {
        return getProjectApplications({ projectId }).then(res => {
            this.wsApps = (res || []).map(a => ({
                ...a,
                developerCode: a.developerCode || 'DEV',
                scoreDisplay: a.matchScore != null ? `${Number(a.matchScore).toFixed(0)}%` : '—',
                statusClass: this.getAppBadge(a.status)
            }));
        });
    }

    fetchTeam(projectId) {
        return getProjectTeam({ projectId }).then(res => {
            if (!res) {
                this.wsTeam = null;
                return;
            }
            const members = (res.members || []).map(mem => ({
                ...mem,
                developerCode: mem.developerCode || 'DEV',
                developerEmailDisplay: mem.developerEmail || '—',
                teamNameDisplay: mem.teamName || res.name || '—',
                projectNameDisplay: mem.projectName || res.projectName || this.activeProject.name || '—',
                joinDateDisplay: mem.joinDate || '—',
                scoreDisplay: mem.matchScore != null ? `${Number(mem.matchScore).toFixed(0)}%` : '—',
                statusClass: mem.status === 'Active' ? 'sp-badge sp-badge-emerald' : 'sp-badge sp-badge-slate',
                canRemove: mem.status === 'Active' || mem.status === 'Invited'
            }));
            this.wsTeam = {
                ...res,
                projectNameDisplay: res.projectName || this.activeProject.name || '—',
                teamLeadName: res.teamLeadName || 'Unassigned',
                formationDateDisplay: res.formationDate || '—',
                capacityDisplay: res.capacity != null ? res.capacity : '—',
                activeCount: members.filter(m => m.canRemove).length,
                members
            };
        });
    }

    fetchTasks(projectId) {
        return getProjectTasks({ projectId }).then(res => {
            this.wsTasks = (res || []).map(t => {
                const comp = t.completion != null ? Number(t.completion) : 0;
                return {
                    ...t,
                    developerName: t.developerName || 'Unassigned',
                    developerCode: t.developerCode || '',
                    priority: t.priority || 'Medium',
                    priorityClass: this.getPriorityBadge(t.priority),
                    startDateDisplay: t.startDate || '—',
                    dueDateDisplay: t.dueDate || 'TBD',
                    completionDisplay: comp,
                    statusClass: this.getTaskBadge(t.status),
                    canComplete: t.status !== 'Completed',
                    barStyle: `width: ${Math.max(4, Math.min(100, comp))}%;`
                };
            });
        });
    }

    closeWorkspace() {
        this.isWorkspaceOpen = false;
    }

    switchTab(event) {
        this.activeTab = event.currentTarget.dataset.tab;
        this.loadActiveTabData();
    }

    loadActiveTabData() {
        const projectId = this.activeProject.id;
        if (!projectId) {
            return;
        }
        if (this.activeTab === 'overview') {
            this.loadOverviewCounts();
            return;
        }
        this.isWsLoading = true;
        let promise;

        if (this.activeTab === 'skills') {
            promise = this.fetchSkills(projectId);
        } else if (this.activeTab === 'matching') {
            promise = getMatches({ projectId }).then(res => {
                this.wsMatches = (res || []).map(m => ({
                    ...m,
                    developerCode: m.developerCode || 'DEV',
                    experienceLevel: m.experienceLevel || 'Developer',
                    availBadgeClass: m.availability === 'Available' ? 'sp-badge sp-badge-emerald' : 'sp-badge sp-badge-rose',
                    eligBadgeClass: m.isEligible ? 'sp-badge sp-badge-indigo' : 'sp-badge sp-badge-slate',
                    eligLabel: m.isEligible ? 'Eligible' : 'Ineligible',
                    applyDisabled: !m.isEligible,
                    barStyle: `width: ${Math.max(4, Math.min(100, m.matchScore || 0))}%;`
                }));
            });
        } else if (this.activeTab === 'apps') {
            promise = this.fetchApps(projectId);
        } else if (this.activeTab === 'team' || this.activeTab === 'members') {
            promise = this.fetchTeam(projectId);
        } else {
            promise = this.fetchTasks(projectId);
        }

        promise
            .catch(err => this.toast('Workspace Error', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    handleApplyFromMatch(event) {
        const developerId = event.currentTarget.dataset.devid;
        const score = Number(event.currentTarget.dataset.score);
        this.isWsLoading = true;
        applyToProject({
            projectId: this.activeProject.id,
            developerId,
            matchScore: score,
            coverMessage: 'Applied via Skillora Project Workspace'
        })
            .then(() => {
                this.toast('Application Submitted', 'FCFS allocation processed automatically.', 'success');
                return refreshApex(this.wiredProjectsResult);
            })
            .then(() => {
                this.activeTab = 'apps';
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Application Blocked', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    handleAppDecision(event) {
        const applicationId = event.currentTarget.dataset.id;
        const status = event.currentTarget.dataset.status;
        this.isWsLoading = true;
        updateApplicationStatus({ applicationId, status })
            .then(() => {
                this.toast('Status Updated', `Application marked as ${status}.`, 'success');
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    handleRemoveMember(event) {
        const teamMemberId = event.currentTarget.dataset.id;
        this.isWsLoading = true;
        removeMember({ teamMemberId })
            .then(() => {
                this.toast('Member Removed', 'Developer availability refreshed automatically.', 'success');
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Remove Failed', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    handleCompleteTask(event) {
        const taskId = event.currentTarget.dataset.id;
        this.isWsLoading = true;
        updateTask({ taskId, status: 'Completed', completion: 100 })
            .then(() => {
                this.toast('Task Completed', 'Task marked 100% Completed.', 'success');
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Task Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isWsLoading = false; });
    }

    emptyTaskForm() {
        return {
            taskId: null,
            taskName: '',
            developerId: '',
            priority: 'Medium',
            status: 'Not Started',
            completion: 0,
            startDate: new Date().toISOString().split('T')[0],
            dueDate: ''
        };
    }

    openWsCreateTask() {
        this.isWsTaskEdit = false;
        this.wsTaskForm = this.emptyTaskForm();
        this.isWsTaskModalOpen = true;
    }

    openWsEditTask(event) {
        const id = event.currentTarget.dataset.id;
        const t = this.wsTasks.find(item => item.id === id);
        if (!t) return;
        this.isWsTaskEdit = true;
        this.wsTaskForm = {
            taskId: t.id,
            taskName: t.name,
            developerId: t.developerId || '',
            priority: t.priority || 'Medium',
            status: t.status || 'Not Started',
            completion: t.completion != null ? Number(t.completion) : 0,
            startDate: t.startDate || '',
            dueDate: t.dueDate || ''
        };
        this.isWsTaskModalOpen = true;
    }

    closeWsTaskModal() { this.isWsTaskModalOpen = false; }

    handleWsTaskChange(event) {
        const field = event.currentTarget.dataset.field;
        const val = event.detail && event.detail.value !== undefined ? event.detail.value : event.target.value;
        this.wsTaskForm = { ...this.wsTaskForm, [field]: val };
    }

    saveWsTask() {
        const f = this.wsTaskForm;
        if (!f.taskName || !f.taskName.trim()) {
            this.toast('Validation Error', 'Task Name is required.', 'error');
            return;
        }
        if (!f.developerId) {
            this.toast('Validation Error', 'Assigned Developer is required.', 'error');
            return;
        }
        if (f.startDate && f.dueDate && f.dueDate < f.startDate) {
            this.toast('Validation Error', 'Due Date cannot be earlier than Start Date.', 'error');
            return;
        }

        this.isSaving = true;
        const promise = this.isWsTaskEdit
            ? editTask({
                taskId: f.taskId,
                taskName: f.taskName.trim(),
                developerId: f.developerId,
                priority: f.priority,
                status: f.status,
                startDate: f.startDate || null,
                dueDate: f.dueDate || null,
                completion: f.completion !== '' && f.completion != null ? Number(f.completion) : 0
            })
            : createTask({
                projectId: this.activeProject.id,
                taskName: f.taskName.trim(),
                developerId: f.developerId,
                description: null,
                priority: f.priority,
                startDate: f.startDate || null,
                dueDate: f.dueDate || null
            });

        promise
            .then(() => {
                this.toast(this.isWsTaskEdit ? 'Task Updated' : 'Task Created', `"${f.taskName.trim()}" saved.`, 'success');
                this.isWsTaskModalOpen = false;
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Task Save Failed', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    askWsDeleteTask(event) {
        this.pendingDeleteTaskId = event.currentTarget.dataset.id;
        this.pendingDeleteTaskName = event.currentTarget.dataset.name;
        this.isWsDeleteOpen = true;
    }

    cancelWsDelete() { this.isWsDeleteOpen = false; this.pendingDeleteTaskId = null; }

    confirmWsDelete() {
        if (!this.pendingDeleteTaskId) return;
        this.isWsDeleteOpen = false;
        this.isWsLoading = true;
        deleteTask({ taskId: this.pendingDeleteTaskId })
            .then(() => {
                this.toast('Task Deleted', 'Task removed from project.', 'success');
                this.loadActiveTabData();
            })
            .catch(err => this.toast('Delete Failed', this.extractError(err), 'error'))
            .finally(() => { this.pendingDeleteTaskId = null; this.isWsLoading = false; });
    }

    handleOpenGenericRecord(event) {
        const recordId = event.currentTarget.dataset.id;
        const objectApiName = event.currentTarget.dataset.object;
        if (!recordId || !objectApiName) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName, actionName: 'view' }
        });
    }

    stopProp(event) { event.stopPropagation(); }

    // Standard Navigation
    handleView(event) {
        const projectId = event.currentTarget.dataset.id;
        if (!projectId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: projectId, objectApiName: 'Project__c', actionName: 'view' }
        });
    }

    handleEdit(event) {
        const projectId = event.currentTarget.dataset.id;
        if (!projectId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: projectId, objectApiName: 'Project__c', actionName: 'edit' }
        });
    }

    handleNewProjectStandard() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: { objectApiName: 'Project__c', actionName: 'new' }
        });
    }

    // Badge helpers
    getStatusBadge(status) {
        const map = {
            Open: 'sp-badge sp-badge-emerald',
            Completed: 'sp-badge sp-badge-indigo',
            Claimed: 'sp-badge sp-badge-blue',
            'In Progress': 'sp-badge sp-badge-amber',
            'Team Formation': 'sp-badge sp-badge-violet',
            Cancelled: 'sp-badge sp-badge-rose',
            Draft: 'sp-badge sp-badge-slate'
        };
        return map[status] || 'sp-badge sp-badge-slate';
    }

    getAppBadge(status) {
        const map = {
            Accepted: 'sp-badge sp-badge-emerald',
            Rejected: 'sp-badge sp-badge-rose',
            Pending: 'sp-badge sp-badge-amber',
            Shortlisted: 'sp-badge sp-badge-indigo',
            Withdrawn: 'sp-badge sp-badge-slate'
        };
        return map[status] || 'sp-badge sp-badge-slate';
    }

    getTaskBadge(status) {
        const map = {
            Completed: 'sp-badge sp-badge-emerald',
            'In Progress': 'sp-badge sp-badge-blue',
            Blocked: 'sp-badge sp-badge-rose',
            'Not Started': 'sp-badge sp-badge-slate'
        };
        return map[status] || 'sp-badge sp-badge-slate';
    }

    getPriorityBadge(priority) {
        const map = {
            Critical: 'sp-badge sp-badge-rose',
            High: 'sp-badge sp-badge-amber',
            Medium: 'sp-badge sp-badge-blue',
            Low: 'sp-badge sp-badge-slate'
        };
        return map[priority] || 'sp-badge sp-badge-slate';
    }

    getPriorityText(priority) {
        if (priority === 'Critical') return 'sp-text-rose';
        if (priority === 'High') return 'sp-text-amber';
        if (priority === 'Medium') return 'sp-text-blue';
        return 'sp-text-slate';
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
