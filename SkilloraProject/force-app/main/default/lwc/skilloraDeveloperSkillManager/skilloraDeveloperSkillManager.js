import { LightningElement, wire, track } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

import getDeveloperSkills from '@salesforce/apex/SkilloraDeveloperSkillController.getDeveloperSkills';
import getSkillsGroupedSummary from '@salesforce/apex/SkilloraDeveloperSkillController.getSkillsGroupedSummary';
import getPickerOptions from '@salesforce/apex/SkilloraDeveloperSkillController.getPickerOptions';
import addDeveloperSkill from '@salesforce/apex/SkilloraDeveloperSkillController.addDeveloperSkill';
import updateDeveloperSkill from '@salesforce/apex/SkilloraDeveloperSkillController.updateDeveloperSkill';
import deleteDeveloperSkill from '@salesforce/apex/SkilloraDeveloperSkillController.deleteDeveloperSkill';

export default class SkilloraDeveloperSkillManager extends NavigationMixin(LightningElement) {
    wiredListResult;
    wiredGroupResult;

    @track rows = [];
    @track groups = [];
    @track devOptions = [];
    @track skillOptions = [];

    viewMode = 'grouped'; // 'table' | 'grouped'
    searchKey = '';
    selectedLevel = 'All';
    selectedAvailability = 'All';
    selectedCertified = 'All';
    isLoading = true;
    errorMessage = '';

    // Add / Edit Modal
    isFormOpen = false;
    isEditMode = false;
    isSaving = false;
    @track form = this.emptyForm();

    // Delete Modal
    isDeleteOpen = false;
    pendingRow = null;

    @wire(getPickerOptions)
    wiredOptions({ data }) {
        if (data) {
            this.devOptions = data.developers || [];
            this.skillOptions = data.skills || [];
        }
    }

    @wire(getDeveloperSkills, { developerId: null, skillId: null })
    wiredList(result) {
        this.wiredListResult = result;
        const { data, error } = result;
        this.isLoading = false;
        if (data) {
            this.rows = data.map(r => this.decorateRow(r));
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.rows = [];
        }
    }

    @wire(getSkillsGroupedSummary)
    wiredGroups(result) {
        this.wiredGroupResult = result;
        const { data } = result;
        if (data) {
            this.groups = data.map(g => ({
                ...g,
                barStyle: `width: ${Math.max(4, g.availabilityPercent || 0)}%;`,
                barClass: (g.availabilityPercent || 0) >= 50 ? 'dsm-bar-fill dsm-fill-emerald' : 'dsm-bar-fill dsm-fill-amber',
                developers: (g.developers || []).map(d => this.decorateRow(d))
            }));
        }
    }

    decorateRow(r) {
        return {
            ...r,
            yearsDisplay: r.yearsOfExperience != null ? `${r.yearsOfExperience} yrs` : '—',
            lastUsedDisplay: r.lastUsed || '—',
            levelClass: this.getLevelClass(r.experienceLevel),
            availClass: r.availability === 'Available' ? 'dsm-badge dsm-badge-emerald' : 'dsm-badge dsm-badge-rose',
            certLabel: r.certified ? 'Certified' : '—',
            initials: this.getInitials(r.developerName)
        };
    }

    get totalAssignments() { return this.rows.length; }
    get uniqueSkillsCount() { return this.groups.length; }
    get expertCount() { return this.rows.filter(r => r.experienceLevel === 'Expert').length; }
    get certifiedCount() { return this.rows.filter(r => r.certified).length; }
    get availableLinksCount() { return this.rows.filter(r => r.profileStatus === 'Active' && r.availability === 'Available').length; }

    get isTableView() { return this.viewMode === 'table'; }
    get isGroupedView() { return this.viewMode === 'grouped'; }
    get tableToggleClass() { return this.isTableView ? 'dsm-toggle dsm-toggle-active' : 'dsm-toggle'; }
    get groupedToggleClass() { return this.isGroupedView ? 'dsm-toggle dsm-toggle-active' : 'dsm-toggle'; }

