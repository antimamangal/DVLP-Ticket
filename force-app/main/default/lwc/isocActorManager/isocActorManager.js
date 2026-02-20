import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import ACTOR_OBJECT from '@salesforce/schema/ISOC_Actors__c';
import TYPE_FIELD from '@salesforce/schema/ISOC_Actors__c.ISOC_Type__c';
import ROLE_FIELD from '@salesforce/schema/ISOC_Actors__c.ISOC_Role__c';
import CAMPAIGN_ROLE_FIELD from '@salesforce/schema/ISOC_Actors__c.ISOC_Campaign_Role__c';
import createActors from '@salesforce/apex/ISOC_ActorMultiCreatorController.createActors';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import getObjectApiName from '@salesforce/apex/ISOC_ActorMultiCreatorController.getObjectApiName';

export default class IsocActorManager extends NavigationMixin(LightningElement) {
    @track data = [];
    @track columns = [];
    // draftValues = [];
    @track isAccountLookupDisabled = false;
    @track isContactLookupDisabled = false;
    isSaving = false;
    tempIdCounter = 0;

    selectedAccountId;
    selectedAccountName;
    selectedContactId;
    selectedContactName;
    @track typeOptions = [];
    @track roleOptions = [];
    @track campaignRoleOptions = [];
    @track selectedType = null;
    @track selectedRole = null;
    @track selectedCampaignRole = null;
    objectApiName;
    error;

    parentFieldMapping = {

        'ISOC_Advocacy_Action__c': {
            fieldApiName: 'ISOC_Advocacy_Action__c',
            label: 'Advocacy Action'
        },
        'ISOC_Advocacy_Campaign__c': {
            fieldApiName: 'ISOC_Advocacy_Campaign__c',
            label: 'Advocacy Campaign'
        },
        'ISOC_Awards__c': {
            fieldApiName: 'ISOC_Awards__c',
            label: 'Awards'
        },

        'Community_Centered_Connectivity__c': {
            fieldApiName: 'ISOC_Community_Centered_Connectivity__c',
            label: 'Community Centered Connectivity Solution'
        },
        'Event': {
            fieldApiName: 'ISOC_Event__c',
            label: 'Event'
        },
        'ISOC_Event_Report__c': {
            fieldApiName: 'ISOC_Event_Report__c',
            label: 'Event Report'
        },
        'ISOC_Fellowship_Program__c': {
            fieldApiName: 'ISOC_Fellowship_Program__c',
            label: 'Fellowship Program'
        },
        'ISOC_IXP__c': {
            fieldApiName: 'ISOC_Internet_Exchange_Point__c',
            label: 'Internet Exchange Point'
        },
        'ISOC_Paper_Submission__c': {
            fieldApiName: 'ISOC_Paper_Submission__c',
            label: 'Paper Submission'
        },
        'Partner_Engagement__c': {
            fieldApiName: 'ISOC_Partner_Engagement__c',
            label: 'Partner Engagement'
        },
        'ISOC_Reference__c': {
            fieldApiName: 'ISOC_Reference__c',
            label: 'Reference'
        },
        'ISOC_Sustainable_Technical_Community__c': {
            fieldApiName: 'ISOC_Sustainable_Technical_Community_STC__c',
            label: 'Sustainable Technical Community (STC)'
        },
        'ISOC_Training__c': {
            fieldApiName: 'ISOC_Training__c',
            label: 'Training'
        },
        'ISOC_Work_Engagement__c': {
            fieldApiName: 'ISOC_Work_Engagement__c',
            label: 'Work Engagement'
        },
        'ISOC_Research__c': {
            fieldApiName: 'ISOC_Research__c',
            label: 'Research'
        },
        'ISOC_Outgoing_Grants__c': {
            fieldApiName: 'ISOC_Outgoing_Grant__c',
            label: 'Outgoing Grant'
        }
    };

    @wire(CurrentPageReference)
    currentPageReference;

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

    @wire(getPicklistValues, { recordTypeId: '$actorObjectInfo.data.defaultRecordTypeId', fieldApiName: CAMPAIGN_ROLE_FIELD })
    wiredCampaignRoleOptions({ error, data }) {
        if (data) { this.campaignRoleOptions = data.values; }
        else if (error) { console.error('Error loading campaign role picklist', error); }
    }

    get recordId() {
        return this.currentPageReference?.state?.c__sourceId;
    }

