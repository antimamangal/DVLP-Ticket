/**
     * /*************************************************************************
     *
     * fusionSpan CONFIDENTIAL
     * __________________
     *
     *  All Rights Reserved.
     *
     * NOTICE:  All information contained herein is, and remains
     * the property of fusionSpan LLC,
     * The intellectual and technical concepts contained
     * herein are proprietary to fusionSpan
     * and may be covered by U.S. and Foreign Patents,
     * patents in process, and are protected by trade secret or copyright law.
     * Dissemination of this information or reproduction of this material
     * is strictly forbidden unless prior written permission is obtained
     * from fusionSpan.
     */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.ApexDoc')
public with sharing class FS_FieldSetMember {

    /**
     * @description Wraps the fieldset member record to an FS_FieldSetMember record
     * @param f - the field set member record to be wrapped
     * @param objApiName - the object api name that the field set is on
     */
    public FS_FieldSetMember(Schema.FieldSetMember f, String objApiName) {

        Map<String, SObjectField> schemaMap = FS_ObjectSchemaUtils.getFieldsForObject(objApiName);

        this.dbRequired = f.dbRequired;
        this.apiName = f.fieldPath;
        this.label = f.label;
        this.required = f.required;
        this.type = String.valueOf(f.getType());
        this.objApiName = objApiName;
        this.isFormula = schemaMap.get(this.apiName).getDescribe().isCalculated();
        this.isNotUpdateable = !schemaMap.get(this.apiName).getDescribe().isUpdateable();
        this.isNotAccessible = !schemaMap.get(this.apiName).getDescribe().isAccessible();

        if (this.type.toLowerCase() == 'picklist' || this.type.toLowerCase() == 'multipicklist') {
            this.isDependent = schemaMap.get(this.apiName).getDescribe().isDependentPicklist();
            if (this.isDependent) {
                this.controllingField = schemaMap.get(this.apiName).getDescribe().getController().getDescribe().Name;
            }
            this.setPickListValue();
        }
        this.helpText = schemaMap.get(this.apiName).getDescribe().getInlineHelpText();
    }

    public FS_FieldSetMember(Boolean dbRequired) {
        this.dbRequired = dbRequired;
    }

    private void setPickListValue() {
        List<PicklistValues> pickListValuesList = new List<PicklistValues>();

        Schema.DescribeFieldResult fieldResult = FS_ObjectSchemaUtils.getFieldsForObject(this.objApiName).get(this.APIName).getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();

        for (Schema.PicklistEntry pickListVal : ple) {
            PicklistValues p = new PicklistValues(false, pickListVal.getLabel(), pickListVal.getValue());
            pickListValuesList.add(p);
        }
        this.pickListValues = pickListValuesList;
    }

    @AuraEnabled
    public Boolean dbRequired { get; set; }

    @AuraEnabled
    public String apiName { get; set; }

    @AuraEnabled
    public String label { get; set; }

    @AuraEnabled
    public Boolean required { get; set; }

    @AuraEnabled
    public String type { get; set; }

    @AuraEnabled
    public Boolean isFormula { get; set; }

    @AuraEnabled
    public Boolean isNotUpdateable { get; set; }

    @AuraEnabled
    public Boolean isNotAccessible { get; set; }

    @AuraEnabled
    public String objApiName { get; set; }

    @AuraEnabled
    public Boolean isDependent { get; set; }

    @AuraEnabled
    public String controllingField { get; set; }

    @AuraEnabled
    public List<PicklistValues> pickListValues { get; set; }

    @AuraEnabled
    public String helpText { get; set; }

    public class PicklistValues {
        public PicklistValues(Boolean active, String label, String value) {
            this.active = active;
            this.label = label;
            this.value = value;
        }
        @AuraEnabled
        public Boolean active;
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
    }
}