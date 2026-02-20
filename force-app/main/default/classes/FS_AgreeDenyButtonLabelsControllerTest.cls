/**
 * Created by karan on 5/1/18.
 */
@SuppressWarnings('PMD.ApexDoc')
@IsTest
public class FS_AgreeDenyButtonLabelsControllerTest {
    @IsTest
    private static void validateClass() {
        Test.startTest();
        PageReference pageRef = Page.FS_AgreeDenyButtonsLabel;
        Test.setCurrentPage(pageRef);

        FS_AgreeDenyButtonLabelsController testController = new FS_AgreeDenyButtonLabelsController();
        testController.getLabels();
        System.assertNotEquals(testController.resultsJSON, null);

        Test.stopTest();
    }
}