import {  api } from 'lwc';
import LightningDatatable from "lightning/datatable";
import customActions from './customActionsTemplate.html';

export default class IsocCECustomActions extends LightningDatatable {

    static customTypes = {
        customActionsType: {
            template: customActions,
            typeAttributes: ['actions','rowId']
        }
        // Other Custom Types
    };

   
}