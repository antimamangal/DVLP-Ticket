import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class WelcomeMatItem extends NavigationMixin(LightningElement) {
  @api stepItem;

  handleNavToPage() {
    this[NavigationMixin.Navigate]({
      type: 'standard__webPage',
      attributes: {
        url: this.stepItem.Link__c
      }
    });
  }
}