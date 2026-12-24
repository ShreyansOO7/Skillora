public class insertingRecords {
    public void createAcc(){
        try{
            Account acc = new Account(Name='Cloud Analog',Phone= '8860328719');
            insert acc;
            System.debug('Account created with id:'+acc.Id);
        }
        catch(Exception e)
        {
            System.debug(e);
        }
    }
}