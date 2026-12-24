import { LightningElement, wire, track } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

import getSkillsWithUsage from '@salesforce/apex/SkilloraSkillController.getSkillsWithUsage';
import getSkillCategories from '@salesforce/apex/SkilloraSkillController.getSkillCategories';
import createSkill from '@salesforce/apex/SkilloraSkillController.createSkill';
import updateSkill from '@salesforce/apex/SkilloraSkillController.updateSkill';
import deleteSkill from '@salesforce/apex/SkilloraSkillController.deleteSkill';

const PAGE_SIZE = 10;

export default class SkilloraSkillManager extends NavigationMixin(LightningElement) {
    wiredSkillsResult;
    @track skills = [];
    @track categories = [];

    searchKey = '';
    selectedCategory = 'All';
    selectedStatus = 'All';
    currentPage = 1;
    isLoading = true;
    errorMessage = '';

    // Add / Edit Modal
    isFormOpen = false;
    isEditMode = false;
    isSaving = false;
    @track form = this.emptyForm();

    // Delete Modal
    isDeleteOpen = false;
    pendingSkill = null;

    @wire(getSkillCategories)
    wiredCats({ data }) {
        if (data) {
            this.categories = data;
        }
    }

    @wire(getSkillsWithUsage)
    wiredSkills(result) {
        this.wiredSkillsResult = result;
        const { data, error } = result;
        this.isLoading = false;
        if (data) {
            this.skills = data.map(s => ({
                ...s,
                descriptionDisplay: s.description || '—',
                statusClass: s.status === 'Active' ? 'skm-badge skm-badge-emerald' : 'skm-badge skm-badge-slate',
                canDeleteLabel: s.canDelete ? 'Delete' : 'Protected',
                deleteBtnClass: s.canDelete ? 'skm-btn-danger-ghost' : 'skm-btn-locked',
                usageTotal: (s.developerCount || 0) + (s.projectCount || 0)
            }));
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.skills = [];
        }
    }

    get totalCount() { return this.skills.length; }
    get activeCount() { return this.skills.filter(s => s.status === 'Active').length; }
    get inactiveCount() { return this.skills.filter(s => s.status === 'Inactive').length; }
    get totalDevLinks() { return this.skills.reduce((sum, s) => sum + (s.developerCount || 0), 0); }
    get totalProjLinks() { return this.skills.reduce((sum, s) => sum + (s.projectCount || 0), 0); }
    get categoryCount() { return new Set(this.skills.map(s => s.category)).size; }

    get categoryFilterOptions() {
        return [{ label: 'All Categories', value: 'All' }, ...this.categories.map(c => ({ label: c, value: c }))];
    }
    get categoryFormOptions() {
        return this.categories.map(c => ({ label: c, value: c }));
    }
    get statusFilterOptions() {
        return [
            { label: 'All Statuses', value: 'All' },
            { label: 'Active', value: 'Active' },
            { label: 'Inactive', value: 'Inactive' }
        ];
    }
    get statusFormOptions() {
        return [
            { label: 'Active', value: 'Active' },
            { label: 'Inactive', value: 'Inactive' }
        ];
    }

