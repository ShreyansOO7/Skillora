public class apexpracdayone {

    public static void checkNumber(Integer n) {
        if (n > 0)
        {
            System.debug('Positive');
        } else if (n < 0) 
        {
            System.debug('Negative');
        } else 
        {
            System.debug('Zero');
        }
}
}