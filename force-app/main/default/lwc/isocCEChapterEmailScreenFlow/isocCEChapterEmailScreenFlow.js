import { LightningElement, track, wire, api } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import getChapterLeaderInfo from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getChapterLeaderInfo';
import fetchCommunityGroupMembers from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.fetchCommunityGroupMembers';
import fetchApplicants from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.fetchApplicants';
import sendEmail from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.sendEmail';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import checkAndDeleteLargeFiles from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.checkAndDeleteLargeFiles';
import getEmailTemplate from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getEmailTemplate';
import getRenderedEmailPreview from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getRenderedEmailPreview'; // UAT: Email preview
const MAX_SIZE = 5 * 1024 * 1024; // 5MB
const MAX_INLINE_IMAGES_SIZE = 4 * 1024 * 1024; // 4MB for inline images only
const MAX_TOTAL_EMAIL_SIZE = 19 * 1024 * 1024; // 19MB for total email (images + attachments)
import deleteContentDocument from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.deleteContentDocument';
import uploadChunk from '@salesforce/apex/ISOC_CECloudStorageController.uploadChunk';
import initUpload from '@salesforce/apex/ISOC_CECloudStorageController.initUpload';
import fetchFilteredMembersCount from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.fetchFilteredMembersCount';
import fetchFilteredApplicantsCount from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.fetchFilteredApplicantsCount';
import saveRecipientList from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.saveRecipientList';
import saveCompleteRecipientList from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.saveCompleteRecipientList';
import getSavedRecipientLists from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getSavedRecipientLists';
import getRecipientListMembers from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getRecipientListMembers';
import getRecipientListMemberDetails from '@salesforce/apex/ISOC_CEOutreachEmailBatchHandler.getRecipientListMemberDetails';
import { refreshApex } from '@salesforce/apex';



const PAGE_SIZE = 25; // Number of records per page

export default class IsocCEChapterEmailScreenFlow extends LightningElement {
    //@track recordId;
    //@track recordId;
    @api emailBatchId = null;
    @track isFirstScreen = true;
    @track isSecondScreen = false;
    @track isThirdScreen = false;
    @track oneDriveFolderId;
    @track activeSections = []; // UAT: Empty array = accordion collapsed by default
    @track isRTL = false;
    @track fromEmail = '';
    @track fromName = '';
    @track replyTo = '';
    @track subject = '';
    @track htmlBody = '';
    @track emailType = 'Transactional';
    @track isScheduled;
    @track scheduledDate = '';
    @track scheduledTime = '';
    @track deliveryOption = 'now'; // Default to "Now"
    @track isPreview = false;
    @track showPreviewModal = false; // UAT: Email preview modal
    @track renderedPreview = ''; // UAT: Rendered email HTML with header/footer
    @track contacts = [];
    @track members = [];
    @track showSearch = false;
    @track isAllRecepientSelected = true;
    @track fileDetails = [];
    @track fileDetailsSource = 'sf';
    // @track columns = [
    //     { label: 'Name', fieldName: 'name' },
    //     { label: 'Email', fieldName: 'email' },
    //     { label: 'Role', fieldName: 'role' },
    //     { label: 'Grace Period', fieldName: 'gracePeriod' },
    //     { label: 'Term End Date', fieldName: 'termDate' }
    // ];
    @track status = 'Processed';
    @track selectedRows = [];
    @track unselectedRows = [];
    @track currentPage = 1;
    @track totalPages = 0;
    @track totalRecords = 0;
    @track chapterLeaderMap;
    @track isModalOpen = false;
    @track chapterGroupName;
    @track communityGroupId;
    @track formattedTitle;
    @track recipientSelection = 'all';
    @track isCompleteListClicked = false;
    @track roleFilter = 'all';
    @track activeTab = '';
    @track uploadedFiles = [];
    @track audienceSelected = 'members';
    @track totalMemberRecords;
    @track totalActiveMemberCount;
    @track totalApplicantRecords;
    @track totalRecepientRecords = 0;
    @track totalOptOutMembers = 0;
    @track searchTerm;
    @track documentIds = [];
    @track attachmentIds = [];
    @track hasUnsavedChanges;
    @track isFileUploadModal;
    @track currentEmailSizeMB = 0;
    @track inlineImagesSizeMB = 0;
    @track attachmentsSizeMB = 0;
    @track showSpinner = false;
    @track isLoadingContacts = false;
    @track isEditorDisabled = false;
    @track currentAction = '';

    // Recipient List Variables
    @track isSaveListModalOpen = false;
    @track newListName = '';
    @track newListDescription = '';
    @track savedListOptions = [];
    @track selectedListId = '';
    @track isLoadingPreview = false;
    @track isRecipientModalOpen = false;
    backupSelectedRows = [];
    backupUnselectedRows = [];
    backupRecipientSelection = 'all';
    backupIsCompleteListClicked = false;

    // Recipient List Variables
    @track isSaveListModalOpen = false;
    @track newListName = '';
    @track savedListOptions = [];
    @track selectedListId = '';
    wiredSavedListsResult;




    @wire(getSavedRecipientLists, { communityGroupId: '$communityGroupId' })
    wiredSavedLists(result) {
        this.wiredSavedListsResult = result;
        if (result.data) {
            this.savedListOptions = result.data.map(list => ({
                label: list.Name + ' (' + new Date(list.CreatedDate).toLocaleDateString() + ')',
                value: list.Id
            }));
        } else if (result.error) {
            console.error('Error fetching saved lists:', result.error);
        }
    }

    get disableSaveListButton() {
        // Disable if "Complete List" is selected OR no specific rows selected (logic depends on how we define "selection" for saving)
        // If "Complete List" (all), we might want to save ALL. 
        // But usually lists are subsets. 
        // Let's assume we save whatever is currently "targeted".
        // If recipientSelection is 'all', we save all (minus unselected).
        // If 'selected', we save selected.
        return false;
    }

    get isLoadListDisabled() {
        return !this.savedListOptions || this.savedListOptions.length === 0;
    }

    openSaveListModal() {
        this.isSaveListModalOpen = true;
    }

    closeSaveListModal() {
        this.isSaveListModalOpen = false;
        this.newListName = '';
        this.newListDescription = '';
    }

    handleNewListNameChange(event) {
        this.newListName = event.target.value;
    }

    handleNewListDescriptionChange(event) {
        this.newListDescription = event.target.value;
    }

    handleSaveList() {
        if (!this.newListName) {
            this.showToast('Error', 'List Name is required', 'error');
            return;
        }

        const isAllSelected = this.recipientSelection === 'all' || this.isCompleteListClicked;

        if (isAllSelected) {
            saveCompleteRecipientList({
                listName: this.newListName,
                description: this.newListDescription,
                communityGroupId: this.communityGroupId,
                chapterGroupName: this.chapterGroupName,
                emailType: this.emailType,
                unselectedMemberIds: this.unselectedRows || [],
                searchTerm: this.searchTerm || '',
                roleFilter: this.roleFilter
            })
                .then(() => {
                    this.showToast('Success', 'Recipient List saved successfully', 'success');
                    this.closeSaveListModal();
                    refreshApex(this.wiredSavedListsResult);
                })
                .catch(error => {
                    this.showToast('Error', 'Failed to save list: ' + (error.body ? error.body.message : error.message), 'error');
                });
        } else {
            let membersToSave = this.selectedRows;

            if (!membersToSave || membersToSave.length === 0) {
                this.showToast('Warning', 'No specific members selected to save. Please use "Manually Selected" mode to define a custom list.', 'warning');
                return;
            }

            saveRecipientList({
                listName: this.newListName,
                description: this.newListDescription,
                memberIds: membersToSave,
                communityGroupId: this.communityGroupId
            })
                .then(() => {
                    this.showToast('Success', 'Recipient List saved successfully', 'success');
                    this.closeSaveListModal();
                    refreshApex(this.wiredSavedListsResult);
                })
                .catch(error => {
                    this.showToast('Error', 'Failed to save list: ' + error.body.message, 'error');
                });
        }
    }



