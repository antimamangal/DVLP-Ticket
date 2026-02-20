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
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_Affiliation_InstallScriptsTest {
    
    @IsTest
    private static void testInstallScript() {
        FS_Affiliation_InstallScripts acc = new FS_Affiliation_InstallScripts();
        InstallContext context;
        Test.startTest();
        acc.onInstall(context);
        CronJobDetail scheduledJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_Affiliation_Nightly01T' LIMIT 1];
        System.assertEquals(scheduledJobDetail != null,true);
        Test.stopTest();

    }

    @IsTest
    private static void testUnInstallScript() {
        FS_Affiliation_InstallScripts acc = new FS_Affiliation_InstallScripts();
        UninstallContext ctx;
        Test.startTest();
        acc.onUninstall(ctx);
        List<CronJobDetail> abortedJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_Affiliation_Nightly01T' LIMIT 1];
        System.assertEquals(abortedJobDetail.size(),0);

        Test.stopTest();
    }

}