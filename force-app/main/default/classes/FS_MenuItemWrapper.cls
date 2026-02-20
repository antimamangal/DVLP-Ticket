/**
 * Created by karan on 3/9/18.
 */
/**
 * @description Functionality for Fonteva Visualforce page builder.
 */
@SuppressWarnings('PMD.ApexDoc')
public class FS_MenuItemWrapper {
    @AuraEnabled
    public String label { get; set; }
    @AuraEnabled
    public String component { get; set; }
    @AuraEnabled
    public String namespace { get; set; }
}