    get filteredSkills() {
        let list = [...this.skills];
        if (this.searchKey) {
            const q = this.searchKey;
            list = list.filter(s =>
                (s.name || '').toLowerCase().includes(q) ||
                (s.category || '').toLowerCase().includes(q) ||
                (s.description || '').toLowerCase().includes(q)
            );
        }
        if (this.selectedCategory !== 'All') {
            list = list.filter(s => s.category === this.selectedCategory);
        }
        if (this.selectedStatus !== 'All') {
            list = list.filter(s => s.status === this.selectedStatus);
        }
        return list;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.filteredSkills.length / PAGE_SIZE));
    }

    get pagedSkills() {
        const safePage = Math.min(this.currentPage, this.totalPages);
        const start = (safePage - 1) * PAGE_SIZE;
        return this.filteredSkills.slice(start, start + PAGE_SIZE);
    }

    get hasSkills() { return this.pagedSkills.length > 0; }
    get showPagination() { return this.filteredSkills.length > PAGE_SIZE; }
    get isFirstPage() { return this.currentPage <= 1; }
    get isLastPage() { return this.currentPage >= this.totalPages; }
    get pageInfo() { return `Page ${Math.min(this.currentPage, this.totalPages)} of ${this.totalPages} (${this.filteredSkills.length} skills)`; }
    get hasActiveFilters() { return Boolean(this.searchKey) || this.selectedCategory !== 'All' || this.selectedStatus !== 'All'; }

    get formTitle() { return this.isEditMode ? 'Edit Skill' : 'Add New Skill'; }
    get formEyebrow() { return this.isEditMode ? 'UPDATE SKILL CATALOG' : 'NEW SKILL'; }
    get saveLabel() { return this.isSaving ? 'Saving...' : (this.isEditMode ? 'Save Changes' : 'Create Skill'); }

    handleSearch(e) {
        this.searchKey = (e.target.value || '').trim().toLowerCase();
        this.currentPage = 1;
    }
    handleCategoryFilter(e) {
        this.selectedCategory = e.detail.value;
        this.currentPage = 1;
    }
    handleStatusFilter(e) {
        this.selectedStatus = e.detail.value;
        this.currentPage = 1;
    }
    clearFilters() {
        this.searchKey = '';
        this.selectedCategory = 'All';
        this.selectedStatus = 'All';
        this.currentPage = 1;
    }
    prevPage() { if (this.currentPage > 1) this.currentPage--; }
    nextPage() { if (this.currentPage < this.totalPages) this.currentPage++; }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredSkillsResult)
            .catch(err => { this.errorMessage = this.extractError(err); })
            .finally(() => { this.isLoading = false; });
    }

    emptyForm() {
        return { id: null, name: '', category: 'Salesforce', description: '', status: 'Active' };
    }

    openCreateModal() {
        this.isEditMode = false;
        this.form = this.emptyForm();
        this.isFormOpen = true;
    }

    openEditModal(e) {
        const id = e.currentTarget.dataset.id;
        const found = this.skills.find(s => s.id === id);
        if (!found) return;
        this.isEditMode = true;
        this.form = {
            id: found.id,
            name: found.name,
            category: found.category,
            description: found.description || '',
            status: found.status
        };
        this.isFormOpen = true;
    }

    closeFormModal() { this.isFormOpen = false; }
    stopProp(e) { e.stopPropagation(); }

    handleFormChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.detail && e.detail.value !== undefined ? e.detail.value : e.target.value;
        this.form = { ...this.form, [field]: val };
    }

    handleSave() {
        if (!this.form.name || !this.form.name.trim()) {
            this.toast('Validation Error', 'Skill Name is required.', 'error');
            return;
        }
        this.isSaving = true;
        const p = this.isEditMode
            ? updateSkill({
                skillId: this.form.id,
                name: this.form.name.trim(),
                category: this.form.category,
                description: this.form.description,
                status: this.form.status
            })
            : createSkill({
                name: this.form.name.trim(),
                category: this.form.category,
                description: this.form.description,
                status: this.form.status
            });

        p.then(() => {
            this.toast(this.isEditMode ? 'Skill Updated' : 'Skill Created', `"${this.form.name.trim()}" saved successfully.`, 'success');
            this.isFormOpen = false;
            return refreshApex(this.wiredSkillsResult);
        })
            .catch(err => this.toast('Save Blocked', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    askDelete(e) {
        const id = e.currentTarget.dataset.id;
        this.pendingSkill = this.skills.find(s => s.id === id) || null;
        if (this.pendingSkill) {
            this.isDeleteOpen = true;
        }
    }

    closeDeleteModal() { this.isDeleteOpen = false; this.pendingSkill = null; }

    confirmDelete() {
        if (!this.pendingSkill) return;
        const target = this.pendingSkill;
        this.isDeleteOpen = false;
        this.isLoading = true;
        deleteSkill({ skillId: target.id })
            .then(() => {
                this.toast('Skill Deleted', `"${target.name}" was removed safely.`, 'success');
                return refreshApex(this.wiredSkillsResult);
            })
            .catch(err => this.toast('Safe Delete Blocked', this.extractError(err), 'warning'))
            .finally(() => { this.pendingSkill = null; this.isLoading = false; });
    }

    deactivateInstead() {
        if (!this.pendingSkill) return;
        const target = this.pendingSkill;
        this.isDeleteOpen = false;
        this.isLoading = true;
        updateSkill({
            skillId: target.id,
            name: target.name,
            category: target.category,
            description: target.description,
            status: 'Inactive'
        })
            .then(() => {
                this.toast('Skill Deactivated', `"${target.name}" is now Inactive and safely preserved.`, 'success');
                return refreshApex(this.wiredSkillsResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'))
            .finally(() => { this.pendingSkill = null; this.isLoading = false; });
    }

    handleOpenRecord(e) {
        const recordId = e.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName: 'Skill__c', actionName: 'view' }
        });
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
