public class apexprogram4 {

    public static void sumEvenOdd(Integer a, Integer b) {
        Integer sum = a + b;

        if (Math.mod(sum, 2) == 0) 
        {
            System.debug('Sum = ' + sum + ' (Even)');
        } 
        else
        {
            System.debug('Sum = ' + sum + ' (Odd)');
        }
    
}
}