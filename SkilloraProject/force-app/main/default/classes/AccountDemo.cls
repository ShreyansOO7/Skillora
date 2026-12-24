public class AccountDemo {
    public static void createData() {
        Account acc = new Account(Name='ABC');
        insert acc;
        Contact c1 = new Contact(LastName='Rahul', AccountId=acc.Id);
        Contact c2 = new Contact(LastName='Aman', AccountId=acc.Id);
        Contact c3 = new Contact(LastName='Neha', AccountId=acc.Id);
        insert new List<Contact>{c1, c2, c3};
    }


public static void createContact()
{
    Account acc = new Account(name = 'Test Account');
    insert acc;
    List<Contact> conList = new List<Contact>();
    for(Integer i=0;i<3;i++)
    {
        Contact c = new Contact();
        c.LastName = 'Test Contact'+''+i;
        c.AccountId = acc.id;
        conList.add(c);
    }
    if(!conList.isEmpty())
    {
        insert conList;
    }
        }
}