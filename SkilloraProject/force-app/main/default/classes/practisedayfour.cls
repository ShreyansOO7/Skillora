public class practisedayfour {
    // Q1. Print Table of a Number
    public static void printTable(Integer n) {
        for (Integer i = 1; i <= 10; i++) {
            System.debug(n + ' x ' + i + ' = ' + (n * i));
        }
    }
    // Q2. Sum of First N Numbers
    public static void sumOfFirstNNumbers(Integer n) {
        Integer sum = 0;
        for (Integer i = 1; i <= n; i++) {
            sum += i;
        }
       System.debug('Sum = ' + sum);
    }
    // Q3. Factorial of a Number
    public static void factorial(Integer n) {
        Integer fact = 1;
        for (Integer i = 1; i <= n; i++) {
            fact *= i;
        }
        System.debug('Factorial = ' + fact);
    }
    // Q4. Prime or Not
    public static void primeOrNot(Integer n) {
        Integer count = 0;
        for (Integer i = 1; i <= n; i++) {
            if (Math.mod(n, i) == 0) {
                count++;
            }
        }
        if (count == 2) {
            System.debug('Prime Number');
        } else {
            System.debug('Not Prime Number');
        }
    }
    // Q5. Prime Numbers Between 2 and N
    public static void primeNumbers(Integer n) {
        for (Integer i = 2; i <= n; i++) {
            Integer count = 0;
            for (Integer j = 1; j <= i; j++) {
                if (Math.mod(i, j) == 0) {
                    count++;
                }
            }
            if (count == 2) {
                System.debug(i);
            }
        }
    }
    // Q6. Fibonacci Series
    public static void fibonacciSeries(Integer n) {
        Integer first = 0;
        Integer second = 1;
        for (Integer i = 1; i <= n; i++) {
            System.debug(first);
            Integer next = first + second;
            first = second;
            second = next;
        }
    }
    // Q7. Sum of Series
    public static void sumOfSeries(Integer n) {
        Double sum = 0;
        for (Integer i = 1; i <= n; i++) {
            Integer fact = 1;
            for (Integer j = 1; j <= i + 1; j++) {
                fact *= j;
            }
            sum += (Double)i / fact;
        }
        System.debug('Sum = ' + sum);
    }
    // Q8. Number in Reverse Number
    public static void reverseInt(Integer num) {
        Integer reverse = 0;
        while(num > 0) {
            Integer digit = Math.mod(num, 10); 
            reverse = reverse * 10 + digit;
            num = num / 10;
        }
        System.debug('Reverse Number = ' + reverse);
    }
    // Q9. Calculator
    public static void calculator(Double a, Double b, String operator) {
        if (operator == '+') {
            System.debug(a + b);
        }
        else if (operator == '-') {
            System.debug(a - b);
        }
        else if (operator == '*') {
            System.debug(a * b);
        }
        else if (operator == '/') {
            System.debug(a / b);
        }
        else {
            System.debug('Invalid Operator');
        }
    }
    // Q10. Sum of List Elements
    public static void sumOfListElements() {
        List<Integer> numbers = new List<Integer>{10,20,30,40,50};
        Integer sum = 0;
        for (Integer num : numbers) {
            sum += num;
        }
        System.debug('Sum = ' + sum);
    }
}