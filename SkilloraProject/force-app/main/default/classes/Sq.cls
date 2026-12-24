//public class apexpraticeday2 {
    //public static void createlist(){
        /*List<String> names = new List<String>{'Shreyans', 'Rahul', 'Aman'};
        System.debug(names);
        List<Integer> numbers = new List<Integer>{10, 20, 30, 40, 50};
        System.debug(numbers);
        list<Account> accList= new List<Account>();
        Set<Id> accIds = new Set<Id>();
        accList =[SELECT Id,Name FROM Account LIMIT 2];
        System.debug('The accList is'+accList);
        for(Account acc: accList){
            accIds.add(acc.Id);
        }
        System.debug('The accIds Is'+accIds);
        Map<Integer, String> studentMap = new Map<Integer, String>();
        studentMap.put(1, 'Shreyansh');
        studentMap.put(2, 'Shivang');
        studentMap.put(3, 'Neha');
        studentMap.put(4, 'Nimish');
        System.debug(studentMap);


        // Create List of Accounts
        List<Account> accList = [SELECT Id, Name FROM Account LIMIT 2];
        // Convert List to Map
        Map<Id, Account> accIdMap = new Map<Id, Account>(accList);
        System.debug('The Account Map from List: ' + accIdMap);
        // Query directly into Map
        Map<Id, Account> accIdMap1 = new Map<Id, Account>(
            [SELECT Id, Name FROM Account LIMIT 2]
        );
        System.debug('The Account Map from SOQL: ' + accIdMap1);
        
        public class EnumExample {

    public enum Color {RED,GREEN,BLUE,BLACK,ORANGE }

    public static void displayName() {

        // Returns all enum values
        List<Color> colList = Color.values();
        System.debug(colList); // (RED, GREEN, BLUE, BLACK, ORANGE)

        // Position of BLUE in enum
        System.debug(Color.BLUE.ordinal()); // 2

        // Returns enum as String
        System.debug(Color.ORANGE.name()); // ORANGE

        // Compare with String
        System.debug('ORANGE'.equals(Color.ORANGE.name())); // true

        // Convert String to Enum
        Color blueColor = Color.valueOf('BLUE');
        System.debug(blueColor); // BLUE
    }
}
public class TypeConversion1 {
    public static void switchExample() {
        Integer i = 2;

        switch on i {
            when 1 {
                System.debug('When block 1');
            }
            when 2 {
                System.debug('When block 2');
            }
            when else {
                System.debug('Default block');
            }
        }
    }
}


public class DoWhileExample {

    public static void demo() {
        Integer i = 1;

        do {
            System.debug('Value of i: ' + i);
            i++;
        } while (i <= 11);
    }
}

public class ForLoopExample {

    public static void demo() {

        for (Integer i = 1,j = 0; i <= 5; i++) {
            System.debug('Value of i: ' + i);
            System.debug(i+1); 
        }
    }
       public static void forExamample2(){
           Integer[] myInts = new Integer[]{1,2,3,4,5,6,7,8,9,10};
               for(Integer i : myInts){
                   System.debug(i);
               }

    }
}*/
public class Sq{
    public static void squareAndCube(Integer numberr) {
        Integer square = numberr * numberr;
        Integer cube = numberr * numberr * numberr;
    }
}