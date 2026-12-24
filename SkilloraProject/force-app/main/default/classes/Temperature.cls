public class Temperature {
    public static void fahtoCel(Decimal f) {
        Decimal c =(f-32)*5/9;
        System.debug('Temperature in Celsius = ' + c);
    }
}