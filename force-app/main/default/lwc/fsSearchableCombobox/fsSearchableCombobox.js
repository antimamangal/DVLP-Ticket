/**
 * Created by Jason Cookman on 6/11/23.
 */
import {api, LightningElement} from "lwc";

export default class fsSearchableCombobox extends LightningElement {
    @api options;
    @api label = "Search";
    searchResults;
    selectedSearchResult;
    showResults = false;

    get selectedValue() {
        return this.selectedSearchResult ? this.selectedSearchResult.label : null;
    }

    search(event) {
        if (!event.detail.value) {
            this.showResults = false;
            this.searchResults = null
            this.selectedSearchResult = null;
            this.dispatchEvent(new CustomEvent("change", {
                detail : {
                    value : null
                }
            }));
        } else {
            this.showResults = true;
            const input = event.detail.value.toLowerCase();
            const result = this.options.filter((picklistOption) =>
                picklistOption.label.toLowerCase().includes(input)
            );
            this.searchResults = result;
        }
    }

    selectSearchResult(event) {
        const selectedValue = event.currentTarget.dataset.value;
        this.selectedSearchResult = this.options.find(
            (picklistOption) => picklistOption.value === selectedValue
        );
        this.clearSearchResults();

        // const evt = new Event("change");
        this.dispatchEvent(new CustomEvent("change", {
            detail : {
                value : this.selectedSearchResult.value
            }
        }));
    }

    clearSearchResults() {
        // this.searchResults = null;
        this.showResults = false;
    }

    showPicklistOptions() {
        this.showResults = true;
        if (!this.searchResults) {
            this.searchResults = this.options;
        }
    }
}