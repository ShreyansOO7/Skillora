public class ApexProgramss {
    public static void areaOfCircle(Double radius) {
        Double area = 3.142 * radius * radius;
        System.debug('Area of Circle = ' + area);
    }
    public static void areaOfTriangle(Double base, Double height) {
        Double area = 0.5 * base * height;
        System.debug('Area of Triangle = ' + area);
    }
    public static void simpleInterest(Double principal, Double rate, Double timee) {
        Double si = (principal * rate * timee) / 100;
        System.debug('Simple Interest = ' + si);
    }
    public static void squareAndCube(Integer numberr) {
        Integer square = numberr * numberr;
        Integer cube = numberr * numberr * numberr;
        System.debug('Square = ' + square);
        System.debug('Cube = ' + cube);
    }
    public static void interchangeValues(Integer a, Integer b) {
        System.debug('Before Swapping');
        System.debug('A = ' + a);
        System.debug('B = ' + b);
        Integer temp = a;
        a = b;
        b = temp;
        System.debug('After Swapping');
        System.debug('A = ' + a);
        System.debug('B = ' + b);
    }
    public static void ascendingAndDescending(Integer a, Integer b, Integer c) {
        Integer temp;
        if (a > b) {
            temp = a;
            a = b;
            b = temp;
        }

        if (a > c) {
            temp = a;
            a = c;
            c = temp;
        }

        if (b > c) {
            temp = b;
            b = c;
            c = temp;
        }

        System.debug('Ascending Order = ' + a + ' ' + b + ' ' + c);
        System.debug('Descending Order = ' + c + ' ' + b + ' ' + a);
    }
    public static void studentGrade(Integer rollNo, Double sub1, Double sub2, Double sub3) {
        Double total = sub1 + sub2 + sub3;
        Double avg = total / 3;
        System.debug('Roll No = ' + rollNo);
        System.debug('Total = ' + total);
        System.debug('Average = ' + avg);
        if (avg >= 60) {
            System.debug('Grade A');
        } else if (avg >= 50) {
            System.debug('Grade B');
        } else if (avg >= 40) {
            System.debug('Grade C');
        } else {
            System.debug('Fail');
        }
    }
    public static void marriageEligibility(String gender, Integer age) {
        if ((gender == 'Male' && age >= 21) ||
            (gender == 'Female' && age >= 18)) {
            System.debug('Eligible for Marriage');
        } else {
            System.debug('Not Eligible for Marriage');
        }
    }
    public static void printNtoOne(Integer n) {
        do {
            System.debug(n);
            n--;
        } while (n >= 1);
    }
    public static void printOneToN(Integer n) {
        Integer i = 1;
        while (i <= n) {
            System.debug(i);
            i++;
        }
    }
}