    get levelFilterOptions() {
        return [
            { label: 'All Levels', value: 'All' },
            { label: 'Beginner', value: 'Beginner' },
            { label: 'Intermediate', value: 'Intermediate' },
            { label: 'Advanced', value: 'Advanced' },
            { label: 'Expert', value: 'Expert' }
        ];
    }
    get levelFormOptions() { return this.levelFilterOptions.filter(o => o.value !== 'All'); }
    get availabilityFilterOptions() {
        return [
            { label: 'All Availability', value: 'All' },
            { label: 'Available', value: 'Available' },
            { label: 'Unavailable', value: 'Unavailable' },
            { label: 'Busy', value: 'Busy' }
        ];
    }
    get certifiedFilterOptions() {
        return [
            { label: 'All Certs', value: 'All' },
            { label: 'Certified Only', value: 'Yes' },
            { label: 'Non-Certified', value: 'No' }
        ];
    }

    get filteredRows() {
        return this.applyRowFilters(this.rows);
    }

    get filteredGroups() {
        const q = this.searchKey;
        return this.groups
            .map(g => {
                const devs = this.applyRowFilters(g.developers);
                const matchesGroupName = !q || (g.skillName || '').toLowerCase().includes(q) || (g.category || '').toLowerCase().includes(q);
                if (matchesGroupName && this.selectedLevel === 'All' && this.selectedAvailability === 'All' && this.selectedCertified === 'All') {
                    return g;
                }
                if (devs.length === 0) return null;
                return { ...g, developers: devs };
            })
            .filter(Boolean);
    }

    applyRowFilters(list) {
        let out = [...list];
        if (this.searchKey) {
            const q = this.searchKey;
            out = out.filter(r =>
                (r.developerName || '').toLowerCase().includes(q) ||
                (r.developerCode || '').toLowerCase().includes(q) ||
                (r.skillName || '').toLowerCase().includes(q) ||
                (r.skillCategory || '').toLowerCase().includes(q)
            );
        }
        if (this.selectedLevel !== 'All') {
            out = out.filter(r => r.experienceLevel === this.selectedLevel);
        }
        if (this.selectedAvailability !== 'All') {
            out = out.filter(r => r.availability === this.selectedAvailability);
        }
        if (this.selectedCertified === 'Yes') {
            out = out.filter(r => r.certified === true);
        } else if (this.selectedCertified === 'No') {
            out = out.filter(r => !r.certified);
        }
        return out;
    }

    get hasFilteredRows() { return this.filteredRows.length > 0; }
    get hasFilteredGroups() { return this.filteredGroups.length > 0; }
    get hasActiveFilters() {
        return Boolean(this.searchKey) || this.selectedLevel !== 'All' || this.selectedAvailability !== 'All' || this.selectedCertified !== 'All';
    }

    get formTitle() { return this.isEditMode ? 'Edit Developer Skill' : 'Assign Skill to Developer'; }
    get formEyebrow() { return this.isEditMode ? 'UPDATE PROFICIENCY' : 'NEW SKILL ASSIGNMENT'; }
    get saveLabel() { return this.isSaving ? 'Saving...' : (this.isEditMode ? 'Save Changes' : 'Add Skill'); }

    setTableView() { this.viewMode = 'table'; }
    setGroupedView() { this.viewMode = 'grouped'; }

    handleSearch(e) { this.searchKey = (e.target.value || '').trim().toLowerCase(); }
    handleLevelChange(e) { this.selectedLevel = e.detail.value; }
    handleAvailabilityChange(e) { this.selectedAvailability = e.detail.value; }
    handleCertifiedChange(e) { this.selectedCertified = e.detail.value; }
    clearFilters() {
        this.searchKey = '';
        this.selectedLevel = 'All';
        this.selectedAvailability = 'All';
        this.selectedCertified = 'All';
    }

    handleRefresh() {
        this.isLoading = true;
        Promise.all([refreshApex(this.wiredListResult), refreshApex(this.wiredGroupResult)])
            .finally(() => { this.isLoading = false; });
    }

    emptyForm() {
        return {
            recordId: null,
            developerId: '',
            skillId: '',
            experienceLevel: 'Intermediate',
            yearsOfExperience: 1,
            certified: false,
            lastUsed: new Date().toISOString().split('T')[0]
        };
    }

