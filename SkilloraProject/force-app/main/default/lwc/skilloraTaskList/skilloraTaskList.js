import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getAllTasks from '@salesforce/apex/SkilloraTaskController.getAllTasks';
import createTask from '@salesforce/apex/SkilloraTaskController.createTask';
import editTask from '@salesforce/apex/SkilloraTaskController.editTask';
import updateTask from '@salesforce/apex/SkilloraTaskController.updateTask';
import deleteTask from '@salesforce/apex/SkilloraTaskController.deleteTask';
import getProjects from '@salesforce/apex/SkilloraProjectController.getProjects';
import getActiveDevelopers from '@salesforce/apex/SkilloraTeamController.getActiveDevelopers';

export default class SkilloraTaskList extends NavigationMixin(LightningElement) {
    wiredTasksResult;
    @track tasks = [];
    @track projectOptionsRaw = [];
    @track developerOptionsRaw = [];

    searchKey = '';
    selectedProject = 'All';
    selectedStatus = 'All';
    selectedPriority = 'All';
    isLoading = true;
    errorMessage = '';

    // Form Modal
    isFormModalOpen = false;
    isEditMode = false;
    isSaving = false;
    @track taskForm = this.emptyForm();

    // Delete Modal
    isDeleteModalOpen = false;
    pendingDeleteId = null;
    pendingDeleteName = '';

    @wire(getAllTasks)
    wiredTasks(result) {
        this.wiredTasksResult = result;
        const { data, error } = result;
        this.isLoading = false;
        if (data) {
            this.tasks = data.map(t => this.decorateTask(t));
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.tasks = [];
        }
    }

    @wire(getProjects)
    wiredProjects({ data }) {
        if (data) {
            this.projectOptionsRaw = data.map(p => ({ label: p.name, value: p.id }));
        }
    }

    @wire(getActiveDevelopers)
    wiredDevelopers({ data }) {
        if (data) {
            this.developerOptionsRaw = data.map(d => ({ label: d.label, value: d.id }));
        }
    }

    decorateTask(t) {
        const comp = t.completion != null ? Number(t.completion) : 0;
        return {
            ...t,
            projectNameDisplay: t.projectName || '—',
            developerNameDisplay: t.developerName || 'Unassigned',
            developerCode: t.developerCode || '',
            priorityDisplay: t.priority || 'Medium',
            statusDisplay: t.status || 'Not Started',
            startDateDisplay: t.startDate || '—',
            dueDateDisplay: t.dueDate || 'TBD',
            completionDisplay: comp,
            barStyle: `width: ${Math.max(4, Math.min(100, comp))}%;`,
            statusClass: this.getStatusBadge(t.status),
            priorityClass: this.getPriorityBadge(t.priority),
            canComplete: t.status !== 'Completed'
        };
    }

    get totalCount() { return this.tasks.length; }
    get notStartedCount() { return this.tasks.filter(t => t.status === 'Not Started').length; }
    get inProgressCount() { return this.tasks.filter(t => t.status === 'In Progress').length; }
    get blockedCount() { return this.tasks.filter(t => t.status === 'Blocked').length; }
    get completedCount() { return this.tasks.filter(t => t.status === 'Completed').length; }

    get projectPickOptions() { return this.projectOptionsRaw; }
    get developerPickOptions() { return this.developerOptionsRaw; }
    get projectFilterOptions() { return [{ label: 'All Projects', value: 'All' }, ...this.projectOptionsRaw]; }
    get statusPickOptions() {
        return [
            { label: 'Not Started', value: 'Not Started' },
            { label: 'In Progress', value: 'In Progress' },
            { label: 'Blocked', value: 'Blocked' },
            { label: 'Completed', value: 'Completed' }
        ];
    }
    get statusFilterOptions() { return [{ label: 'All Statuses', value: 'All' }, ...this.statusPickOptions]; }
    get priorityPickOptions() {
        return [
            { label: 'Low', value: 'Low' },
            { label: 'Medium', value: 'Medium' },
            { label: 'High', value: 'High' },
            { label: 'Critical', value: 'Critical' }
        ];
    }
    get priorityFilterOptions() { return [{ label: 'All Priorities', value: 'All' }, ...this.priorityPickOptions]; }

    get hasActiveFilters() {
        return Boolean(this.searchKey) || this.selectedProject !== 'All' || this.selectedStatus !== 'All' || this.selectedPriority !== 'All';
    }

    get filteredTasks() {
        let list = [...this.tasks];
        if (this.searchKey) {
            const q = this.searchKey;
            list = list.filter(t =>
                (t.name || '').toLowerCase().includes(q) ||
                (t.projectName || '').toLowerCase().includes(q) ||
                (t.developerName || '').toLowerCase().includes(q) ||
                (t.developerCode || '').toLowerCase().includes(q)
            );
        }
        if (this.selectedProject !== 'All') list = list.filter(t => t.projectId === this.selectedProject);
        if (this.selectedStatus !== 'All') list = list.filter(t => t.status === this.selectedStatus);
        if (this.selectedPriority !== 'All') list = list.filter(t => t.priority === this.selectedPriority);
        return list;
    }

    get hasFilteredTasks() { return this.filteredTasks.length > 0; }
    get formEyebrow() { return this.isEditMode ? 'EDIT TASK' : 'NEW TASK'; }
    get formTitle() { return this.isEditMode ? 'Update Project Task' : 'Create Project Task'; }
    get saveLabel() { return this.isSaving ? 'Saving...' : (this.isEditMode ? 'Save Changes' : 'Create Task'); }