    // Load List Variables
    @track isLoadListModalOpen = false;
    @track previewContacts = null;
    @track previewColumns = [
        { label: 'Name', fieldName: 'name' },
        { label: 'Email', fieldName: 'email' },
        { label: 'Role', fieldName: 'role' }
    ];

    openLoadListModal() {
        this.isLoadListModalOpen = true;
        this.selectedListId = '';
        this.previewContacts = null;
    }

    closeLoadListModal() {
        this.isLoadListModalOpen = false;
        this.selectedListId = '';
        this.previewContacts = null;
    }

    get isLoadButtonDisabled() {
        return !this.selectedListId;
    }

    handleLoadListSelectionChange(event) {
        const listId = event.target.value;
        this.selectedListId = listId;

        if (listId) {
            this.isLoadingPreview = true;
            this.previewContacts = null;
            getRecipientListMemberDetails({ listId: listId })
                .then(members => {
                    this.previewContacts = members;
                })
                .catch(error => {
                    this.showToast('Error', 'Failed to load list preview: ' + error.body.message, 'error');
                    this.previewContacts = null;
                })
                .finally(() => {
                    this.isLoadingPreview = false;
                });
        } else {
            this.previewContacts = null;
        }
    }

    handleApplyLoadList() {
        if (!this.selectedListId) return;

        // Fetch IDs again or derive from previewContacts
        // Since previewContacts has the data, we can just map IDs
        if (this.previewContacts && this.previewContacts.length > 0) {

            // Map IDs from previewContacts. 
            // Note: PersonWrapper has 'id' property (lowercase) based on Apex class. 
            // Let's verify PersonWrapper structure or check Apex response.
            // In Apex: output is List<PersonWrapper>. Wrapper has @AuraEnabled public String id;
            // So it should be accessible as .id
            // Verify Id property casing
            console.log('Preview Contacts (First Item):', this.previewContacts && this.previewContacts.length > 0 ? JSON.stringify(this.previewContacts[0]) : 'Empty');
            const memberIds = this.previewContacts.map(c => c.Id);
            console.log('Mapped Member IDs:', JSON.stringify(memberIds));

            this.selectedRows = memberIds;
            this.recipientSelection = 'selected'; // Switch to manual selection mode
            this.isAllRecepientSelected = false;

            // Explicitly update the datatable component
            setTimeout(() => {
                const table = this.template.querySelector('[data-id="table"]');
                if (table) {
                    table.selectedRows = this.selectedRows;
                }
            }, 50);

            this.showToast('Success', 'List loaded with ' + memberIds.length + ' members.', 'success');
            this.closeLoadListModal();

        } else {
            this.showToast('Warning', 'Selected list has no members.', 'warning');
        }
    }

    // handleLoadList(event) { // Deprecated in favor of modal
    //     const listId = event.target.value;
    //     this.selectedListId = listId;
    //
    //     getRecipientListMembers({ listId: listId })
    //         .then(memberIds => {
    //             if (memberIds && memberIds.length > 0) {
    //                 this.selectedRows = memberIds;
    //                 this.recipientSelection = 'selected'; // Switch to manual selection mode
    //                 this.isAllRecepientSelected = false;
    //                 // We also need to update the datatable selection
    //                 // The datatable uses 'selected-rows' attribute bound to selectedRows
    //                 // We might need to refresh the table or ensure rows exist in 'contacts' if pagination is involved.
    //                 // If the loaded members are NOT in the current page, they are still 'selected' in logic but won't check boxes on other pages visually until navigated.
    //                 // But selectedRows preserves selection across pages in some implementations.
    //
    //                 this.showToast('Success', 'List loaded with ' + memberIds.length + ' members.', 'success');
    //             } else {
    //                 this.showToast('Info', 'The selected list is empty.', 'info');
    //             }
    //         })
    //         .catch(error => {
    //             this.showToast('Error', 'Failed to load list: ' + error.body.message, 'error');
    //         });
    // }

    emailTypeOptions = [
        { label: 'Promotional', value: 'Promotional' },
        { label: 'Transactional', value: 'Transactional' },
    ];


    deliveryOptions = [
        { label: 'Now', value: 'now' },
        { label: 'Scheduled', value: 'scheduled' },
    ];

    @track columns = [];
    @track sortedBy = 'name';
    @track sortDirection = 'asc';

    desktopColumns = [
        { label: 'Name', fieldName: 'name', sortable: true },
        { label: 'Email', fieldName: 'email', sortable: true },
        { label: 'Role', fieldName: 'role', sortable: true },
        { label: 'Start Date', fieldName: 'startDate', sortable: true },
        { label: 'Term End Date', fieldName: 'termDate', sortable: true }
    ];

    mobileColumns = [
        { label: 'Name', fieldName: 'name', fixedWidth: 130, sortable: true },
        { label: 'Email', fieldName: 'email', fixedWidth: 220, sortable: true },
        { label: 'Role', fieldName: 'role', fixedWidth: 100, sortable: true },
        { label: 'Start Date', fieldName: 'startDate', fixedWidth: 110, sortable: true },
        { label: 'Term End Date', fieldName: 'termDate', fixedWidth: 140, sortable: true }
    ];

    get messageDirection() {
        return this.isRTL ? 'rtl' : 'ltr';
    }

    get editorClass() {
        return this.isRTL ? 'rtl-editor' : 'ltr-editor';
    }

    // Toggle handler for the direction switch
    handleDirectionChange(event) {
        this.isRTL = event.target.checked;
        this.hasUnsavedChanges = true;
    }

    get recipientOptions() {
        return [
            { label: 'Complete List', value: 'all' },
            { label: 'Manually Selected', value: 'selected' }
        ];
    }

    get roleFilterOptions() {
        return [
            { label: 'All Members', value: 'all' },
            { label: 'Officers Only', value: 'officers' }
        ];
    }

    get showRoleFilter() {
        return this.audienceSelected === 'members';
    }

    // Row 2 column math (large desktop):
    // With filter (Members):    Select(2) + Filter(2) + Search(2) + Load(3) + Save(3) = 12
    // Without filter (Applicants): Select(3) + Search(3) + Load(3) + Save(3) = 12
    get selectRecipientsColSize() {
        return this.showRoleFilter ? 2 : 3;
    }

    get searchColSize() {
        return this.showRoleFilter ? 2 : 3;
    }

    get loadBtnColSize() {
        return this.showRoleFilter ? 3 : 3;
    }

    get audience() {
        if (this.emailType === 'Promotional') {
            return [
                { label: 'Members', value: 'members' }
            ];
        } else {
            return [
                { label: 'Members', value: 'members' },
                { label: 'Applicants', value: 'applicants' }
            ];
        }

    }

    connectedCallback() {
        if (FORM_FACTOR === 'Small') {
            this.columns = this.mobileColumns;
        } else {
            this.columns = this.desktopColumns;
        }
    }


    // ⚡ This method can be called by parent before closing modal
    @api checkUnsavedChanges() {
        return Promise.resolve({ shouldClose: this.hasUnsavedChanges });
    }


    get isAudienceMember() {
        let result = false;
        //console.log('this.audienceSelected: '+this.audienceSelected);
        if (this.audienceSelected === 'members' && this.emailType === 'Promotional') {
            result = true;
        }
        return result;
    }

    // tm addition 10.10.25 for audience = members and email type = transactional
    get isAudienceMemberTransactional() {
        let result = false;
        //console.log('this.audienceSelected: '+this.audienceSelected);
        if (this.audienceSelected === 'members' && this.emailType === 'Transactional') {
            result = true;
        }
        return result;
    }

    get totalRecordsForPromotional() {
        return this.totalRecords - this.totalOptOutMembers;
    }

    get isOptOutExist() {
        let result = false;

        if (this.audienceSelected === 'members' && this.recipientSelection === 'all' && this.totalOptOutMembers > 0) {
            result = true;
        }
        return result;
    }

