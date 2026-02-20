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
@SuppressWarnings('PMD.ApexDoc, PMD.ApexUnitTestClassShouldHaveAsserts')
@IsTest
public without sharing class FS_Community_Group_Member_TermsTest {
    @IsTest
    private static void testRegisteringObject() {
        List<FS_Community_Group_Member_Term__c> termsList = new List<FS_Community_Group_Member_Term__c> {
                new FS_Community_Group_Member_Term__c()
        };
        FS_Community_Group_Member_Terms.Constructor constr = new FS_Community_Group_Member_Terms.Constructor();
        constr.construct(termsList);
    }
}