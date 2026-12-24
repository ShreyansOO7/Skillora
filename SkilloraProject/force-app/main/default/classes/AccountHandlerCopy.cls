public class AccountHandlerCopy {

    public static void insertAccountCopy(Integer IntegerCopy) {

        List<Account> addAccountsCopy = new List<Account>();

        Integer n = 1;

        while (n <= IntegerCopy) {

            addAccountsCopy.add(new Account(
                Name = 'Acme Inc ' + n + 'Copy',
                AccountNumber = String.valueOf(1000000 + n)
            ));

            n++;
        }

        insert addAccountsCopy;
    }
}