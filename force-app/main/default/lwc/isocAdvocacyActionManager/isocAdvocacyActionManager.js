/* eslint-disable no-debugger */
import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';

import createAdvocacyAction from '@salesforce/apex/ISOC_MultiRecordCreatorController.createAdvocacyAction';
import getRecordName from '@salesforce/apex/ISOC_LookupController.getRecordName';
import createActors from '@salesforce/apex/ISOC_ActorMultiCreatorController.createActors';

import ADVOCACY_ACTION_OBJECT from '@salesforce/schema/ISOC_Advocacy_Action__c';
import ADVOCACY_TACTIC_FIELD from '@salesforce/schema/ISOC_Advocacy_Action__c.ISOC_Advocacy_Tactic__c';
import COUNTRY_FIELD from '@salesforce/schema/ISOC_Advocacy_Action__c.ISOC_Country__c';
import COURT_FIELD from '@salesforce/schema/ISOC_Advocacy_Action__c.ISOC_Court_Jurisdiction__c';

import ACTOR_OBJECT from '@salesforce/schema/ISOC_Actors__c';
import TYPE_FIELD from '@salesforce/schema/ISOC_Actors__c.ISOC_Type__c';
import ROLE_FIELD from '@salesforce/schema/ISOC_Actors__c.ISOC_Role__c';

import createTask from '@salesforce/apex/ISOC_MultiRecordCreatorController.createTask';
import createEvent from '@salesforce/apex/ISOC_MultiRecordCreatorController.createEvent';
import updateActivityWhatId from '@salesforce/apex/ISOC_MultiRecordCreatorController.updateActivityWhatId';

import TASK_OBJECT from '@salesforce/schema/Task';
import TASK_STATUS_FIELD from '@salesforce/schema/Task.Status';
import TASK_PRIORITY_FIELD from '@salesforce/schema/Task.Priority';

const MASTER_RECORD_TYPE_ID = '012000000000000AAA';

export default class IsocAdvocacyActionManager extends NavigationMixin(LightningElement) {

    @track commonData = {
        Name: '',
        ISOC_Advocacy_campaign__c: '',
        ISOC_Advocacy_Tactic__c: '',
        ISOC_Country__c: '',
        ISOC_Link_to_Document__c: '',
        ISOC_Target_Audience__c: '',
        ISOC_Duration__c: null,
        ISOC_Court_Jurisdiction__c: '',
        ISOC_Description__c: '',
        ISOC_Start_Date__c: null,
        ISOC_End_Date__c: null,
        ISOC_Author__c: '',
        ISOC_Author_Organization__c: '',
        ISOC_Task_Call__c: '',
        ISOC_Research__c: '',
        Published_Date__c: null,
        ISOC_Authored_or_Co_Authored__c: false,
        ISOC_Petition_Link__c: '',
        ISOC_Reporting_Media_Organization__c: '',
        ISOC_Publication_Date__c: null,
    };

    isSaving = false;
    @track tacticOptions = [];
    countryOptions = [];
    courtOptions = [];
    selectedTactic = '';
    @track eventContactPills = [];
    @track data = [];
    @track columns = [];
    @track isAccountLookupDisabled = false;
    @track isContactLookupDisabled = false;
    tempIdCounter = 0;
    selectedAccountId;
    selectedAccountName;
    selectedContactId;
    selectedContactName;
    @track typeOptions = [];
    @track roleOptions = [];
    @track selectedType = null;
    @track selectedRole = null;

    @track isChoiceModalOpen = false;
    @track isLogCallModalOpen = false;
    @track isEventModalOpen = false;

    @track logCallTask = this.getDefaultLogCall();
    @track newEvent = this.getDefaultEvent();

    @track taskStatusOptions = [];
    @track taskPriorityOptions = [];
    selectedActivityType = null; // 'Task' or 'Event'
    parentObjectApiName = 'ISOC_Advocacy_Action__c';
    parentFieldMapping = {
        'ISOC_Advocacy_Action__c': { fieldApiName: 'ISOC_Advocacy_Action__c', label: 'Advocacy Action' }
    };

