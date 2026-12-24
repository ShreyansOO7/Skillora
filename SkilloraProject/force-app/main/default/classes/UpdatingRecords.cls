public class UpdatingRecords {

    public void updateAcc() {

        Account acc = [
            SELECT Id, Name, Phone
            FROM Account
            WHERE Name = 'Cloud Analog1'
            
        ];

        acc.Phone = '123456';
        update acc;

        Account updatedAcc = [
            SELECT Id, Name, Phone
            FROM Account
            WHERE Name = 'Cloud Analog1'
        ];

        System.debug(updatedAcc.Phone);
    }
}