    get calculateTotalRecipientCount() {
        let count = 0
        let totalCount = 0;

        if (this.audienceSelected === 'members') {
            if (this.emailType === 'Promotional') {
                totalCount = this.totalRecords - this.totalOptOutMembers;
            } else {
                totalCount = this.totalRecords;
            }
        } else {
            totalCount = this.totalApplicantRecords;
        }

        if (this.recipientSelection === 'all') {
            //const totalCount = (this.audienceSelected === 'members')?this.totalRecords : this.totalApplicantRecords;            
            count = totalCount - this.unselectedRows.length;
        } else {
            if (this.unselectedRows && this.unselectedRows.length > 0) {
                count = totalCount - this.unselectedRows.length;
            } else {
                count = this.selectedRows.length;
            }
            // Add plus 1 to include leader as well
            // count = count + 1;    tm modified 10.24.25 as query was modified to remove restriction excluding the leader signed in
        }
        return count;
    }

    get attachmentCount() {

        const cloudStorageComponent = this.template.querySelector('c-isoc-c-e-cloud-storage-related-list');

        if (cloudStorageComponent) {
            if (cloudStorageComponent.filesCount !== undefined) {
                return cloudStorageComponent.filesCount;
            }
        }

        return this.getFilteredAttachmentFiles().length;
    }

    get totalEmailSizeMB() {
        return this.currentEmailSizeMB.toFixed(2);
    }

    get inlineImagesSizeMBFormatted() {
        return this.inlineImagesSizeMB.toFixed(2);
    }

    get attachmentsSizeMBFormatted() {
        return this.attachmentsSizeMB.toFixed(2);
    }

    get isInlineImagesOverLimit() {
        return this.inlineImagesSizeMB >= 4;
    }

    get isTotalEmailOverLimit() {
        return this.currentEmailSizeMB >= 19;
    }

    get isNearSizeLimit() {
        if (this.isOverSizeLimit) {
            return false;
        }
        // Warning if inline images > 6.5MB OR total email > 13 MB
        return (this.inlineImagesSizeMB >= 3 && this.inlineImagesSizeMB < 4) ||
            (this.currentEmailSizeMB >= 16 && this.currentEmailSizeMB < 19);
    }

    get isOverSizeLimit() {
        return this.isInlineImagesOverLimit || this.isTotalEmailOverLimit;
    }

    get sizeWarningClass() {
        if (this.isOverSizeLimit) return 'size-warning error';
        if (this.isNearSizeLimit) return 'size-warning warning';
        return 'size-warning info';
    }

    get isAllSelected() {
        return this.recipientSelection === 'all';
    }
    /*renderedCallback() {
        // Wait for datatable to render
        setTimeout(() => {
            console.log('Disable');
            const table = this.template.querySelector('lightning-datatable');
            if (table) {
                console.log('Disable row');
                // Get all rendered rows
                const rows = table.querySelectorAll('tr');
                rows.forEach(row => {
                    const rowId = row.getAttribute('data-row-key-value');
                    console.log('Disable: '+rowId);
                    const contact = this.contacts.find(c => c.rowId === rowId);
                    if (contact?.optout) {
                        row.classList.add('disabled-row'); // Add CSS class
                        row.style.pointerEvents = 'none'; // Disable interactions
                        row.style.opacity = '0.6';
                    }
                });
            }
        }, 0); // Delay to ensure DOM is ready
    }*/

    wiredChapterDataResult;
    @wire(getChapterLeaderInfo, { pageSize: PAGE_SIZE, emailBatchId: '$emailBatchId' })
    wiredData(result) {
        this.wiredChapterDataResult = result;
        const { error, data } = result;
        if (data) {
            this.chapterLeaderMap = data;
            this.fromName = data.chapterGroupName;
            this.fromEmail = data.Email;

            this.oneDriveFolderId = data.oneDriveFolderId;
            if (data.ReplyTo) {
                this.replyTo = data.ReplyTo;
            } else {
                // tm mod 10.23.15 to point to leader email. Orig: this.replyTo=data.Email; 
                this.replyTo = data.LeaderEmail;
            }
            if (data.status) {
                this.status = data.status;
            }

            if (data.isPreview === true) {
                this.isEditorDisabled = true;
            }

            this.totalRecords = data.totalMemberRecords;
            this.totalMemberRecords = data.totalMemberRecords;
            // added by tm 10.24.25
            this.totalActiveMemberCount = data.totalActiveMemberCount;
            this.totalApplicantRecords = data.totalApplicantRecords;
            this.totalRecepientRecords = this.totalMemberRecords;

            this.chapterGroupName = this.chapterLeaderMap.chapterGroupName;
            this.communityGroupId = this.chapterLeaderMap.communityGroupId;
            this.formattedTitle = "Members";
            this.totalOptOutMembers = data.totalOptOutMembers;
            // console.log('totalRecords: '+this.totalRecords);
            // Use promotional count for pagination when email type is Promotional
            if (this.emailType === 'Promotional' && this.audienceSelected === 'members') {
                this.totalPages = Math.ceil(this.totalRecordsForPromotional / PAGE_SIZE);
            } else {
                this.totalPages = Math.ceil(this.totalRecords / PAGE_SIZE);
            }
            // console.log('totalPages: '+this.totalPages);
            if (data.fileDetails) {
                this.fileDetails = data.fileDetails;
                this.fileDetailsSource = 'sf';
            }

            // Load email content - prioritize saved content for cloned/draft emails
            if (this.emailBatchId) {
                this.subject = data.Subject;
                if (data.EmailType) {
                    this.emailType = data.EmailType;
                }
                // Load the saved body content for cloned/draft emails
                if (data.emailTemplate) {
                    this.htmlBody = this.decodeHtmlEntities(data.emailTemplate);
                    // console.log('Loaded saved email body for emailBatchId:', this.emailBatchId);
                }
                // Load RTL setting for draft/cloned emails
                if (data.isRTL !== undefined) {
                    this.isRTL = data.isRTL;
                }
            } else {
                // Only load default template for new emails
                this.htmlBody = this.decodeHtmlEntities(data.emailTemplate);
                // console.log('Loaded default email template');
            }
            // console.log(this.htmlBody);
            if (data.applicants) {
                //this.applicants = data.applicants.map((contact) => ({ ...contact, isSelected: false }));
            }
            // Need to remove it
            //this.loadContacts();
            //console.log('this.htmlBody: '+this.htmlBody);
        } else if (error) {
            this.error = error.body.message;
            console.log('Error while getting records: ' + this.error);
        }
    }

    decodeHtmlEntities(str) {
        let txt = document.createElement("textarea");
        txt.innerHTML = str;
        return txt.value;
    }


    handleInputChange(event) {
        this.hasUnsavedChanges = true;
        const name = event.target.name;
        const value = event.target.value;

        //console.log('Name: '+name+' '+'value: '+value);

        if (name === 'FromEmail') {
            this.fromEmail = value;
        }
        if (name === 'FromName') {
            this.fromName = value;
        }
        if (name === 'EmailType') {
            this.emailType = value;
            // this.changeEmailTemplate();
            this.checkAllRecipients();
        }

        if (name === 'ReplyTo') {
            this.replyTo = value;
        }
        if (name === 'Subject') {
            this.subject = value;
        }
        if (name === 'HTMLBody') {
            this.htmlBody = value;
        }

        if (name === 'DeliveryOption') {
            this.deliveryOption = value;
            this.isScheduled = this.deliveryOption === 'scheduled';
        } else if (name === 'ScheduledDate') {
            this.scheduledDate = event.target.value;
        } else if (name === 'ScheduledTime') {
            this.scheduledTime = event.target.value;
        }
    }

    handleSave() {
        // Handle save logic
        console.log('Save clicked');
    }

    handleSendTest() {
        // Handle send test logic
        console.log('Send Test clicked');
    }



