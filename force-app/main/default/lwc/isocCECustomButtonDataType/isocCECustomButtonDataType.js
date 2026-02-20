import { LightningElement,api } from 'lwc';
export default class IsocCECustomButtonDataType extends LightningElement {

    @api rowId;
    @api actions;
    

    handleButtonClick(event) {
        // console.log('handleButtonClick');
        // console.log('Row Id: '+this.rowId);
        // console.log('actions: '+JSON.stringify(this.actions));
        const rowId = event.target.dataset.rowId;
        const actionName = event.target.dataset.actionName;
        // console.log('actionName: '+actionName);
        // Dispatch a custom event to notify the parent component
        try{
            this.dispatchEvent(
                    new CustomEvent('rowaction', {
                        detail: {
                            action: actionName,
                            rowId: this.rowId
                        },
                        bubbles: true, // Important to bubble up the event
                        composed: true
                    })
                );
                // console.log('after dispatchng events bubbles up');

        }catch(e){
            console.log(e.message);
        }
        
        
    }

}