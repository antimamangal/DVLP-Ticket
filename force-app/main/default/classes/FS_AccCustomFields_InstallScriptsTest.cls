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
@isTest
public class FS_AccCustomFields_InstallScriptsTest {
    
    @isTest
    private static void testInstallScript() {
        FS_AccountCustomFields_InstallScripts acc = new FS_AccountCustomFields_InstallScripts();
        InstallContext context;
        UninstallContext ctx;
        acc.onInstall(context);
        acc.onUninstall(ctx);
    }
}