    handleNext() {
        // console.log('isFirstScreen: '+this.isFirstScreen + ' and isSecondScreen: '+this.isSecondScreen + ' and isThirdScreen: '+this.isThirdScreen);
        // console.log(this.fromEmail +' and '+this.fromName+' and '+this.subject+' and '+this.htmlBody+' and '+this.replyTo+' and '+this.emailType);

        if (this.isFirstScreen) {

            try {
                let errors = [];

                // Check mandatory fields
                if (!this.fromEmail) errors.push("From Email is required.\n");
                if (!this.fromName) errors.push("From Name is required.\n");
                if (!this.subject) errors.push("Subject is required.\n");
                if (!this.emailType) errors.push("Email Type is required.\n");
                if (!this.replyTo) errors.push("Reply To is required.\n");
                if (!this.htmlBody || this.htmlBody.trim() === '') errors.push("Email Body cannot be empty.\n");

                if (errors.length > 0) {
                    this.showToast("Validation Error", errors.join("\n"), "error");
                    return;
                } else {
                    this.isFirstScreen = false;
                    this.isSecondScreen = true;
                    this.loadContacts();
                }
            } catch (e) { console.log(e.message); }
        } else if (this.isSecondScreen) {

            if ((!this.selectedRows || this.selectedRows.length === 0) && this.recipientSelection === 'selected') {
                this.showToast("Validation Error", "At least one recipient must be selected.", "error");
                return;
            } else if (!this.isScheduledDateAndTimeSelected()) {
                this.showToast("Validation Error", "Please select both a date and time for scheduled delivery.", "error");
                return;
            } else if (!this.isScheduledDateAndTimePast()) {
                this.showToast("Validation Error", "You cannot select a past date and time for scheduled delivery.", "error");
                return;
            } else {
                this.isSecondScreen = false;
                this.isThirdScreen = true;
            }

        }

        if (this.recipientSelection == 'selected') {
            this.isAllRecepientSelected = false;
        }
        // console.log('total member records: '+this.totalRecepientRecords + ' and applicants: ' + this.totalApplicantRecords +' = '+this.totalMemberRecords);
    }

    isScheduledDateAndTimeSelected() {
        console.log(this.deliveryOption + ' = ' + this.selectedDate + ' = ' + this.scheduledTime);
        if (this.deliveryOption === 'scheduled') {
            // Check if both date and time are provided
            if (!this.scheduledDate || !this.scheduledTime) {
                return false;
            }
        }
        return true;
    }

    isScheduledDateAndTimePast() {
        if (this.deliveryOption === 'scheduled') {
            // Check if the selected date and time are in the past
            const selectedDateTime = new Date(`${this.scheduledDate}T${this.scheduledTime}`);
            const currentDateTime = new Date();
            if (selectedDateTime < currentDateTime) {
                return false;
            }
        }
        return true;
    }

