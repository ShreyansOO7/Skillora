public class apexProgram2 {

    public static void greaterNumber(Integer a, Integer b) {
        if (a > b) 
        {
            System.debug(a + ' is Greater');
        } 
        else if (b > a) 
        {
            System.debug(b + ' is Greater');
        } 
        else 
        {
            System.debug('Both are Equal');
        }
    
}
}