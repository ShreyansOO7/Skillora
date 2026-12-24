import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getAllTeamMembers from '@salesforce/apex/SkilloraTeamController.getAllTeamMembers';
import removeMember from '@salesforce/apex/SkilloraTeamController.removeMember';

export default class SkilloraTeamMemberList extends NavigationMixin(LightningElement) {
    wiredResult;
    @track members = [];
    searchKey = '';
    selectedStatus = 'All';
    selectedRole = 'All';
    isLoading = true;
    errorMessage = '';

    isConfirmOpen = false;
    pendingRemoveId = null;
    pendingRemoveName = '';

    @wire(getAllTeamMembers)
    wiredMembers(result) {
        this.wiredResult = result;
        const { data, error } = result;
        this.isLoading = false;
        if (data) {
            this.members = data.map(m => ({
                ...m,
                developerNameDisplay: m.developerName || 'Unassigned',
                developerCodeDisplay: m.developerCode || '—',
                developerEmailDisplay: m.developerEmail || '—',
                teamNameDisplay: m.teamName || '—',
                projectNameDisplay: m.projectName || '—',
                roleDisplay: m.role || '—',
                scoreDisplay: m.matchScore != null ? `${Number(m.matchScore).toFixed(0)}%` : '—',
                joinDateDisplay: m.joinDate || '—',
                statusClass: this.getBadge(m.status),
                canRemove: m.status === 'Active' || m.status === 'Invited'
            }));
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.members = [];
        }
    }

    get totalCount() { return this.members.length; }
    get activeCount() { return this.members.filter(m => m.status === 'Active').length; }
    get invitedCount() { return this.members.filter(m => m.status === 'Invited').length; }
    get removedCount() { return this.members.filter(m => m.status === 'Removed').length; }
    get avgScore() {
        const scored = this.members.filter(m => m.matchScore != null);
        if (!scored.length) return 0;
        return Math.round(scored.reduce((s, m) => s + Number(m.matchScore), 0) / scored.length);
    }

    get statusOptions() {
        return [
            { label: 'All Statuses', value: 'All' },
            { label: 'Active', value: 'Active' },
            { label: 'Invited', value: 'Invited' },
            { label: 'Removed', value: 'Removed' }
        ];
    }

    get roleOptions() {
        return [
            { label: 'All Roles', value: 'All' },
            { label: 'Team Lead', value: 'Team Lead' },
            { label: 'Backend Developer', value: 'Backend Developer' },
            { label: 'Frontend Developer', value: 'Frontend Developer' },
            { label: 'Database Developer', value: 'Database Developer' },
            { label: 'UI/UX Designer', value: 'UI/UX Designer' },
            { label: 'Tester', value: 'Tester' },
            { label: 'AI/ML Engineer', value: 'AI/ML Engineer' },
            { label: 'DevOps Engineer', value: 'DevOps Engineer' },
            { label: 'Other', value: 'Other' }
        ];
    }

    get hasActiveFilters() {
        return Boolean(this.searchKey) || this.selectedStatus !== 'All' || this.selectedRole !== 'All';
    }

    get filteredMembers() {
        let list = [...this.members];
        if (this.searchKey) {
            const q = this.searchKey;
            list = list.filter(m =>
                (m.developerName || '').toLowerCase().includes(q) ||
                (m.developerCode || '').toLowerCase().includes(q) ||
                (m.developerEmail || '').toLowerCase().includes(q) ||
                (m.teamName || '').toLowerCase().includes(q) ||
                (m.projectName || '').toLowerCase().includes(q) ||
                (m.memberName || '').toLowerCase().includes(q)
            );
        }
        if (this.selectedStatus !== 'All') list = list.filter(m => m.status === this.selectedStatus);
        if (this.selectedRole !== 'All') list = list.filter(m => m.role === this.selectedRole);
        return list;
    }

    get hasFilteredMembers() { return this.filteredMembers.length > 0; }

    handleSearch(e) { this.searchKey = (e.target.value || '').trim().toLowerCase(); }
    handleStatusChange(e) { this.selectedStatus = e.detail.value; }
    handleRoleChange(e) { this.selectedRole = e.detail.value; }
    handleQuickStatus(e) { this.selectedStatus = e.currentTarget.dataset.status; }
    clearFilters() { this.searchKey = ''; this.selectedStatus = 'All'; this.selectedRole = 'All'; }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredResult)
            .catch(err => { this.errorMessage = this.extractError(err); })
            .finally(() => { this.isLoading = false; });
    }

    askRemoveMember(e) {
        this.pendingRemoveId = e.currentTarget.dataset.id;
        this.pendingRemoveName = e.currentTarget.dataset.name;
        this.isConfirmOpen = true;
    }

    cancelRemove() { this.isConfirmOpen = false; this.pendingRemoveId = null; }
    stopProp(e) { e.stopPropagation(); }

    confirmRemove() {
        if (!this.pendingRemoveId) return;
        this.isConfirmOpen = false;
        this.isLoading = true;
        removeMember({ teamMemberId: this.pendingRemoveId })
            .then(() => {
                this.toast('Member Removed', 'Developer availability refreshed automatically.', 'success');
                return refreshApex(this.wiredResult);
            })
            .catch(err => this.toast('Remove Failed', this.extractError(err), 'error'))
            .finally(() => { this.pendingRemoveId = null; this.isLoading = false; });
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
            attributes: { objectApiName: 'Team_Member__c', actionName: 'list' }
        });
    }

    getBadge(status) {
        const map = {
            Active: 'sm-badge sm-badge-emerald',
            Invited: 'sm-badge sm-badge-blue',
            Removed: 'sm-badge sm-badge-rose'
        };
        return map[status] || 'sm-badge sm-badge-slate';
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