    // Utility function to show toast messages
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: "pester"
        });
        this.dispatchEvent(event);
    }

    handlePrevious() {
        //console.log('isFirstScreen: '+this.isFirstScreen + ' and isSecondScreen: '+this.isSecondScreen + ' and isThirdScreen: '+this.isThirdScreen);
        //console.log(this.fromEmail +' and '+this.fromName+' and '+this.subject+' and '+this.htmlBody+' and '+this.replyTo+' and '+this.emailType);

        if (this.isThirdScreen) {
            this.isThirdScreen = false;
            this.isSecondScreen = true;
        } else if (this.isSecondScreen) {
            this.isSecondScreen = false;
            this.isFirstScreen = true;
        }
    }


    handleSendEmailToSelf() {
        // Handle send test logic
        // console.log('Send Test clicked');
        let errors = [];

        // Check mandatory fields
        if (!this.fromEmail) errors.push("From Email is required.\n");
        if (!this.fromName) errors.push("From Name is required.\n");
        if (!this.subject) errors.push("Subject is required.\n");
        if (!this.emailType) errors.push("Email Type is required.\n");
        if (!this.replyTo) errors.push("Reply To is required.\n");
        if (!this.htmlBody || this.htmlBody.trim() === '') errors.push("Email Body cannot be empty.\n");

        if (errors.length > 0) {
            this.showToast("Validation Error", errors.join("\n"), "error");
            return;
        }
        this.currentAction = 'TEST';
        this.isPreview = true;
        this.status = 'Draft';
        this.handleFinish();
    }

    handleRichTextInputBox(event) {
        event.stopPropagation();
        this.hasUnsavedChanges = true;
        // tm mod orig: this.htmlBody = event.target.value

        // console.log('HTML: Body: '+this.htmlBody);

        const newHtml = event.target.value;
        const oldHtml = this.htmlBody;

        // Look for any new <img> tags
        const oldImages = (oldHtml.match(/<img [^>]*src="[^"]*"[^>]*>/g) || []);
        const newImages = (newHtml.match(/<img [^>]*src="[^"]*"[^>]*>/g) || []);

        if (newImages.length > oldImages.length) {
            const added = newImages.find(img => !oldImages.includes(img));
            // console.log('🖼️ New image inserted:', added);
        }

        // Fix empty href attributes in anchor tags before saving
        this.htmlBody = this.fixEmptyHrefLinks(event.target.value);
        // console.log('HTML Body after update: '+this.htmlBody);

        // Update email size after content change
        this.updateEmailSize();
    }

    handleRichTextBlur(event) {
        // Auto-linkify plain text URLs when user clicks away from the editor
        // console.log('Rich text editor lost focus - linkifying URLs');

        let processedHtml = this.htmlBody;

        // First, fix any empty href attributes
        processedHtml = this.fixEmptyHrefLinks(processedHtml);

        // Then, linkify any plain text URLs
        processedHtml = this.autoLinkifyUrls(processedHtml);

        // Only updating if something changed (to avoid unnecessary re-renders)
        if (processedHtml !== this.htmlBody) {
            this.htmlBody = processedHtml;
            // console.log('URLs fixed and converted to clickable links');
        }
    }

    /**
     * Fixes anchor tags with empty href attributes
     * Adds https:// protocol to URLs that are missing it
     * Example: <a href="">internetsociety.org</a> becomes <a href="https://internetsociety.org">internetsociety.org</a>
     */
    fixEmptyHrefLinks(html) {
        if (!html) return html;

        // Find all anchor tags with empty or missing href
        // Pattern: <a href="">text</a> or <a href="" target="_blank">text</a>
        const emptyHrefRegex = /<a\s+([^>]*?)href=["']["']([^>]*?)>(.*?)<\/a>/gi;

        return html.replace(emptyHrefRegex, (match, beforeHref, afterHref, linkText) => {
            // Extract the link text (what user typed as the URL)
            const urlText = linkText.trim();

            // If link text looks like a URL, use it as the href
            if (urlText && this.isValidUrlPattern(urlText)) {
                // Add https:// if no protocol is present
                let fullUrl = urlText;
                if (!/^https?:\/\//i.test(fullUrl)) {
                    fullUrl = 'https://' + fullUrl;
                }

                // Reconstruct the anchor tag with proper href
                return `<a ${beforeHref}href="${fullUrl}"${afterHref}>${linkText}</a>`;
            }

            // If link text doesn't look like a URL, return original (broken link)
            return match;
        });
    }

    /**
     * Checks if a string looks like a valid URL pattern
     * Returns true for: example.com, www.example.com, internetsociety.org
     */
    isValidUrlPattern(text) {
        // Match domain patterns like example.com, www.example.com, sub.example.co.uk
        const urlPattern = /^(www\.)?[a-zA-Z0-9][-a-zA-Z0-9]*(\.[a-zA-Z]{2,})+/i;
        return urlPattern.test(text);
    }

    /**
     * Automatically converts plain text URLs to clickable HTML links
     * Handles URLs with or without http/https prefix
     * Works with Gmail, Outlook, and all email clients
     * This is called before sending the email, not during typing
     */
    autoLinkifyUrls(html) {
        if (!html) return html;

        // Strategy: Split HTML into text nodes and tag nodes, only process text nodes
        // This prevents linkifying URLs inside HTML tags and attributes (like img alt="image.png")

        const parts = [];
        let currentPos = 0;
        const tagRegex = /<[^>]+>/g;
        let match;

        // Split HTML into tags and text content
        while ((match = tagRegex.exec(html)) !== null) {
            // Add text before the tag
            if (match.index > currentPos) {
                parts.push({
                    type: 'text',
                    content: html.substring(currentPos, match.index)
                });
            }

            // Add the tag itself (don't process it)
            parts.push({
                type: 'tag',
                content: match[0]
            });

            currentPos = match.index + match[0].length;
        }

        // Add remaining text after last tag
        if (currentPos < html.length) {
            parts.push({
                type: 'text',
                content: html.substring(currentPos)
            });
        }

        // Process only text parts, skip tags and content inside anchor tags
        let insideAnchor = false;
        const processedParts = parts.map(part => {
            if (part.type === 'tag') {
                // Track if we're inside an anchor tag
                if (part.content.match(/^<a\s/i)) {
                    insideAnchor = true;
                } else if (part.content.match(/^<\/a>/i)) {
                    insideAnchor = false;
                }
                return part.content;
            }

            // Don't linkify text inside anchor tags
            if (insideAnchor) {
                return part.content;
            }

            // Linkify URLs in plain text only
            // Regex to match URLs: https://example.com, www.example.com, example.com, google.co.in
            const urlRegex = /\b((?:https?:\/\/)?(?:www\.)?[a-zA-Z0-9][-a-zA-Z0-9]*(?:\.[a-zA-Z]{2,})+(?:\/[^\s<>"]*)?)\b/gi;

            return part.content.replace(urlRegex, (match, url) => {
                // Determine the full URL with protocol
                let fullUrl = url.trim();
                if (!/^https?:\/\//i.test(fullUrl)) {
                    fullUrl = 'https://' + fullUrl;
                }

                // Create anchor tag with proper attributes for email compatibility
                return `<a href="${fullUrl}" target="_blank" rel="noopener noreferrer">${url}</a>`;
            });
        });

        return processedParts.join('');
    }

    @api handleSaveDraftEmail(event) {
        // Handle send test logic
        // console.log('Save Test clicked');
        try {
            this.currentAction = 'SAVE';
            this.status = 'Draft';
            if (this.isEditorDisabled) {
                this.isPreview = true;
            }
            this.handleFinish();
        } catch (e) {
            console.log(e.message);
        }

    }

    // UAT: Show email preview modal with rendered template
    async handleShowPreview() {
        console.log('handleShowPreview called');
        console.log('htmlBody:', this.htmlBody);
        console.log('emailType:', this.emailType);
        this.showSpinner = true;
        try {
            // Apply RTL wrapper if RTL mode is enabled (same logic as handleFinish)
            let previewBody = this.htmlBody;
            if (this.isRTL === true) {
                previewBody = `
                    <div dir="rtl"
                        style="direction: rtl; text-align: right; unicode-bidi: embed;">
                        ${previewBody}
                    </div>
                `;
            }

            const renderedHtml = await getRenderedEmailPreview({
                emailBody: previewBody,
                emailType: this.emailType
            });
            console.log('renderedHtml received:', renderedHtml ? 'Has content' : 'Empty/null');
            this.renderedPreview = renderedHtml || '<p>No preview available</p>';
            this.showPreviewModal = true;
            console.log('showPreviewModal set to true');
        } catch (error) {
            console.error('Preview error:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Failed to generate preview: ' + (error.body?.message || error.message),
                    variant: 'error'
                })
            );
        } finally {
            this.showSpinner = false;
        }
    }

    // UAT: Close preview modal
    handleClosePreview() {
        this.showPreviewModal = false;
        this.renderedPreview = '';
    }

    handleFinalSend() {
        this.currentAction = 'SEND';
        this.status = 'Processed';
        this.handleFinish();
    }

    async handleFinish() {
        // Final submission logic
        // console.log('Email sent successfully with the following details:');
        this.showSpinner = true;
        try {
            // Validate email size before sending
            const isValidSize = await this.validateEmailSize();
            if (!isValidSize) {
                this.showSpinner = false;
                return;
            }

            let recipients = {};

            // Step 1: Extract and download inline images
            const inlineImages = await this.extractInlineImages(this.htmlBody);
            const uploadResponses = await this.uploadInlineImagesToOneDrive(inlineImages, this.emailBatchId, 'ISOC_Chapter_Email_Recipient__c');
            let updatedHtmlBody = this.replaceInlineImageSrcs(this.htmlBody, uploadResponses);

            if (this.isRTL === true) {
                updatedHtmlBody = `
                        <div dir="rtl"
                            style="direction: rtl; text-align: right; unicode-bidi: embed;">
                            ${updatedHtmlBody}
                        </div>
                    `;
            }

            // Read files as base64 strings
            const filesWithBase64 = await Promise.all(
                this.uploadedFiles.map(async (file) => {
                    const base64 = await this.readFileAsBase64(file.file);
                    return {
                        name: file.name,
                        contentType: file.contentType,
                        base64Data: base64.split(',')[1] // Remove the data URL prefix
                    };
                })
            );
            console.log('updatedHtmlBody' + updatedHtmlBody);
            debugger;


            const emailMap = {
                'status': this.status, 'replyTo': this.replyTo, 'subject': this.subject, 'htmlBody': updatedHtmlBody, 'fromName': this.fromName,
                'fromEmail': this.fromEmail, 'recipients': this.selectedRows, 'isScheduled': this.isScheduled, 'scheduledDate': this.scheduledDate,
                'scheduledTime': this.scheduledTime, 'isPreview': this.isPreview, 'emailType': this.emailType, 'files': filesWithBase64,
                'recipientOptions': (this.isCompleteListClicked === true) ? 'all' : this.recipientSelection, 'chapterName': this.chapterGroupName, 'documentIds': this.documentIds,
                'emailBatchId': this.emailBatchId, 'unselectedRows': this.unselectedRows, 'audience': this.audienceSelected, 'isTestSend': (this.currentAction === 'TEST'),
                'attachmentIds': this.attachmentIds, 'isRTL': this.isRTL, 'roleFilter': this.roleFilter
            };

            sendEmail({ emailData: emailMap })
                .then((data) => {
                    refreshApex(this.wiredChapterDataResult);
                    // console.log('Data: '+data);
                    let message = "Email sent successfully!";
                    if (this.status === 'Draft') {
                        if (this.currentAction === 'TEST') {
                            if (this.hasUnsavedChanges) {
                                message = "Your changes were saved and a test email has been sent.";
                            } else {
                                message = "Test email sent successfully.";
                            }
                            // Reset unsaved changes flag since record is saved in backend
                            this.hasUnsavedChanges = false;
                        } else {
                            message = "Your changes have been saved";
                        }
                    }
                    // console.log('Message: '+message);
                    this.showToast("Success", message, "success");
                    this.showSpinner = false;


                    if (this.currentAction === 'TEST') {
                        this.isEditorDisabled = true;
                    } else {
                        this.dispatchEvent(
                            new CustomEvent('emailsent', {
                                detail: {
                                    message: "Email sent successfully!"
                                },
                                bubbles: true, // Important to bubble up the event
                                composed: true
                            })
                        );
                    }


                })
                .catch((error) => {
                    console.error('Error sending email:', error.message);
                    this.isPreview = false;
                    this.showSpinner = false;
                });

        } catch (e) {
            console.log(e.message);
            this.showSpinner = false;
        }
    }

    async uploadInlineImagesToOneDrive(inlineImages, recordId, objectApiName) {
        const uploadResponses = [];
        for (const img of inlineImages) {
            const totalSize = img.base64Data.length * 3 / 4; // approximate byte size
            const chunkSize = 5 * 1024 * 1024; // 5MB per chunk (example)
            let startByte = 0;

            while (startByte < totalSize) {
                let endByte = Math.min(startByte + chunkSize, totalSize);

                // Call Apex method for the chunk
                const response = await uploadChunk({
                    uploadUrl: null,
                    base64Data: img.base64Data, // you can slice if needed for large files
                    startByte: startByte,
                    endByte: endByte,
                    totalSize: totalSize,
                    objectApiName: objectApiName,
                    recordId: recordId,
                    fileName: img.name
                });
                // console.log('chunkupload-response: '+JSON.stringify(response)); 
                uploadResponses.push(response);

                startByte = endByte;
            }

            // console.log(`Uploaded inline image: ${img.name} to OneDrive`);
        }

        return uploadResponses;
    }



    async extractInlineImages(htmlBody) {
        const regex = /<img[^>]+src="([^"]*\/servlet\/rtaImage\?refid=[^"]+)"[^>]*>/g;
        const matches = [...htmlBody.matchAll(regex)];
        const inlineImages = [];
        let totalImageSize = 0;
        // console.log(matches);
        for (const match of matches) {
            const url = match[1];
            // console.log('url: '+url);
            try {
                const response = await fetch(url);
                // console.log(response);
                const blob = await response.blob();
                const contentType = blob.type || 'image/png';
                const base64Data = await this.blobToBase64(blob);
                const name = (url.match(/refid=([A-Za-z0-9]+)/) || [])[1] + '.' + contentType.split('/')[1];

                // Track actual image size (base64 is ~33% larger than original)
                const imageSize = blob.size;
                totalImageSize += imageSize;

                inlineImages.push({
                    name,
                    contentType,
                    base64Data: base64Data.split(',')[1],
                    size: imageSize
                });
            } catch (e) {
                console.error('Failed to fetch inline image:', e);
            }
        }

        // console.log(`Total inline images size: ${(totalImageSize / (1024 * 1024)).toFixed(2)} MB`);
        return inlineImages;
    }

    blobToBase64(blob) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onloadend = () => resolve(reader.result);
            reader.onerror = reject;
            reader.readAsDataURL(blob);
        });
    }

    getTotalPossibleRecipients() {
        if (this.audienceSelected === 'members') {
            if (this.emailType === 'Promotional') {
                return (this.totalRecords || 0) - (this.totalOptOutMembers || 0);
            } else {
                return this.totalRecords || 0; // Transactional
            }
        } else {
            return this.totalApplicantRecords || 0;
        }
    }


    resetFormState() {
        // Reset all form fields and screen state
        this.isFirstScreen = true;
        this.isSecondScreen = false;
        this.isThirdScreen = false;
        // Reset other form fields as needed
        this.subject = '';
        this.htmlBody = '';
        // ... etc
    }

    handleSubmit() {
        // Handle submission logic
        console.log('Submit clicked');
    }

    changeEmailTemplate() {
        // console.log('Email Type: '+this.emailType + ' and chapterName:'+this.chapterName);
        getEmailTemplate({ chapterName: this.communityGroupId, emailType: this.emailType })
            .then((data) => {
                // console.log('Email Type: '+this.emailType + ' and email template:'+data);
                if (!data || data)
                    this.htmlBody = data;
            })
            .catch((error) => {
                console.error('Error fetching contacts:', error);
            });

    }


    loadContacts() {
        this.isLoadingContacts = true;
        if (this.audienceSelected === 'members') {
            fetchFilteredMembersCount({ chapterGroupName: this.chapterGroupName, searchTerm: this.searchTerm, emailType: this.emailType, roleFilter: this.roleFilter })
                .then((count) => {
                    this.totalPages = Math.ceil(count / PAGE_SIZE);
                    this.totalRecepientRecords = count;
                });
            fetchCommunityGroupMembers({ pageSize: PAGE_SIZE, pageNumber: this.currentPage, chapterGroupName: this.chapterGroupName, searchTerm: this.searchTerm, emailType: this.emailType, sortBy: this.sortedBy, sortDirection: this.sortDirection, roleFilter: this.roleFilter })
                .then((data) => {
                    // Fix: Use Apex provided Id (uppercase) instead of overwriting with undefined (lowercase id)
                    this.contacts = data.map((contact) => ({ ...contact, isSelected: false }));
                    console.log('Contacts Loaded (First Item):', this.contacts.length > 0 ? JSON.stringify(this.contacts[0]) : 'No contacts');
                    try {
                        if (this.recipientSelection == 'all' || this.isCompleteListClicked) {
                            this.selectedRows = this.contacts.map(contact => contact.Id);
                            if (this.unselectedRows) {
                                this.selectedRows = this.selectedRows.filter(id => !this.unselectedRows.includes(id));
                            }
                        }
                    } catch (e) {
                        console.error(e.message);
                    }

                    if (this.selectedRows) {
                        this.template.querySelector(
                            '[data-id="table"]'
                        ).selectedRows = this.selectedRows;
                    }
                })
                .catch((error) => {
                    console.error('Error fetching contacts:', error);
                })
                .finally(() => {
                    this.isLoadingContacts = false;
                });
        } else {
            fetchFilteredApplicantsCount({ chapterGroupName: this.chapterGroupName, searchTerm: this.searchTerm })
                .then((count) => {
                    this.totalPages = Math.ceil(count / PAGE_SIZE);
                    this.totalRecepientRecords = count;
                });
            fetchApplicants({ pageSize: PAGE_SIZE, pageNumber: this.currentPage, chapterGroupName: this.chapterGroupName, searchTerm: this.searchTerm, sortBy: this.sortedBy, sortDirection: this.sortDirection })
                .then((data) => {
                    this.contacts = data.map((contact) => ({ ...contact, Id: contact.id, isSelected: false }));
                    if (this.recipientSelection == 'all' || this.isCompleteListClicked) {
                        this.selectedRows = this.contacts.map(contact => contact.Id);
                        if (this.unselectedRows) {
                            this.selectedRows = this.selectedRows.filter(id => !this.unselectedRows.includes(id));
                        }
                    }

                    if (this.selectedRows) {
                        this.template.querySelector(
                            '[data-id="table"]'
                        ).selectedRows = this.selectedRows;
                    }
                })
                .catch((error) => {
                    console.error('Error fetching contacts:', error);
                })
                .finally(() => {
                    this.isLoadingContacts = false;
                });
        }

    }



    handleRowSelection(event) {
        //const selectedRows = event.detail.selectedRows;
        //this.selectedRows = selectedRows;
        let updatedItemsSet = new Set();
        // List of selected items we maintain.
        let selectedItemsSet = new Set(this.selectedRows);
        // List of items currently loaded for the current view.
        let loadedItemsSet = new Set();
        // unchecked row
        let unselectedItemsSet = new Set(this.unselectedRows);

        this.contacts.map((ele) => {
            loadedItemsSet.add(ele.Id);
        });

        if (event.detail.selectedRows) {
            event.detail.selectedRows.map((ele) => {
                updatedItemsSet.add(ele.Id);
            });

            // Add any new items to the selectedRows list
            updatedItemsSet.forEach((id) => {
                if (!selectedItemsSet.has(id)) {
                    unselectedItemsSet.delete(id)
                    selectedItemsSet.add(id);
                }
            });
        }

        loadedItemsSet.forEach((id) => {
            if (selectedItemsSet.has(id) && !updatedItemsSet.has(id)) {
                // Remove any items that were unselected.
                selectedItemsSet.delete(id);
                unselectedItemsSet.add(id);
            }
        });

        this.selectedRows = [...selectedItemsSet];
        this.unselectedRows = [...unselectedItemsSet];
        //console.log('selectedRows==> ' + JSON.stringify(this.selectedRows)+'  and '+'unselectedRows==> ' + JSON.stringify(this.unselectedRows));
        // console.log('this.selectedRows: '+this.selectedRows.length + '  and this.unselectedRows'+this.unselectedRows.length);
        // console.log('handlerowselection->this.recipientSelection: '+this.recipientSelection + ' and this.isCompleteListClicked: '+this.isCompleteListClicked);
        if (this.recipientSelection === 'all') {
            this.recipientSelection = 'selected';
            this.isCompleteListClicked = true;
        }

        try {
            const totalPossible = this.getTotalPossibleRecipients();
            // If selectedRows length equals the total possible recipients AND there are no unselected rows,
            // treat it as "all" again
            if (this.isCompleteListClicked == true && (!this.unselectedRows || this.unselectedRows.length === 0)) {
                this.recipientSelection = 'all';
                this.isCompleteListClicked = true;
                this.unselectedRows = [];
                //this.selectedRows = [];
                // console.log('All recipients re-selected — switching recipientSelection back to "all"');
            }
        } catch (err) {
            console.error('Error while normalizing recipient selection:', err);
        }
    }


    handlePreviousPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.loadContacts();

        }
    }

    handleNextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.loadContacts();
        }

    }

    // Open the modal
    handleOpenModal() {
        this.isModalOpen = true;
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortedBy = fieldName;
        this.sortDirection = sortDirection;
        this.currentPage = 1;
        this.loadContacts();
    }

    // Client-side sort removed; sorting is handled server-side with pagination.

    // Close the modal
    handleCloseModal() {
        this.isModalOpen = false;
    }



    handleRecipientSelectionChange(event) {
        this.recipientSelection = event.detail.value;
        //console.log('reset selected rows: '+this.selectedRows);
        this.checkAllRecipients();

    }

    handleOpenRecipientModal() {
        // Backup current state
        this.backupSelectedRows = [...this.selectedRows];
        this.backupUnselectedRows = [...this.unselectedRows];
        this.backupRecipientSelection = this.recipientSelection;
        this.backupIsCompleteListClicked = this.isCompleteListClicked;

        this.isRecipientModalOpen = true;

        // Ensure data is loaded/refreshed in the datatable
        // If we want to show "All" by default if nothing specific is selected, we might need to adjust logic here,
        // but generally we just want to show the current state.

        // Force a re-render or check of recipients if needed, similar to loadContacts
        // this.loadContacts(); 
        // loadContacts is likely already called or data is there. 
        // If pagination is involved, we might need to ensure we are on the right page or just show current page.
        // The existing logic seems to handle pagination via currentPage.
    }

    handleCloseRecipientModal() {
        // Restore state from backup (Cancel action)
        this.selectedRows = [...this.backupSelectedRows];
        this.unselectedRows = [...this.backupUnselectedRows];
        this.recipientSelection = this.backupRecipientSelection;
        this.isCompleteListClicked = this.backupIsCompleteListClicked;

        this.isRecipientModalOpen = false;

        // Refect the restored state in the datatable (if needed explicitly, though reactivity should handle it)
        // We might need to call loadContacts to ensure the table reflects the restored 'selectedRows'
        this.loadContacts();
    }

    handleSaveRecipientSelection() {
        // Confirm selection (OK action)
        // The current state (selectedRows, etc.) is already updated by handleRowSelection interactions.
        // We just need to close the modal and arguably "commit" it (which is already done in the live variables).

        this.isRecipientModalOpen = false;

        // If logic requires calculating totals or updating UI summaries immediately:
        // calculateTotalRecipientCount getter will update automatically.
    }


    checkAllRecipients() {
        //console.log('checkAllRecipients->this.recipientSelection: '+this.recipientSelection + ' and this.isCompleteListClicked: '+this.isCompleteListClicked);
        // This will ensure that all the recipients are selected
        this.selectedRows = [];
        this.unselectedRows = [];
        this.currentPage = 1;

        if (this.recipientSelection === 'all') {
            this.isCompleteListClicked = true;
        } else {
            this.isCompleteListClicked = false;
        }
        this.loadContacts();
    }

    // Handle file upload event
    handleFileChange(event) {
        const files = event.target.files;
        if (files && files.length > 0) {
            this.uploadedFiles = Array.from(files).map(file => ({
                name: file.name,
                contentType: file.type,
                file: file // Store the File object for later processing
            }));
            //console.log('Uploaded Files:', this.uploadedFiles);
            //createFileUploadAdapter
        } else {
            console.error('No files selected or files property is missing.');
            this.uploadedFiles = [];
        }
    }

    // Helper method to read a file as a base64 string
    readFileAsBase64(file) {
        //console.log('File Object:', file);
        //console.log('Is File:', file instanceof File);
        //console.log('Is Blob:', file instanceof Blob);
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result);
            reader.onerror = () => reject(reader.error);
            reader.readAsDataURL(file);
        });
    }

    getObjectSizeInMB(obj) {
        const str = JSON.stringify(obj); // Convert object to string
        const sizeInBytes = new Blob([str]).size; // Get size in bytes
        const sizeInMB = sizeInBytes / (1024 * 1024); // Convert bytes to MB
        //console.log('Size of the Map with File: '+sizeInMB.toFixed(2) ) ; // Round to 2 decimal places
    }

    // Calculate inline images size from HTML body - fetches actual sizes
    async calculateInlineImagesSize() {
        const htmlBody = this.htmlBody || '';
        const regex = /<img[^>]+src="([^"]*\/servlet\/rtaImage\?refid=[^"]+)"[^>]*>/g;
        const matches = [...htmlBody.matchAll(regex)];

        if (matches.length === 0) {
            return 0;
        }

        let totalBytes = 0;

        // Fetch each image to get actual size
        for (const match of matches) {
            const url = match[1];
            try {
                const response = await fetch(url);
                const blob = await response.blob();
                totalBytes += blob.size;
                //console.log(`Image ${url} size: ${(blob.size / 1024).toFixed(2)} KB`);
            } catch (e) {
                console.error('Failed to fetch inline image size:', e);
                // If fetch fails, use conservative estimate of 300KB
                totalBytes += 300 * 1024;
            }
        }

        return totalBytes / (1024 * 1024); // Convert to MB
    }

    // Calculate attachments size
    calculateAttachmentsSize() {
        let totalBytes = 0;
        const attachmentFiles = this.getFilteredAttachmentFiles();

        // Calculate from uploaded files
        if (this.uploadedFiles && this.uploadedFiles.length > 0) {
            this.uploadedFiles.forEach(file => {
                if (file.file && file.file.size) {
                    totalBytes += file.file.size;
                }
            });
        }

        // Calculate from file details (cloud storage)
        if (attachmentFiles && attachmentFiles.length > 0) {
            attachmentFiles.forEach(file => {
                if (file.size) {
                    totalBytes += file.size;
                }
            });
        }

        return totalBytes / (1024 * 1024); // Convert to MB
    }

    // Update total email size (async to fetch actual image sizes)
    async updateEmailSize() {
        try {
            this.inlineImagesSizeMB = await this.calculateInlineImagesSize();
            this.attachmentsSizeMB = this.calculateAttachmentsSize();
            this.currentEmailSizeMB = this.inlineImagesSizeMB + this.attachmentsSizeMB;
        } catch (error) {
            console.error('Failed to update email size:', error);
        }

        //console.log(`Email Size - Images: ${this.inlineImagesSizeMB.toFixed(2)}MB, Attachments: ${this.attachmentsSizeMB.toFixed(2)}MB, Total: ${this.currentEmailSizeMB.toFixed(2)}MB`);
    }

    getInlineImageRefIds(html) {
        if (!html) {
            return new Set();
        }
        const regex = /rtaImage[^"'<>]*?refid=([A-Za-z0-9]{15,18})/g;
        const ids = new Set();
        let match;
        while ((match = regex.exec(html)) !== null) {
            ids.add(match[1]);
        }
        return ids;
    }

    isSalesforceId(id) {
        return /^[A-Za-z0-9]{15,18}$/.test(id || '');
    }

    getFilteredAttachmentFiles() {
        if (this.fileDetailsSource !== 'cloud') {
            return [];
        }
        const files = this.fileDetails || [];
        if (files.length === 0) {
            return files;
        }
        const inlineIds = this.getInlineImageRefIds(this.htmlBody);
        if (inlineIds.size === 0) {
            return files;
        }
        return files.filter(file => {
            const docId = file.documentId || file.id;
            const versionId = file.contentVersionId;
            const isSfFile = this.isSalesforceId(docId) || this.isSalesforceId(versionId);
            if (!isSfFile) {
                return true;
            }
            return !(inlineIds.has(versionId) || inlineIds.has(docId));
        });
    }

    // Validate email size before sending
    async validateEmailSize() {
        await this.updateEmailSize();

        // Check inline images limit (4MB)
        if (this.inlineImagesSizeMB > 4) {
            const errorMsg = `Inline images size (${this.inlineImagesSizeMB.toFixed(2)} MB) exceeds the 4MB limit.\n\n` +
                `Please reduce the number or size of inline images.`;
            this.showToast("Inline Images Size Limit Exceeded", errorMsg, "error");
            return false;
        }

        // Check total email limit (19MB)
        if (this.currentEmailSizeMB > 19) {
            const errorMsg = `Total email size (${this.currentEmailSizeMB.toFixed(2)} MB) exceeds the 19MB limit.\n\n` +
                `Breakdown:\n` +
                `• Inline Images: ${this.inlineImagesSizeMB.toFixed(2)} MB (max 4 MB)\n` +
                `• Attachments: ${this.attachmentsSizeMB.toFixed(2)} MB (max 19 MB)\n` +
                `• Total: ${this.currentEmailSizeMB.toFixed(2)} MB (max 19 MB)\n\n` +
                `Please reduce the number of images or remove some attachments.`;
            this.showToast("Email Size Limit Exceeded", errorMsg, "error");
            return false;
        }

        return true;
    }

    handleAudienceSelectionChange(event) {
        this.audienceSelected = event.detail.value;
        this.roleFilter = 'all';
        this.selectedRows = [];
        this.unselectedRows = [];
        this.isCompleteListClicked = false;
        this.currentPage = 1;
        this.loadContacts();
    }

    handleRoleFilterChange(event) {
        this.roleFilter = event.detail.value;
        this.selectedRows = [];
        this.unselectedRows = [];
        this.isCompleteListClicked = false;
        this.currentPage = 1;
        this.loadContacts();
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.currentPage = 1;
        window.clearTimeout(this._searchDelay);
        this._searchDelay = setTimeout(() => {
            this.loadContacts();
        }, 300);
    }

    handleTabSelect(event) {
        this.activeTab = event.detail.value; // Update selectedTab with the new tabId
        //console.log('Selected tab: '+this.activeTab);
    }

    handleContentUpload(event) {
        const file = event.detail.file;
        //console.log('Uploading file: ', file.name);
        //console.log('File size: ', file.size); // This should capture the size
    }


    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        const documentIds = uploadedFiles.map(file => file.documentId);
        //console.log(' files'+documentIds);
        //console.log('Uploaded files:', uploadedFiles);

        if (documentIds.length > 0) {
            checkAndDeleteLargeFiles({ documentIds })
                .then(resultMap => {
                    const deletedFiles = Object.keys(resultMap).filter(fileName => resultMap[fileName]);
                    if (deletedFiles.length > 0) {
                        this.errorMessage = `The following files exceeded 5MB and were deleted: ${deletedFiles.join(', ')}`;
                        this.showToast("Validation Error", this.errorMessage, "error");
                        //console.log('Oversized files');
                        return false;
                    } else {
                        this.errorMessage = ''; // No oversized files
                        const newFileDetails = uploadedFiles.map(file => ({
                            documentId: file.documentId,
                            name: file.name,
                            size: file.size
                        }));
                        this.fileDetails = [...this.fileDetails, ...newFileDetails];
                        this.documentIds = [...this.documentIds, ...uploadedFiles.map(file => file.documentId)];
                    }
                })
                .catch(error => {
                    console.error('Error checking file size:', error);
                    this.errorMessage = 'An error occurred while validating file size.';
                });
        }


        //console.log(`${files.length} file(s) uploaded successfully!`, this.fileDetails);
        //console.log('Uploaded Document IDs: ', this.documentIds);
    }

    handleCloudStorageUpload(event) {
        const uploadedFiles = event.detail.uploadedFiles || [];

        if (uploadedFiles.length > 0) {
            const newFileDetails = uploadedFiles.map(file => ({
                documentId: file.id,
                name: file.name,
                size: file.size || 0
            }));

            this.fileDetails = [...this.fileDetails, ...newFileDetails];
            this.fileDetailsSource = 'cloud';

            // Update email size after file upload
            this.updateEmailSize();
        }
    }

    handleCloudStorageDelete(event) {
        const fileId = event.detail.fileId;

        if (fileId) {
            this.fileDetails = this.fileDetails.filter(file => file.documentId !== fileId && file.id !== fileId);
            this.fileDetailsSource = 'cloud';

            // Update email size after file deletion
            this.updateEmailSize();
        }
    }

    handleFilesLoaded(event) {
        const loadedFiles = event.detail.files || [];
        const fileCount = event.detail.count || 0;

        //console.log('Number of files loaded:', fileCount);
        //console.log('Loaded files:', loadedFiles);

        // Mapping the loaded files to fileDetails format
        const mappedFiles = loadedFiles.map(file => ({
            documentId: file.id,
            name: file.name,
            size: file.size || 0
        }));

        this.fileDetails = mappedFiles;
        this.fileDetailsSource = 'cloud';

        // Update email size after files are loaded
        this.updateEmailSize();
    }

    validateFileSize(documentIds) {
        checkAndDeleteLargeFiles({ documentIds })
            .then(resultMap => {
                const deletedFiles = Object.keys(resultMap).filter(fileName => resultMap[fileName]);

                if (deletedFiles.length > 0) {
                    this.errorMessage = `The following files exceeded 5MB and were deleted: ${deletedFiles.join(', ')}`;
                } else {
                    this.errorMessage = ''; // No oversized files
                }
            })
            .catch(error => {
                console.error('Error checking file size:', error);
                this.errorMessage = 'An error occurred while validating file size.';
            });
    }

    handleDelete(event) {
        //console.log('Delete file');
        const documentId = event.target.dataset.id;

        deleteContentDocument({ contentDocumentId: documentId, linkedEntityId: this.emailBatchId })
            .then(() => {
                this.showToast('Success', 'File deleted successfully', 'success');
                // Remove the deleted file from fileDetails locally
                this.fileDetails = this.fileDetails.filter(file => file.documentId !== documentId);
            })
            .catch(error => {
                this.showToast('Error', 'Failed to delete file', 'error');
                console.error(error);
            });
    }

    closeFileUploadModal() {
        this.isFileUploadModal = false;
    }

    openFileUploadModal() {
        this.isFileUploadModal = true;
    }

    /*
    handleUploadFileComplete(event) {
        try {
            const uploadedFiles = event.detail.uploadedFiles;
            console.log('uploadedFiles: '+uploadedFiles);
            if (!uploadedFiles || uploadedFiles.length === 0) {
                throw new Error('No uploaded files found in the event payload.');
            }
            console.log('after uploadedFiles: '+uploadedFiles);
            // Build a list of maps with only required fields
            const attachmentsToSend = uploadedFiles.map(file => ({
                File_Name: file.nameToDisplay || file.name,
                File_Size: file.size,
                Cloud_Storage_Link: file.webUrl
            }));
            console.log('after attachmentsToSend: '+attachmentsToSend);
            // Call Apex once to create all attachment records
            createChapterEmailAttachments({ files: attachmentsToSend })
                .then(recordIds => {
                    // Store all returned record IDs
                    this.attachmentIds.push(...recordIds);
    
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: `${recordIds.length} attachment(s) created successfully`,
                            variant: 'success'
                        })
                    );
    
                    console.log('All attachment IDs:', this.attachmentIds);
                })
                .catch(error => {
                    console.error('Error creating attachment records:', error);
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: error.body?.message || 'Error creating attachment records',
                            variant: 'error'
                        })
                    );
                });
    
        } catch (err) {
            console.error('Unexpected error:', err);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: err.message,
                    variant: 'error'
                })
            );
        }
    } */

    replaceInlineImageSrcs(htmlBody, uploadResponses) {
        let updatedHtml = htmlBody;

        uploadResponses.forEach((resp) => {
            try {
                if (
                    resp &&
                    resp.completedFile &&
                    resp.completedFile.name &&
                    resp.completedFile.webUrl
                ) {
                    // Extract Salesforce ID from file name (e.g. "0EMU8000001ZkfJ.jpeg")
                    const fileIdMatch = resp.completedFile.name.match(/([A-Za-z0-9]{15,18})/);
                    if (!fileIdMatch) return;

                    const fileId = fileIdMatch[1];
                    const webUrl = resp.completedFile.downloadUrl;

                    // Create a regex to match <img src="/leader/servlet/rtaImage?refid=fileId"
                    const regex = new RegExp(
                        `(src=["'])/leader/servlet/rtaImage\\?refid=${fileId}(["'])`,
                        "g"
                    );

                    // Only replace if it hasn’t already been replaced
                    if (!updatedHtml.includes(webUrl)) {
                        updatedHtml = updatedHtml.replace(regex, `$1${webUrl}$2`);
                        //console.log(`Replaced refid ${fileId} → ${webUrl}`);
                    }
                }
            } catch (err) {
                console.error("Error processing response:", err);
            }
        });

        return updatedHtml;
    }



}