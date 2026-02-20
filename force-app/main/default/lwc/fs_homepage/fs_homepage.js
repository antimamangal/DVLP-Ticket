import {api, LightningElement, track, wire} from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getUser from '@salesforce/apex/ISOC_HomepageController.getUser';

export default class FsHomepage extends LightningElement {

    @api backgroundColor = '';
    @api width = '';

    @track userInfo;
    
    // Track render state
    _isRendered = false;
    _hasRenderedContent = false;

    @wire(getUser)
    getUserInformation({ error, data }) {
        if (data) {
            this.userInfo = data;
            this.tryRenderContent();
        }
        else if (error) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'An error occurred',
                message: error.body?.message || 'Unknown error',
                variant: 'error'
            }));
        }
    }

    connectedCallback() {
        const css = this.template.host.style;
        css.setProperty('--homepageWidth', this.width);
        css.setProperty('--homepageBackground', this.backgroundColor);
    }

    renderedCallback() {
        this._isRendered = true;
        this.tryRenderContent();
    }

    tryRenderContent() {
        if (!this._isRendered || !this.userInfo || this._hasRenderedContent) {
            return;
        }

        const container = this.template.querySelector('.homepage-content');
        if (!container) {
            return;
        }

        try {
            const name = this.userInfo.Name || '';
            const imageUrl = this.userInfo.ImageURL || '';
            
            // Clear container first
            while (container.firstChild) {
                container.removeChild(container.firstChild);
            }
            
            // Build DOM structure programmatically to avoid any HTML parsing issues
            const wrapperDiv = document.createElement('div');
            wrapperDiv.style.cssText = 'border: 1px solid #cccccc; border-radius: 5px; padding: 10px 20px; margin: 30px;';
            
            const link = document.createElement('a');
            link.href = '/s/#/profile/my_info';
            
            const img = document.createElement('img');
            img.alt = 'this is your profile image';
            img.src = imageUrl;
            link.appendChild(img);
            
            const paragraph = document.createElement('p');
            paragraph.textContent = 'Hello ' + name;
            
            wrapperDiv.appendChild(link);
            wrapperDiv.appendChild(paragraph);
            container.appendChild(wrapperDiv);
            
            this._hasRenderedContent = true;
        } catch (e) {
            console.error('Error rendering homepage content:', e);
        }
    }
}