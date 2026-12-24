public class AccountHandler {

    public static void insertAccount(Integer numOfAccounts) {

        List<Account> addAccounts = new List<Account>();

        Integer i = 1;

        while (i <= numOfAccounts) {
            addAccounts.add(new Account(
                Name = 'Acme Inc ' + i,
                AccountNumber = String.valueOf(1000000 + i)
            ));
            i++;
        }

        insert addAccounts;
    }
}