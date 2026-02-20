import { LightningElement, api, track } from 'lwc';

export default class FsMultiSelect extends LightningElement {
    inputValue=''
    @api width = 100;
    @api variant = '';
    @api label = '';
    @api name = '';
    @api dropdownLength = 5;
    _preloadData;
    @api
    get preloadData() {
        return this._preloadData;
    }
    set preloadData(value) {
        //console.log('value ', value)
        this._preloadData = value;

        if (!this._preloadData) {
            this.selectedPills = [];
        } else {
            this.makeData();
            // let selectedArray = this.preloadData.split(';');
            // // let lastElem = selectedArray[selectedArray.length - 1];

            // let selectedItemIndex = this.availableOptions.findIndex(item => item.value == lastElem)
            // this.selectedPills.push({...this.availableOptions[selectedItemIndex]})
            // this.availableOptions.splice(selectedItemIndex, 1);

            // let validOptions = [];
            // this.availableOptions.map(item => {
            //     validOptions.push({...item})
            // })
            // this.optionValuesState = validOptions;
        }
    }
    @api placeholder = '';
    @track optionValuesState = [];
    availableOptions = [];
    allPlValues = []
    @api
    get optionValues(){
        return this.optionValuesState
    }
    set optionValues(value){
        let tmpValue = value.map( item => {
            return {...item}
        })

        this.optionValuesState = tmpValue.map((item, index) => {
            item.itemIndex = index;
            return item;
        })
        this.allPlValues = JSON.parse(JSON.stringify(this.optionValuesState))
        //console.log('this.optionValuesState ',{...this.optionValuesState})
        if (this.preloadData) {
            this.makeData();
        } else {
            this.availableOptions = [...this.optionValuesState];
        }
    }

    makeData() {
        let selectedArray = this.preloadData.split(';');
        //console.log('selectedArray ', selectedArray)
        let pillsToDisplay = [];
        let validOptions = [];
        this.allPlValues.map(item => {
            selectedArray.includes(item.value) ? pillsToDisplay.push({...item}) : validOptions.push({...item})
        })

        this.optionValuesState = validOptions;
        this.availableOptions = validOptions;
        this.selectedPills = pillsToDisplay;
    }

    @track selectedPills = []
    @track isOpen = false;

    rendered = false;

    get inputSize() {
        return this.inputValue.length > 3 ? this.inputValue.length : 3;
    }


    get labelStyle() {
        return this.variant === 'label-hidden' ? ' slds-hide' : ' slds-form-element__label ';
    }

    // get dropdownOuterStyle() {
    //     return 'slds-dropdown slds-dropdown_fluid slds-dropdown_length-5' + this.dropdownLength;
    // }

    get mainDivClass() {
        var style = ' slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click ';
        return this.isOpen ? ' slds-is-open ' + style : style;
    }
    get hintText() {
        if (this.selectedPills.length === 0) {
            return this.placeholder == '' ? "Select an option..." : this.placeholder;
        }
        return "";
    }

    openDropdown() {
        this.isOpen = true;
        this.template.querySelector('input').focus();
    }
    closeDropdown() {
        this.isOpen = false;
        this.template.querySelector('input').blur();
    }

    handleClick(event) {
        event.stopImmediatePropagation();
        if (this.isOpen) {
            this.closeDropdown();
            //console.log('this.isOpen if ',this.isOpen)
        } else {
            this.openDropdown();
            window.addEventListener('mousedown', this.handleClose);
            //console.log('this.isOpen else ',this.isOpen)
        }
        // this.openDropdown();
        //window.addEventListener('mousedown', this.handleClose);
    }
    handleClose = (event) => {
        event.stopPropagation();
        this.closeDropdown();
        window.removeEventListener('mousedown', this.handleClose);
    }


    selectHandler(event) {
        let clickedName = event.currentTarget.dataset.id
        //console.log('clickedName ',clickedName)
        let selectedItemIndex = this.availableOptions.findIndex(item => item.value == clickedName)
        this.selectedPills.push({...this.availableOptions[selectedItemIndex]})
        this.availableOptions.splice(selectedItemIndex, 1);

        let validOptions = [];
        this.availableOptions.map(item => {
            validOptions.push({...item})
        })
        this.optionValuesState = validOptions;
        this.inputValue = '';
        this.template.querySelector('input').focus();
        event.stopPropagation();
        this.updateFieldValue()
    }

    deletePill(event) {
        let rowIndexForDelet = this.selectedPills.findIndex( item => item.value == event.target.dataset.id)
        this.availableOptions.push({...this.selectedPills[rowIndexForDelet]})
        this.availableOptions.sort((firstEl, secondEl) => {
            return firstEl.itemIndex < secondEl.itemIndex ? -1 : 1;
        })
        this.selectedPills.splice(rowIndexForDelet, 1);

        let validOptions = [];
        this.availableOptions.map(item => {
            validOptions.push({...item})
        })
        this.optionValuesState = validOptions;
        if (this.isOpen) {
            this.template.querySelector('input').focus();
        }
        event.stopPropagation();
        this.updateFieldValue()
    }


    updateFieldValue() {
        let updatedArray = this.selectedPills.map(item => item.value)
        //console.log('updatedArray ',updatedArray)
        const selectedEvent = new CustomEvent("changevalue", {
            detail: {
                name: this.name,
                value: updatedArray.join(';')
            }
        });

        this.dispatchEvent(selectedEvent);

    }

    handleSearch(event) {

        // control characters shift, control, option, command
        // we can ignore these
        if (event.keyCode === 16 || event.keyCode === 91 || event.keyCode === 17 || event.keyCode === 18) {
            return;
        }

        // tab key or escape key - cannot use tab key (event.keyCode === 9), have to figure out how to do this with onblur
        if((/*event.keyCode === 9 || */event.keyCode === 27) && this.isOpen) {
            event.stopPropagation();
            this.closeDropdown();
            window.removeEventListener('mousedown', this.handleClose);
            return;
        }

        // event.stopImmediatePropagation();
        if (!this.isOpen) {
            this.openDropdown();
            window.addEventListener('mousedown', this.handleClose);
            //console.log('this.isOpen else ',this.isOpen)
        }



        this.inputValue = event.target.value;
        let inputStr = event.target.value
        let atemForSearch = [];
        this.availableOptions.map(item => {
            if(item.label.toLowerCase().startsWith(inputStr.toLowerCase())) {
                atemForSearch.push({...item})
            }
        })

        this.optionValuesState = atemForSearch;
        // console.log('-------')
        // console.log('atemForSearch ', [...atemForSearch])
    }

    get renderHelpText() {
        return !this.isOpen && !this.inputValue.length
    }

    get showLabel() {
        return (this.label != null && this.label !== "" && this.label !== '');
    }
}