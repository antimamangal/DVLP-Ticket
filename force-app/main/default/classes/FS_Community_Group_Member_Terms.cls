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
/**
 * Registered Object for FS_Community_Group_Member_Terms
 */
@SuppressWarnings('PMD.ApexDoc, PMD.AvoidGlobalModifier')
global without sharing class FS_Community_Group_Member_Terms extends Framework.Domain {

    public FS_Community_Group_Member_Terms(List<FS_Community_Group_Member_Term__c> sObjectList) {
        super(sObjectList);
    }

    global class Constructor implements Framework.Domain.DomainConstructor {
        public Framework.Domain construct(List<SObject> sObjectList) {
            return new FS_Community_Group_Member_Terms(sObjectList);
        }
    }

}