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
@SuppressWarnings('PMD.StdCyclomaticComplexity,PMD.ApexDoc,PMD.ApexUnitTestClassShouldHaveAsserts')
@IsTest
public without sharing class FS_PositionTest {
    @IsTest
    private static void testRegisteringObject() {
        List<FS_Position__c> termsList = new List<FS_Position__c> {
                new FS_Position__c()
        };
        FS_Position.Constructor constr = new FS_Position.Constructor();
        constr.construct(termsList);
    }
}