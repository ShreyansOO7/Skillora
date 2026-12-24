//public class AccountTriggerHandler {
  //  public static void beforeInsert(List<Account>accList){
    //    for(Account acc:accList){
      //      acc.Description = ' This is a test description';
        //    acc.Rating = 'Hot';
        //}
    //}
//}
public class AccountTriggerHandler {

    public static void createRelatedOpp(List<Account> accountList) {

        for (Account acc : accountList) {
            acc.Type = 'Prospect';
            acc.NumberOfEmployees = 20;
            acc.Rating = 'Hot';
        }

    }

}