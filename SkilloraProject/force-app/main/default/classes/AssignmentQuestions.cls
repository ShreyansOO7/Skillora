public class AssignmentQuestions {
    public static void numbers_from_1_to_100() {
        for (Integer i=1;i<=100;i++) {
            System.debug(i);
        }
    }
    public static void alternate_numbers () {
        for (Integer i=1;i<=99;i+=2) {
            System.debug(i);
        }
    }
    public static void alternate_num() {
        for (Integer i=0;i<=100;i+=2) {
            System.debug(i);
        }
    }
    public static void reversee() {
        for (Integer i=100;i>=0;i--) {
            System.debug(i);
        }
    }
    public static void skipping_numbers() {
        for (Integer i=100;i>=1;i-=3) {
            System.debug(i);
        }
    }
    public static Integer Even_Number(Integer num) {
        if (Math.mod(num,2)==0) {
            return 2;
        }
        return 1;
    }
    public static Integer Odd_Number(Integer num) {
        if (Math.mod(num,2)!=0) {
            return 2;
        }
        return 1;
    }
    public static Integer Last_Digit(Integer num) {
        return  Math.abs(Math.mod(num,10));
    }
    public static void totalAndAverage(Integer rollNo, Double sub1, Double sub2, Double sub3) {
        Double total = sub1 + sub2 + sub3;
        Double average = total / 3;

        System.debug('Roll No = ' + rollNo);
        System.debug('Total = ' + total);
        System.debug('Average = ' + average);
    }
    public static void largestNumber(Integer num1, Integer num2) {

        if (num1 > num2) {
            System.debug(num1 + ' is Largest');
        } else if (num2 > num1) {
            System.debug(num2 + ' is Largest');
        } else {
            System.debug('Both Numbers are Equal');
        }
    }
    public static void positiveOrNegative(Integer numberr) {

        if (numberr > 0) {
            System.debug('Positive Number');
        } else if (numberr < 0) {
            System.debug('Negative Number');
        } else {
            System.debug('Number is Zero');
        }
    }
    public static void compareWithTen(Integer numberr) {

        if (numberr > 10) {
            System.debug('Greater than 10');
        } else if (numberr < 10) {
            System.debug('Less than 10');
        } else {
            System.debug('Equal to 10');
        }
    }
    public static void evenOrOdd(Integer numberr) {

        if (Math.mod(numberr, 2) == 0) {
            System.debug('Even Number');
        } else {
            System.debug('Odd Number');
        }
    }
}