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
@isTest
public class FS_CGM_Term_InstallationScriptsTest {
    
    @isTest
    private static void testInstallScript() {
        FS_CGM_Term_InstallationScripts cgm = new FS_CGM_Term_InstallationScripts();
        InstallContext context;
        UninstallContext ctx;
        cgm.onInstall(context);
        CronJobDetail scheduledJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_CommunityGroupMembersBatch' LIMIT 1];
        System.assertEquals(true, scheduledJobDetail != null);
        cgm.onUninstall(ctx);
        List<CronJobDetail> abortedJobDetail = [SELECT Id FROM CronJobDetail WHERE Name = 'FS_CommunityGroupMembersBatch' LIMIT 1];
        System.assertEquals(0, abortedJobDetail.size());
    }
    
}