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
public class FS_OppInstallScriptsTest {

    @IsTest
    private static void testInstallScript() {
        FS_OppInstallScripts installScripts = new FS_OppInstallScripts();
        InstallContext context;
        UninstallContext ctx;

        installScripts.onInstall(context);
        installScripts.onUninstall(ctx);
    }

}