    @wire(getObjectApiName, { recordId: '$recordId' })
    wiredApiName({ error, data }) {
        if (data) {
            this.objectApiName = data;
            this.error = undefined;
            console.log('Object API Name:', this.objectApiName);
            this.buildColumns();
        } else if (error) {
            this.error = error;
            this.objectApiName = undefined;
            console.error('Error fetching Object API Name:', error);
        }
    }

    get isAddDisabled() { return !(this.selectedAccountId || this.selectedContactId); }
    get hasData() { return this.data.length > 0; }
    get isSaveDisabled() { return this.isSaving || !this.hasData; }
    get saveButtonLabel() { return this.isSaving ? 'Saving...' : `Create ${this.data.length} Actor(s)`; }
    get isAdvocacyCampaign() { return this.objectApiName === 'ISOC_Advocacy_Campaign__c'; }

    connectedCallback() {
        this.buildColumns();
    }

    buildColumns() {
        const roleColumn = this.isAdvocacyCampaign
            ? { label: 'Role', fieldName: 'ISOC_Campaign_Role__c', type: 'text' }
            : { label: 'What action did they take?', fieldName: 'ISOC_Role__c', type: 'text' };

        this.columns = [
            { label: 'Actor Name', fieldName: 'Name', type: 'text' },
            { label: 'Account', fieldName: 'accountLink', type: 'url', typeAttributes: { label: { fieldName: 'accountName' }, target: '_blank' } },
            { label: 'Contact', fieldName: 'contactLink', type: 'url', typeAttributes: { label: { fieldName: 'contactName' }, target: '_blank' } },
            roleColumn
        ];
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

    handleTypeChange(event) {
        this.selectedType = event.detail.value;
    }

    handleRoleChange(event) {
        this.selectedRole = event.detail.value;
    }

    handleCampaignRoleChange(event) {
        this.selectedCampaignRole = event.detail.value;
    }

    handleAddRow() {
        if (!this.selectedAccountId && !this.selectedContactId) return;
        const parentInfo = this.parentFieldMapping[this.objectApiName];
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
            ISOC_Campaign_Role__c: this.selectedCampaignRole,
            parentName: parentInfo ? 'Linked Record' : '',
            parentLink: parentInfo ? '/' + this.recordId : '',
            typePicklistOptions: this.typeOptions?.data?.values || [],
            rolePicklistOptions: this.roleOptions?.data?.values || [],
        };
        this.data = [newRow, ...this.data];
        this.clearSelection();
    }

    clearSelection() {
        this.template.querySelectorAll('c-isoc-custom-lookup').forEach(lookup => {
            lookup.handleClearSelection();
        });
        this.selectedAccountId = null;
        this.selectedAccountName = null;
        this.selectedContactId = null;
        this.selectedContactName = null;
        this.isAccountLookupDisabled = false;
        this.isContactLookupDisabled = false;
    }

    async handleSave() {
        this.isSaving = true;
        const parentField = this.parentFieldMapping[this.objectApiName]?.fieldApiName;

        const actorsToCreate = this.data.map(row => {
            const actorRecord = {
                sobjectType: 'ISOC_Actors__c',
                Name: row.Name,
                ISOC_Account__c: row.ISOC_Account__c,
                ISOC_Contact__c: row.ISOC_Contact__c,
                ISOC_Type__c: row.ISOC_Type__c,
                ISOC_Role__c: row.ISOC_Role__c,
                ISOC_Campaign_Role__c: row.ISOC_Campaign_Role__c
            };
            if (parentField) {
                actorRecord[parentField] = this.recordId;
            }
            return actorRecord;
        });

        try {
            const count = await createActors({ actorsToCreate });
            this.resetAllFields();
            window.location.href = '/' + this.recordId;

        } catch (error) {
            const errorMessage = error.body?.message || error.message || 'An unknown error occurred.';
            this.showToast('Error Creating Actors', errorMessage, 'error');
        } finally {
            this.isSaving = false;
        }
    }

    handleCancel() {
        this.resetAllFields();
        const pageReference = {
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: this.objectApiName,
                actionName: 'view'
            }
        };

        this[NavigationMixin.Navigate](pageReference);
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }

    resetAllFields() {
        this.clearSelection();
        this.data = [];
        this.selectedRole = null;
        this.selectedCampaignRole = null;
        this.selectedType = null;
        this.tempIdCounter = 0;
    }
}
