import { LightningElement, api, wire } from 'lwc';
import Id from '@salesforce/user/Id';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { reduceErrors } from 'c/ldsUtils';

import getSteps from '@salesforce/apex/WelcomeMatHelper.loadSteps';
import getStat from '@salesforce/apex/WelcomeMatHelper.loadStatus';

const FIELDS = ['User.FirstName'];

const smallMat = 'slds-modal_small slds-align_absolute-center';
const mediumMat = 'slds-modal_medium slds-align_absolute-center';
const largeMat = 'slds-modal_large slds-align_absolute-center';

const morningMessage = 'Good Morning ';
const afternoonMessage = 'Good Afternoon ';
const eveningMessage = 'Good Evening ';
const defDays = 0;
const DEF_BADGE = 'slds-badge slds-var-m-left_xx-small';
const WARN_BADGE = 'slds-badge slds-theme_warning slds-var-m-left_xx-small';
const ERR_BADGE = 'slds-badge slds-theme_error slds-var-m-left_xx-small';
const SUC_BADGE = 'slds-badge_success slds-var-m-left_xx-small';
export default class WelcomeMat extends LightningElement {
  @api header;
  @api description;
  @api matSize;
  @api textColor;
  @api expireMessage;
  @api showWelcome = false;
  @api showExpire = false;

  loaded = false;
  hasExpire = false;
  displaySpinner = true;
  userId = Id;
  user;
  firstName = 'Roxy Finkle';
  steps;
  stepsData;
  orgStat;
  expireDate;

  defBadge = DEF_BADGE;
  sccBadge = SUC_BADGE;
  wrnBadge = WARN_BADGE;
  errBadge = ERR_BADGE;

  get size() {
    if (this.matSize === 'small') {
      return smallMat;
    } else if (this.matSize === 'large') {
      return largeMat;
    }
    return mediumMat;
  }

  get welcomeMatClass() {
    return this.includeWelcomeMatBackground
      ? `custom-welcome-mat slds-size_1-of-2`
      : `slds-welcome-mat__info slds-size_1-of-2`;
  }

  get localMessage() {
    var localDate = new Date();
    let hours = localDate.getHours();
    if (hours >= 18) {
      return eveningMessage + this.firstName;
    } else if (hours >= 12 && hours < 18) {
      return afternoonMessage + this.firstName;
    }
    return morningMessage + this.firstName;
  }

  get days() {
    if (this.expireDate) {
      let now = new Date();
      let dies = new Date(this.expireDate);
      let diff = dies.getTime() - now.getTime();
      return Math.ceil(diff / (1000 * 3600 * 24));
    }
    return defDays;
  }

  get badgeType() {
    if (this.days >= 0 && this.days <= 4) {
      return this.errBadge;
    } else if (this.days > 4 && this.days <= 13) {
      return this.wrnBadge;
    } else if (this.days > 13) {
      return this.defBadge;
    }
    return this.errBadge;
  }

  get badgeOut() {
    return this.days + ' Day(s)';
  }

  renderedCallback() {
    if (this.includeWelcomeMatBackground) {
      this.template.querySelector('.custom-welcome-mat').style.color =
        this.textColor;
    }
  }

  @wire(getSteps)
  welcomeMatSteps(result) {
    this.steps = result;
    if (result.data) {
      this.stepsData = result.data;
    } else if (result.error) {
      this.stepsData = result.undefined;
      this.dispatchToastErr(result.error);
    }
  }

  @wire(getRecord, { recordId: '$userId', fields: FIELDS })
  wiredUser({ error, data }) {
    if (data) {
      this.user = data;
      this.firstName = this.user.fields.FirstName.value;
      this.error = undefined;
    } else if (error) {
      this.error = error;
      this.user = undefined;
    }
  }

  @wire(getStat)
  wiredStat({ error, data }) {
    if (data) {
      this.orgStat = data;
      if (
        this.orgStat.expireDate !== null &&
        this.orgStat.expireDate !== undefined
      ) {
        this.expireDate = this.orgStat.expireDate;
        this.hasExpire = true;
      }
      this.loaded = true;
    } else if (error) {
      this.orgStat = undefined;
      this.dispatchToastErr(error);
    }
  }

  dispatchToastErr(error) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Error loading steps',
        message: reduceErrors(error).join(', '),
        variant: 'error'
      })
    );
  }
}