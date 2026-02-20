/**
 * @description Used for Terms and Conditions support on the Fonteva Visualforce community
 */
@SuppressWarnings('PMD.ApexDoc')
public with sharing class FS_AgreeDenyButtonLabelsController {
    private static final String AGREE = 'agreeLabel';
    private static final String DISAGREE = 'disagreeLabel';

    public String resultsJSON {get; set;}

    public void getLabels() {
        Map<String, String> result = new Map<String, String>();
        result.put(AGREE, System.Label.FS_AcceptTermsLabel);
        result.put(DISAGREE, System.Label.FS_DenyTermsLabel);
        resultsJSON = JSON.serialize(result);
    }
}