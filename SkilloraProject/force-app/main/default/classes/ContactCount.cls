public class ContactCount {
    public static void getContactCount() {
        Map<Id, Integer> contactCountMap = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT AccountId, COUNT(Id) total
            FROM Contact  WHERE AccountId != null GROUP BY AccountId ]) 
        {
            contactCountMap.put((Id)ar.get('AccountId'),
                                (Integer)ar.get('total'));
        }
        System.debug(contactCountMap);
    }
}