    @wire(getRecordName, { recordId: '$recordId' })
    wiredCampaign({ error, data }) {
        if (data && this.recordId) {
            this.commonData.ISOC_Advocacy_campaign__c = this.recordId;
            setTimeout(() => {
                const campaignLookup = this.template.querySelector('c-isoc-custom-lookup[data-id="campaign-lookup"]');

                if (campaignLookup) {
                    campaignLookup.setDefaultValue(this.recordId, data);
                }
            }, 0);
        } else if (error && this.recordId) {
            this.showToast('Error', 'Could not load campaign details.', 'error');
            console.error(error);
        }
    }

    @wire(CurrentPageReference)
    currentPageReference;
    get recordId() {
        return this.currentPageReference?.state?.c__recordId;
    }

    @wire(getObjectInfo, { objectApiName: ADVOCACY_ACTION_OBJECT }) objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: ADVOCACY_TACTIC_FIELD })
    wiredTacticPicklist({ error, data }) {
        if (data) { this.tacticOptions = data.values; }
        else if (error) { console.error('Error loading tactic picklist', error); }
    }
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: COUNTRY_FIELD })
    wiredCountryPicklist({ error, data }) {
        if (data) { this.countryOptions = data.values; }
        else if (error) { console.error('Error loading country picklist', error); }
    }
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: COURT_FIELD })
    wiredCourtPicklist({ error, data }) {
        if (data) { this.courtOptions = data.values; }
        else if (error) { console.error('Error loading court picklist', error); }
    }

    @wire(getObjectInfo, { objectApiName: ACTOR_OBJECT }) actorObjectInfo;
    @wire(getPicklistValues, { recordTypeId: '$actorObjectInfo.data.defaultRecordTypeId', fieldApiName: TYPE_FIELD })
    wiredTypeOptions({ error, data }) {
        if (data) { this.typeOptions = data.values; }
        else if (error) { console.error('Error loading actor type picklist', error); }
    }
    @wire(getPicklistValues, { recordTypeId: '$actorObjectInfo.data.defaultRecordTypeId', fieldApiName: ROLE_FIELD })
    wiredRoleOptions({ error, data }) {
        if (data) { this.roleOptions = data.values; }
        else if (error) { console.error('Error loading actor role picklist', error); }
    }

    @wire(getObjectInfo, { objectApiName: TASK_OBJECT }) taskObjectInfo;

    get safeTaskRecordTypeId() {
        return this.taskObjectInfo?.data?.defaultRecordTypeId || MASTER_RECORD_TYPE_ID;
    }

    @wire(getPicklistValues, { recordTypeId: '$safeTaskRecordTypeId', fieldApiName: TASK_STATUS_FIELD })
    wiredTaskStatus({ error, data }) {
        if (data) {
            this.taskStatusOptions = data.values;
        } else if (error) {
            console.error('Error loading task status picklist', error);
        }
    }
    @wire(getPicklistValues, { recordTypeId: '$safeTaskRecordTypeId', fieldApiName: TASK_PRIORITY_FIELD })
    wiredTaskPriority({ error, data }) {
        if (data) {
            this.taskPriorityOptions = data.values;
        } else if (error) {
            console.error('Error loading task priority picklist', error);
        }
    }


    connectedCallback() {
        this.buildColumns();
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(event);
    }

    handleActivitySelected(event) {
        const { recordId, objectApiName } = event.detail;
        this.commonData.ISOC_Task_Call__c = recordId;
        this.selectedActivityType = objectApiName; // 'Task' or 'Event'
    }

    handleCommonFieldChange(event) {
        debugger;
        if (event.detail && typeof event.detail.recordId !== 'undefined') {
            const lookupId = event.target.dataset.id;
            const recordId = event.detail.recordId;

            if (lookupId === 'campaign-lookup') {
                this.commonData.ISOC_Advocacy_campaign__c = recordId;
            } else if (lookupId === 'ISOC_Research__c') {
                this.commonData.ISOC_Research__c = recordId;
            } else if (lookupId === 'author-contact-lookup') {
                this.commonData.ISOC_Author__c = recordId;
            } else if (lookupId === 'author-org-lookup') {
                this.commonData.ISOC_Author_Organization__c = recordId;
            } else if (lookupId === 'reporting-media-org-lookup') {
                this.commonData.ISOC_Reporting_Media_Organization__c = recordId;
            }

        } else {
            const fieldName = event.target.name;
            const value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;

            if (fieldName === 'ISOC_Advocacy_Tactic__c') {
                this.resetDependentFields();
                this.commonData[fieldName] = value;
                this.selectedTactic = value;
            } else if (this.commonData.hasOwnProperty(fieldName)) {
                this.commonData[fieldName] = value;
            }
        }
    }

    validateCommonInputs() {
        const container = this.template.querySelector('lightning-card[data-id="common-info-card"]');
        if (!container) {
            console.error('Validation container not found: data-id="common-info-card"');
            return false;
        }

        const allValid = [...container.querySelectorAll('lightning-input, c-isoc-custom-lookup, c-isoc-joint-activity-lookup, lightning-combobox, lightning-textarea')]
            .reduce((validSoFar, inputCmp) => {
                if (inputCmp.offsetParent === null) {
                    return validSoFar;
                }
                if (typeof inputCmp.checkValidity === 'function') {
                    if (!inputCmp.checkValidity()) {
                        if (typeof inputCmp.reportValidity === 'function') {
                            inputCmp.reportValidity();
                        }
                        return false;
                    }
                }
                return validSoFar;
            }, true);

        if (!allValid) {
            this.showToast('Validation Error', 'Please fill in all required common fields.', 'error');
            return false;
        }
        return true;
    }

    get hasEventContacts() { return this.eventContactPills.length > 0; }
    get isAddDisabled() { return !(this.selectedAccountId || this.selectedContactId); }
    get hasData() { return this.data.length > 0; }

    buildColumns() {
        let baseColumns = [
            { label: 'Actor Name', fieldName: 'Name', type: 'text' },
            { label: 'Account', fieldName: 'accountLink', type: 'url', typeAttributes: { label: { fieldName: 'accountName' }, target: '_blank' } },
            { label: 'Contact', fieldName: 'contactLink', type: 'url', typeAttributes: { label: { fieldName: 'contactName' }, target: '_blank' } },
            {
                label: 'What action did they take?', fieldName: 'ISOC_Role__c', type: 'picklist', typeAttributes: {
                    placeholder: 'Select Action', options: { fieldName: 'rolePicklistOptions' }
                }
            }
        ];
        this.columns = baseColumns;
    }

    handleAccountSelected(event) {
        this.selectedAccountId = event.detail.recordId;
        this.selectedAccountName = event.detail.recordName;
        this.isContactLookupDisabled = !!this.selectedAccountId;
    }
    handleContactSelected(event) {
        this.selectedContactId = event.detail.recordId;
        this.selectedContactName = event.detail.recordName;
        this.isAccountLookupDisabled = !!this.selectedContactId;
    }
    handleTypeChange(event) { this.selectedType = event.detail.value; }
    handleRoleChange(event) { this.selectedRole = event.detail.value; }
    handleAddRow() {
        if (!this.selectedAccountId && !this.selectedContactId) return;
        const newRow = {
            tempId: this.tempIdCounter++,
            Name: this.selectedAccountName || this.selectedContactName,
            ISOC_Account__c: this.selectedAccountId,
            accountName: this.selectedAccountName,
            accountLink: this.selectedAccountId ? '/' + this.selectedAccountId : null,
            ISOC_Contact__c: this.selectedContactId,
            contactName: this.selectedContactName,
            contactLink: this.selectedContactId ? '/' + this.selectedContactId : null,
            ISOC_Type__c: this.selectedType,
            ISOC_Role__c: this.selectedRole,
            parentName: 'New Advocacy Action',
            parentLink: '',
            typePicklistOptions: this.typeOptions || [],
            rolePicklistOptions: this.roleOptions || [],
        };
        this.data = [newRow, ...this.data];
        this.clearSelection();
    }
    clearSelection() {
        this.template.querySelectorAll('c-isoc-custom-lookup').forEach(lookup => {
            if (lookup.uniqueKey === 'actorAccountLookup' || lookup.uniqueKey === 'actorContactLookup') {
                lookup.handleClearSelection();
            }
        });
        this.selectedAccountId = null;
        this.selectedAccountName = null;
        this.selectedContactId = null;
        this.selectedContactName = null;
        this.isAccountLookupDisabled = false;
        this.isContactLookupDisabled = false;
    }

    resetForm() {
        // Reset Common Information
        this.commonData = {
            Name: '',
            ISOC_Advocacy_campaign__c: '',
            ISOC_Advocacy_Tactic__c: '',
            ISOC_Country__c: '',
            ISOC_Link_to_Document__c: '',
            ISOC_Target_Audience__c: '',
            ISOC_Duration__c: null,
            ISOC_Court_Jurisdiction__c: '',
            ISOC_Description__c: '',
            ISOC_Start_Date__c: null,
            ISOC_End_Date__c: null,
            ISOC_Author__c: '',
            ISOC_Author_Organization__c: '',
            ISOC_Task_Call__c: '',
            ISOC_Research__c: '',
            Published_Date__c: null,
            ISOC_Authored_or_Co_Authored__c: false,
            ISOC_Petition_Link__c: '',
            ISOC_Reporting_Media_Organization__c: '',
            ISOC_Publication_Date__c: null,
        };
        this.selectedTactic = '';

        // Clear all lookups
        this.template.querySelectorAll('c-isoc-custom-lookup, c-isoc-joint-activity-lookup').forEach(lookup => {
            if (typeof lookup.handleClearSelection === 'function') {
                lookup.handleClearSelection();
            }
        });

        // Reset all input/combobox/textarea values in the DOM
        this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea').forEach(input => {
            input.value = input.type === 'checkbox' ? false : '';
        });

        // Reset Actor Details
        this.data = [];
        this.selectedRole = null;
        this.selectedType = null;
        this.selectedActivityType = null;
        this.clearSelection();
    }

    async handleSave() {
        this.isSaving = true;

        if (!this.validateCommonInputs()) {
            this.isSaving = false;
            return;
        }

        const advocacyAction = { ...this.commonData, sobjectType: 'ISOC_Advocacy_Action__c' };
        let newActionId;
        try {
            newActionId = await createAdvocacyAction({ action: advocacyAction });
        } catch (error) {
            this.showToast('Error Creating Action', error.body ? error.body.message : error.message, 'error');
            this.isSaving = false;
            return;
        }
        if (newActionId) {
            if (this.hasData) {
                const parentField = this.parentFieldMapping[this.parentObjectApiName]?.fieldApiName;
                const actorsToCreate = this.data.map(row => {
                    const actorRecord = {
                        sobjectType: 'ISOC_Actors__c',
                        Name: row.Name,
                        ISOC_Account__c: row.ISOC_Account__c,
                        ISOC_Contact__c: row.ISOC_Contact__c,
                        ISOC_Type__c: row.ISOC_Type__c,
                        ISOC_Role__c: row.ISOC_Role__c
                    };
                    actorRecord[parentField] = newActionId;
                    return actorRecord;
                });
                try {
                    await createActors({ actorsToCreate });
                } catch (childError) {
                    this.showToast('Error Creating Actors', childError.body ? childError.body.message : childError.message, 'error');
                    this.isSaving = false;
                    return;
                }
            }
            // Link Task/Event back to the new Advocacy Action
            console.log('this.commonData.ISOC_Task_Call__c'+this.commonData.ISOC_Task_Call__c);
            console.log('this.selectedActivityType'+this.selectedActivityType);
            if (this.commonData.ISOC_Task_Call__c && this.selectedActivityType) {
                try {
                    await updateActivityWhatId({
                        activityId: this.commonData.ISOC_Task_Call__c,
                        whatId: newActionId,
                        activityType: this.selectedActivityType
                    });
                } catch (activityError) {
                    console.warn('Could not link activity to Advocacy Action:', activityError);
                }
            }
            this.showToast('Success', 'Records created successfully!', 'success');
            this.resetForm();
            const pageReference = {
                type: 'standard__recordPage',
                attributes: {
                    recordId: newActionId,
                    objectApiName: 'ISOC_Advocacy_Action__c',
                    actionName: 'view'
                }
            };
            this[NavigationMixin.Navigate](pageReference);
            this.isSaving = false;
        }
    }

    handleCancel() {
        this.resetForm();
        if (this.recordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.recordId,
                    objectApiName: 'ISOC_Advocacy_Campaign__c',
                    actionName: 'view'
                }
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage',
                attributes: {
                    objectApiName: 'ISOC_Advocacy_Action__c',
                    actionName: 'list'
                },
                state: {
                    filterName: 'Recent'
                }
            });
        }
    }

    get showDescription() {
        const tactics = ['Lobbying', 'Direct Advocacy', 'Court Advocacy', 'Open Letters', 'Blog', 'Media', 'Consultation', 'Internet Impact Briefs', 'Grassroots Advocacy and Petitions', 'Ally Engagement and Coordination', 'Use ISOC Research'];
        return tactics.includes(this.selectedTactic);
    }
    get showTargetAudience() {
        return false;
    }
    // get showDuration() {
    //     const tactics = ['Lobbying'];
    //     return tactics.includes(this.selectedTactic);
    // }
    get showLobbyingId() {
        const tactics = ['Lobbying'];
        return tactics.includes(this.selectedTactic);
    }
    get showCountry() {
        const tactics = ['Blog', 'Media', 'Consultation'];
        return tactics.includes(this.selectedTactic);
    }
    get showStartEndDates() {
        const tactics = ['Consultation', 'Use ISOC Research'];
        return tactics.includes(this.selectedTactic);
    }
    get showLinkToDocument() {
        const tactics = ['Court Advocacy', 'Open Letters', 'Blog', 'Media', 'Consultation', 'Internet Impact Briefs'];
        return tactics.includes(this.selectedTactic);
    }
    get showAuthorFields() {
        const tactics = ['Open Letters', 'Consultation'];
        return tactics.includes(this.selectedTactic);
    }
    get showCourtLevel() {
        const tactics = ['Court Advocacy'];
        return tactics.includes(this.selectedTactic);
    }
    get showTaskCall() {
        const tactics = ['Lobbying', 'Direct Advocacy', 'Use ISOC Research', 'Grassroots Advocacy and Petitions', 'Ally Engagement and Coordination'];
        return tactics.includes(this.selectedTactic);
    }
    get showReference() {
        const tactics = ['Lobbying', 'Direct Advocacy', 'Court Advocacy', 'Open Letters', 'Blog', 'Media', 'Consultation', 'Internet Impact Briefs', 'Grassroots Advocacy and Petitions', 'Ally Engagement and Coordination', 'Use ISOC Research'];
        return tactics.includes(this.selectedTactic);
    }

    get showPublishedDate() {
        const tactics = ['Court Advocacy','Open Letters'];
        return tactics.includes(this.selectedTactic);
    }

    get isPublishedDateRequired() {
        const tactics = ['Court Advocacy','Open Letters'];
        return tactics.includes(this.selectedTactic);
    }

    get showPublicationDate() {
        const tactics = ['Grassroots Advocacy and Petitions', 'Blog', 'Media', 'Internet Impact Briefs'];
        return tactics.includes(this.selectedTactic);
    }

    get isPublicationDateRequired() {
        const tactics = [ 'Blog', 'Media', 'Internet Impact Briefs'];
        return tactics.includes(this.selectedTactic);
    }

    get isDescriptionRequired() {
        const tactics = ['Open Letters', 'Direct Advocacy', 'Grassroots Advocacy and Petitions', 'Court Advocacy', 'Ally Engagement and Coordination', 'Blog', 'Media', 'Internet Impact Briefs'];
        return tactics.includes(this.selectedTactic);
    }

    get isLinkToDocumentRequired() {
        const tactics = ['Blog'];
        return tactics.includes(this.selectedTactic);
    }

    get showAuthoredCo_Authored_CheckBox() {
        const tactics = ['Open Letters', 'Court Advocacy', 'Blog', 'Internet Impact Briefs'];
        return tactics.includes(this.selectedTactic);
    }

    get showPetitionLink() {
        const tactics = ['Grassroots Advocacy and Petitions'];
        return tactics.includes(this.selectedTactic);
    }

    get showReportingMediaOrg() {
        const tactics = ['Media'];
        return tactics.includes(this.selectedTactic);
    }

    handleShowChoiceModal() {
        this.isChoiceModalOpen = true;
    }

    handleCloseChoiceModal() {
        this.isChoiceModalOpen = false;
    }

    handleChooseLogCall() {
        this.isChoiceModalOpen = false;
        this.isLogCallModalOpen = true;
        this.logCallTask = this.getDefaultLogCall();
    }

    handleChooseNewEvent() {
        this.isChoiceModalOpen = false;
        this.isEventModalOpen = true;
        this.newEvent = this.getDefaultEvent();
    }

    getDefaultLogCall() {
        const today = new Date().toISOString().slice(0, 10);
        return {
            Subject: '',
            ActivityDate: today,
            Status: 'Completed',
            Priority: 'Normal',
            Description: '',
            TaskSubtype: 'Call'
        };
    }

    handleCloseLogCallModal() {
        this.isLogCallModalOpen = false;
        this.logCallTask = this.getDefaultLogCall();
    }

    handleLogCallFieldChange(event) {
        const { name, value } = event.target;
        this.logCallTask[name] = value;
    }

    async handleSaveLogCall() {
        const modalContent = this.template.querySelector('div[data-id="logcall-content"]');

        if (!modalContent) {
            this.showToast('Error', 'Could not find modal for validation.', 'error');
            console.error('Could not find modal content for validation: data-id="logcall-content"');
            return;
        }

        const allValid = [...modalContent.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea')]
            .reduce((validSoFar, inputCmp) => {
                inputCmp.reportValidity();
                return validSoFar && inputCmp.checkValidity();
            }, true);

        if (!allValid) {
            this.showToast('Validation Error', 'Please fill in all required fields.', 'error');
            return;
        }

        const taskToSave = { ...this.logCallTask, sobjectType: 'Task' };

        try {
            const newTaskId = await createTask({ t: taskToSave });
            this.showToast('Success', 'Call logged successfully.', 'success');

            this.commonData.ISOC_Task_Call__c = newTaskId;
            this.selectedActivityType = 'Task';

            const jointLookup = this.template.querySelector('[data-id="main-activity-lookup"]');
            if (jointLookup) {
                jointLookup.setDefaultValue(newTaskId, this.logCallTask.Subject, 'Task');
            }

            this.handleCloseLogCallModal();
        } catch (error) {
            this.showToast('Error Logging Call', error.body ? error.body.message : error.message, 'error');
        }
    }

    getDefaultEvent() {
        const now = new Date();
        const startDateTime = now.toISOString();
        now.setHours(now.getHours() + 1); // Default 1 hour duration
        const endDateTime = now.toISOString();

        return {
            Subject: '',
            StartDateTime: startDateTime,
            EndDateTime: endDateTime,
            Description: '',
            WhatId: '',
            Work_Engagement__c: ''
        };
    }

    handleCloseEventModal() {
        this.isEventModalOpen = false;
        this.newEvent = this.getDefaultEvent();
        this.eventContactPills = [];
        const lookupIds = ['event-contact-lookup', 'event-account-lookup', 'event-work-engagement-lookup'];
        lookupIds.forEach(id => {
            const cmp = this.template.querySelector(`c-isoc-custom-lookup[data-id="${id}"]`);
            if (cmp) {
                cmp.handleClearSelection();
            }
        });
    }
    handleEventFieldChange(event) {
        const { name, value } = event.target;
        this.newEvent[name] = value;
    }

    async handleSaveEvent() {
        const modalContent = this.template.querySelector('div[data-id="event-content"]');
        if (!modalContent) {
            this.showToast('Error', 'Could not find modal for validation.', 'error');
            console.error('Could not find modal content for validation: data-id="event-content"');
            return;
        }
        const allValid = [...modalContent.querySelectorAll('lightning-input, lightning-textarea')]
            .reduce((validSoFar, inputCmp) => {
                inputCmp.reportValidity();
                return validSoFar && inputCmp.checkValidity();
            }, true);

        if (!allValid) {
            this.showToast('Validation Error', 'Please fill in all required fields.', 'error');
            return;
        }

        const eventToSave = { ...this.newEvent, sobjectType: 'Event' };
        const contactIds = this.eventContactPills.map(pill => pill.name);

        try {
            const newEventId = await createEvent({ e: eventToSave, contactIds: contactIds });
            this.showToast('Success', 'Event created successfully.', 'success');
            this.commonData.ISOC_Task_Call__c = newEventId;
            this.selectedActivityType = 'Event';
            const jointLookup = this.template.querySelector('[data-id="main-activity-lookup"]');
            if (jointLookup) {
                jointLookup.setDefaultValue(newEventId, this.newEvent.Subject, 'Event');
            }

            this.handleCloseEventModal();
        } catch (error) {
            this.showToast('Error Creating Event', error.body ? error.body.message : error.message, 'error');
        }
    }

    resetDependentFields() {
        this.commonData.ISOC_Country__c = '';
        this.commonData.ISOC_Link_to_Document__c = '';
        this.commonData.ISOC_Target_Audience__c = '';
        this.commonData.ISOC_Duration__c = null;
        this.commonData.ISOC_Court_Jurisdiction__c = '';
        this.commonData.ISOC_Description__c = '';
        this.commonData.ISOC_Start_Date__c = null;
        this.commonData.ISOC_End_Date__c = null;
        this.commonData.ISOC_Author__c = '';
        this.commonData.ISOC_Author_Organization__c = '';
        this.commonData.ISOC_Task_Call__c = '';
        this.commonData.ISOC_Research__c = '';
        this.commonData.Published_Date__c = null;
        this.commonData.ISOC_Authored_or_Co_Authored__c = false;
        this.commonData.ISOC_Petition_Link__c = '';
        this.commonData.ISOC_Reporting_Media_Organization__c = '';
        this.commonData.ISOC_Publication_Date__c = null;
        this.selectedActivityType = null;

        // Reset actors
        this.data = [];
        this.selectedRole = null;
        this.selectedType = null;
        this.clearSelection();

        const lookupsToReset = [
            'mainActivity',
            'author-contact-lookup',
            'author-org-lookup',
            'researchLookup',
            'reportingMediaOrgLookup'
        ];

        this.template.querySelectorAll('c-isoc-custom-lookup, c-isoc-joint-activity-lookup').forEach(lookup => {

            if (lookupsToReset.includes(lookup.uniqueKey)) {
                if (typeof lookup.handleClearSelection === 'function') {
                    lookup.handleClearSelection();
                }
            }
        });

        const researchLookup = this.template.querySelector('c-isoc-custom-lookup[data-id="ISOC_Research__c"]');
        if (researchLookup && typeof researchLookup.handleClearSelection === 'function') {
            researchLookup.handleClearSelection();
        }
    }

    handleEventContactSelect(event) {
        const recordId = event.detail.recordId;
        const recordName = event.detail.recordName;

        if (!recordId) {
            return;
        }

        if (event.preventDefault) { event.preventDefault(); }
        if (event.stopPropagation) { event.stopPropagation(); }

        if (this.eventContactPills.find(pill => pill.name === recordId)) {
            this.showToast('Warning', 'Contact already selected', 'warning');
            // Clear input again just to be safe
            this.template.querySelector('c-isoc-custom-lookup[data-id="event-contact-lookup"]').handleClearSelection();
            return;
        }

        const newPill = {
            type: 'icon',
            label: recordName,
            name: recordId,
            iconName: 'standard:contact',
            alternativeText: 'Contact'
        };
        this.eventContactPills = [...this.eventContactPills, newPill];

        setTimeout(() => {
            const lookup = this.template.querySelector('c-isoc-custom-lookup[data-id="event-contact-lookup"]');
            if (lookup) {
                lookup.handleClearSelection();
            }
        }, 50);
    }

    handleEventContactRemove(event) {
        const name = event.detail.item.name;
        this.eventContactPills = this.eventContactPills.filter(pill => pill.name !== name);
    }

    handleCloseEventModal() {
        this.isEventModalOpen = false;
        this.newEvent = this.getDefaultEvent();
        this.eventContactPills = [];
    }

    handleEventWhatIdSelect(event) {
        const recordId = event.detail.recordId;
        this.newEvent.WhatId = recordId;
    }

    handleWorkEngagementSelect(event) {
        const recordId = event.detail.recordId;
        this.newEvent.ISOC_Work_Engagement__c = recordId;
    }
}