    handleSearch(e) { this.searchKey = (e.target.value || '').trim().toLowerCase(); }
    handleProjectFilter(e) { this.selectedProject = e.detail.value; }
    handleStatusFilter(e) { this.selectedStatus = e.detail.value; }
    handlePriorityFilter(e) { this.selectedPriority = e.detail.value; }
    handleQuickStatus(e) { this.selectedStatus = e.currentTarget.dataset.status; }
    clearFilters() {
        this.searchKey = '';
        this.selectedProject = 'All';
        this.selectedStatus = 'All';
        this.selectedPriority = 'All';
    }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredTasksResult)
            .catch(err => { this.errorMessage = this.extractError(err); })
            .finally(() => { this.isLoading = false; });
    }

    emptyForm() {
        return {
            taskId: null,
            taskName: '',
            projectId: '',
            developerId: '',
            priority: 'Medium',
            status: 'Not Started',
            completion: 0,
            startDate: new Date().toISOString().split('T')[0],
            dueDate: ''
        };
    }

    openCreateModal() {
        this.isEditMode = false;
        this.taskForm = this.emptyForm();
        this.isFormModalOpen = true;
    }

    openEditModal(e) {
        const id = e.currentTarget.dataset.id;
        const t = this.tasks.find(item => item.id === id);
        if (!t) return;
        this.isEditMode = true;
        this.taskForm = {
            taskId: t.id,
            taskName: t.name,
            projectId: t.projectId,
            developerId: t.developerId || '',
            priority: t.priority || 'Medium',
            status: t.status || 'Not Started',
            completion: t.completion != null ? Number(t.completion) : 0,
            startDate: t.startDate || '',
            dueDate: t.dueDate || ''
        };
        this.isFormModalOpen = true;
    }

    closeFormModal() { this.isFormModalOpen = false; }
    stopProp(e) { e.stopPropagation(); }

    handleFormChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.detail && e.detail.value !== undefined ? e.detail.value : e.target.value;
        this.taskForm = { ...this.taskForm, [field]: val };
    }

    handleSaveTask() {
        const f = this.taskForm;
        if (!f.taskName || !f.taskName.trim()) {
            this.toast('Validation Error', 'Task Name is required.', 'error');
            return;
        }
        if (!this.isEditMode && !f.projectId) {
            this.toast('Validation Error', 'Please select a Project.', 'error');
            return;
        }
        if (!f.developerId) {
            this.toast('Validation Error', 'Please assign a Developer.', 'error');
            return;
        }
        if (f.startDate && f.dueDate && f.dueDate < f.startDate) {
            this.toast('Validation Error', 'Due Date cannot be earlier than Start Date.', 'error');
            return;
        }

        this.isSaving = true;
        const promise = this.isEditMode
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
                projectId: f.projectId,
                taskName: f.taskName.trim(),
                developerId: f.developerId,
                description: null,
                priority: f.priority,
                startDate: f.startDate || null,
                dueDate: f.dueDate || null
            });

        promise
            .then(() => {
                this.toast(this.isEditMode ? 'Task Updated' : 'Task Created', `"${f.taskName.trim()}" saved successfully.`, 'success');
                this.isFormModalOpen = false;
                return refreshApex(this.wiredTasksResult);
            })
            .catch(err => this.toast('Save Failed', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    handleQuickComplete(e) {
        const taskId = e.currentTarget.dataset.id;
        this.isLoading = true;
        updateTask({ taskId, status: 'Completed', completion: 100 })
            .then(() => {
                this.toast('Task Completed', 'Marked 100% Completed.', 'success');
                return refreshApex(this.wiredTasksResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.isLoading = false; });
    }

    askDeleteTask(e) {
        this.pendingDeleteId = e.currentTarget.dataset.id;
        this.pendingDeleteName = e.currentTarget.dataset.name;
        this.isDeleteModalOpen = true;
    }

    cancelDelete() { this.isDeleteModalOpen = false; this.pendingDeleteId = null; }

    confirmDelete() {
        if (!this.pendingDeleteId) return;
        this.isDeleteModalOpen = false;
        this.isLoading = true;
        deleteTask({ taskId: this.pendingDeleteId })
            .then(() => {
                this.toast('Task Deleted', 'Task removed from Salesforce.', 'success');
                return refreshApex(this.wiredTasksResult);
            })
            .catch(err => this.toast('Delete Failed', this.extractError(err), 'error'))
            .finally(() => { this.pendingDeleteId = null; this.isLoading = false; });
    }

    handleOpenRecord(e) {
        e.stopPropagation();
        const recordId = e.currentTarget.dataset.id;
        const objectApiName = e.currentTarget.dataset.object;
        if (!recordId || !objectApiName) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName, actionName: 'view' }
        });
    }

    handleOpenStandardList() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: { objectApiName: 'Project_Task__c', actionName: 'list' }
        });
    }

    getStatusBadge(status) {
        const map = {
            Completed: 'skt-badge skt-badge-emerald',
            'In Progress': 'skt-badge skt-badge-blue',
            Blocked: 'skt-badge skt-badge-rose',
            'Not Started': 'skt-badge skt-badge-slate'
        };
        return map[status] || 'skt-badge skt-badge-slate';
    }

    getPriorityBadge(priority) {
        const map = {
            Critical: 'skt-badge skt-badge-rose',
            High: 'skt-badge skt-badge-amber',
            Medium: 'skt-badge skt-badge-blue',
            Low: 'skt-badge skt-badge-slate'
        };
        return map[priority] || 'skt-badge skt-badge-slate';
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
