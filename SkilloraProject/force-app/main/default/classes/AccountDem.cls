public class AccountDem{
    public static void getAccounts() {
        List<Account> accList = [ SELECT Id, Name  FROM Account WHERE Id NOT IN (SELECT AccountId FROM Contact) ];
        System.debug(accList);
    }
}