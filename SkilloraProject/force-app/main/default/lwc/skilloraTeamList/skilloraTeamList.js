import { LightningElement, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getAllTeams from '@salesforce/apex/SkilloraTeamController.getAllTeams';
import updateTeamStatus from '@salesforce/apex/SkilloraTeamController.updateTeamStatus';

export default class SkilloraTeamList extends NavigationMixin(LightningElement) {
    wiredResult;
    @track teams = [];
    searchKey = '';
    selectedStatus = 'All';
    isLoading = true;
    errorMessage = '';

    isModalOpen = false;
    activeTeam = {};

    @wire(getAllTeams)
    wiredTeams(result) {
        this.wiredResult = result;
        const { data, error } = result;
        this.isLoading = false;
        if (data) {
            this.teams = data.map(t => this.decorateTeam(t));
            if (this.isModalOpen && this.activeTeam.id) {
                const updated = this.teams.find(t => t.id === this.activeTeam.id);
                if (updated) {
                    this.activeTeam = updated;
                }
            }
            this.errorMessage = '';
        } else if (error) {
            this.errorMessage = this.extractError(error);
            this.teams = [];
        }
    }

    decorateTeam(t) {
        const cap = t.capacity != null && t.capacity > 0 ? Number(t.capacity) : 0;
        const activeCount = t.activeMemberCount != null ? Number(t.activeMemberCount) : 0;
        const fillPercent = cap > 0 ? Math.min(100, Math.round((activeCount / cap) * 100)) : 0;
        const members = (t.members || []).map(m => ({
            ...m,
            developerCodeDisplay: m.developerCode || '—',
            developerEmailDisplay: m.developerEmail || '—',
            role: m.role || '—',
            scoreDisplay: m.matchScore != null ? `${Number(m.matchScore).toFixed(0)}%` : '—',
            joinDateDisplay: m.joinDate || '—',
            statusClass: this.getMemberBadge(m.status)
        }));
        return {
            ...t,
            projectNameDisplay: t.projectName || 'Unlinked Project',
            projectStatusDisplay: t.projectStatus || '—',
            teamLeadDisplay: t.teamLeadName || 'Unassigned',
            formationDateDisplay: t.formationDate || '—',
            capacityDisplay: cap > 0 ? cap : '—',
            activeMemberCount: activeCount,
            memberCount: members.length,
            fillPercent,
            fillStyle: `width: ${Math.max(4, fillPercent)}%;`,
            fillBarClass: fillPercent >= 100 ? 'st-fill st-fill-emerald' : 'st-fill st-fill-gradient',
            statusClass: this.getTeamBadge(t.status),
            hasMembers: members.length > 0,
            previewMembers: members.slice(0, 4),
            members
        };
    }

    get totalTeams() { return this.teams.length; }
    get activeTeams() { return this.teams.filter(t => t.status === 'Active').length; }
    get formingTeams() { return this.teams.filter(t => t.status === 'Forming').length; }
    get completedTeams() { return this.teams.filter(t => t.status === 'Completed').length; }
    get totalActiveMembers() {
        return this.teams.reduce((sum, t) => sum + (t.activeMemberCount || 0), 0);
    }

    get statusOptions() {
        return [
            { label: 'All Statuses', value: 'All' },
            { label: 'Forming', value: 'Forming' },
            { label: 'Active', value: 'Active' },
            { label: 'Completed', value: 'Completed' },
            { label: 'Disbanded', value: 'Disbanded' }
        ];
    }

    get editStatusOptions() {
        return this.statusOptions.filter(o => o.value !== 'All');
    }

    get hasActiveFilters() {
        return Boolean(this.searchKey) || this.selectedStatus !== 'All';
    }

    get filteredTeams() {
        let list = [...this.teams];
        if (this.searchKey) {
            const q = this.searchKey;
            list = list.filter(t =>
                (t.name || '').toLowerCase().includes(q) ||
                (t.projectName || '').toLowerCase().includes(q) ||
                (t.teamLeadName || '').toLowerCase().includes(q) ||
                t.members.some(m => (m.developerName || '').toLowerCase().includes(q))
            );
        }
        if (this.selectedStatus !== 'All') {
            list = list.filter(t => t.status === this.selectedStatus);
        }
        return list;
    }

    get hasFilteredTeams() { return this.filteredTeams.length > 0; }

    handleSearch(e) { this.searchKey = (e.target.value || '').trim().toLowerCase(); }
    handleStatusChange(e) { this.selectedStatus = e.detail.value; }
    handleQuickStatus(e) { this.selectedStatus = e.currentTarget.dataset.status; }
    clearFilters() { this.searchKey = ''; this.selectedStatus = 'All'; }

    handleRefresh() {
        this.isLoading = true;
        refreshApex(this.wiredResult)
            .catch(err => { this.errorMessage = this.extractError(err); })
            .finally(() => { this.isLoading = false; });
    }

    openTeamModal(e) {
        const id = e.currentTarget.dataset.id;
        const found = this.teams.find(t => t.id === id);
        if (found) {
            this.activeTeam = found;
            this.isModalOpen = true;
        }
    }

    closeTeamModal() { this.isModalOpen = false; }
    stopProp(e) { e.stopPropagation(); }

    handleModalStatusChange(e) {
        const newStatus = e.detail.value;
        updateTeamStatus({ teamId: this.activeTeam.id, status: newStatus })
            .then(() => {
                this.toast('Team Updated', `Status changed to ${newStatus}.`, 'success');
                return refreshApex(this.wiredResult);
            })
            .catch(err => this.toast('Update Failed', this.extractError(err), 'error'));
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

    handleOpenTeamListStandard() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: { objectApiName: 'Team__c', actionName: 'list' }
        });
    }

    getTeamBadge(status) {
        const map = {
            Active: 'st-badge st-badge-emerald',
            Forming: 'st-badge st-badge-amber',
            Completed: 'st-badge st-badge-indigo',
            Disbanded: 'st-badge st-badge-rose'
        };
        return map[status] || 'st-badge st-badge-slate';
    }

    getMemberBadge(status) {
        const map = {
            Active: 'st-badge st-badge-emerald',
            Invited: 'st-badge st-badge-blue',
            Removed: 'st-badge st-badge-rose'
        };
        return map[status] || 'st-badge st-badge-slate';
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
