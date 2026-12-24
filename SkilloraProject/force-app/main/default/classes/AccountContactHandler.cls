public class AccountContactHandler {
    public static void updateDepartment(Id accountId) {
        List<Contact> conList = [SELECT Id, Department FROM Contact WHERE AccountId = :accountId];
        for(Contact con : conList) {
            con.Department = 'Sales';
        }
        if(!conList.isEmpty()) {
            update conList;
        }
    }
}