    openAddModal() {
        this.isEditMode = false;
        this.form = this.emptyForm();
        this.isFormOpen = true;
    }

    openEditModal(e) {
        const id = e.currentTarget.dataset.id;
        const found = this.rows.find(r => r.id === id);
        if (!found) return;
        this.isEditMode = true;
        this.form = {
            recordId: found.id,
            developerId: found.developerId,
            skillId: found.skillId,
            experienceLevel: found.experienceLevel || 'Intermediate',
            yearsOfExperience: found.yearsOfExperience != null ? found.yearsOfExperience : 0,
            certified: found.certified === true,
            lastUsed: found.lastUsed || ''
        };
        this.isFormOpen = true;
    }

    closeFormModal() { this.isFormOpen = false; }
    stopProp(e) { e.stopPropagation(); }

    handleFormChange(e) {
        const field = e.currentTarget.dataset.field;
        const val = e.target.type === 'checkbox'
            ? e.target.checked
            : (e.detail && e.detail.value !== undefined ? e.detail.value : e.target.value);
        this.form = { ...this.form, [field]: val };
    }

    handleSave() {
        const f = this.form;
        if (!this.isEditMode && (!f.developerId || !f.skillId)) {
            this.toast('Validation Error', 'Please select both a Developer and a Skill.', 'error');
            return;
        }
        this.isSaving = true;
        const yrs = f.yearsOfExperience !== '' && f.yearsOfExperience != null ? Number(f.yearsOfExperience) : null;
        const p = this.isEditMode
            ? updateDeveloperSkill({
                recordId: f.recordId,
                experienceLevel: f.experienceLevel,
                yearsOfExperience: yrs,
                certified: f.certified === true,
                lastUsed: f.lastUsed || null
            })
            : addDeveloperSkill({
                developerId: f.developerId,
                skillId: f.skillId,
                experienceLevel: f.experienceLevel,
                yearsOfExperience: yrs,
                certified: f.certified === true,
                lastUsed: f.lastUsed || null
            });

        p.then(() => {
            this.toast(this.isEditMode ? 'Skill Updated' : 'Skill Assigned', 'Developer skill saved. Matching open projects are checked automatically.', 'success');
            this.isFormOpen = false;
            return Promise.all([refreshApex(this.wiredListResult), refreshApex(this.wiredGroupResult)]);
        })
            .catch(err => this.toast('Save Failed', this.extractError(err), 'error'))
            .finally(() => { this.isSaving = false; });
    }

    askDelete(e) {
        const id = e.currentTarget.dataset.id;
        this.pendingRow = this.rows.find(r => r.id === id) || null;
        if (this.pendingRow) this.isDeleteOpen = true;
    }

    closeDeleteModal() { this.isDeleteOpen = false; this.pendingRow = null; }

    confirmDelete() {
        if (!this.pendingRow) return;
        const targetId = this.pendingRow.id;
        this.isDeleteOpen = false;
        this.isLoading = true;
        deleteDeveloperSkill({ recordId: targetId })
            .then(() => {
                this.toast('Skill Removed', 'Developer skill removed successfully.', 'success');
                return Promise.all([refreshApex(this.wiredListResult), refreshApex(this.wiredGroupResult)]);
            })
            .catch(err => this.toast('Delete Failed', this.extractError(err), 'error'))
            .finally(() => { this.pendingRow = null; this.isLoading = false; });
    }

    handleOpenDev(e) {
        const recordId = e.currentTarget.dataset.id;
        if (!recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName: 'Developer__c', actionName: 'view' }
        });
    }

    getInitials(name) {
        if (!name) return 'DV';
        const parts = name.trim().split(/\s+/);
        return parts.length >= 2 ? (parts[0][0] + parts[1][0]).toUpperCase() : name.slice(0, 2).toUpperCase();
    }

    getLevelClass(level) {
        const map = {
            Expert: 'dsm-badge dsm-badge-violet',
            Advanced: 'dsm-badge dsm-badge-indigo',
            Intermediate: 'dsm-badge dsm-badge-blue',
            Beginner: 'dsm-badge dsm-badge-slate'
        };
        return map[level] || 'dsm-badge dsm-badge-slate';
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
