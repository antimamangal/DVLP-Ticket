@IsTest
private class ISOC_FlowUtilsTest {

    @IsTest
    private static void convertListToString_2Lists_DoConvertToStrings() {
        List<List<String>> stringLists = new List<List<String>> {
                new List<String> { 'a', 'b' },
                new List<String> { 'c', 'd'}
        };

        Test.startTest();
        List<String> convertedStringList = ISOC_FlowUtils.convertListToString(stringLists);
        Test.stopTest();

        System.assertEquals('a,b', convertedStringList[0]);
        System.assertEquals('c,d', convertedStringList[1]);
    }

}