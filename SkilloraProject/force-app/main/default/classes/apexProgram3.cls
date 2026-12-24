public class apexProgram3 {

    public static void evenOdd(Integer n) {
        Integer p = Math.mod(n,2);
        if(p==0) {
            System.debug('Even');
        }
        else {
            System.debug('Odd');
        }
    
}
}