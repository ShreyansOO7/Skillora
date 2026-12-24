public class pattern {

    public static void leftside() {

        for (Integer i = 1; i <= 5; i++) {

            String pattern = '';

            for (Integer j =5; j >= i; j--) {
                pattern += '* ';
            }

            System.debug(pattern);
        }
    }
    public static void rightside() {
        Integer r=5;
        for (Integer i=1;i<=r;i++) {
            String pattern = '';
            for (Integer j=1;j<=r-i;j++) {
                pattern += ' ';
            }
            for (Integer k=1;k<=i;k++) {
                pattern+='* ';
            }
            System.debug(pattern);
        }
    }
    public static void rightspace() {
        Integer ro=5;
        for (Integer i=1;i<=ro;i++) {
            String pattern='';
            for (Integer j=1;j<=ro-i;j++) {
                pattern += ' ';
            }
            for (Integer k = 1; k <= i; k++) {
                pattern += '*';
            }
            System.debug(pattern);
        }
    }

}