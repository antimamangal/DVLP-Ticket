public class ISOC_FlowUtils {

    @InvocableMethod (Label='Convert List of Strings to Comma-Separated String')
    public static List<String> convertListToString(List<List<String>> stringLists) {
        List<String> resultList = new List<String>();

        for (List<String> stringList : stringLists) {
            String commaSeparatedString = stringList != null ? String.join(stringList, ',') : '';
            resultList.add(commaSeparatedString);
        }

        return resultList;
    }

}