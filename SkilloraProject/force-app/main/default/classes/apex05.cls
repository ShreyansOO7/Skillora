public class apex05 {
    public static void countingProducts() {
        Integer totalQuantity = 0;
        List<OpportunityLineItem> oliList = [ SELECT Quantity FROM OpportunityLineItem WHERE Opportunity.Account.Working_in__c INCLUDES ('ASIA') AND Opportunity.StageName = 'Closed Won' ];
        for (OpportunityLineItem oli : oliList) {
            totalQuantity += Integer.valueOf(oli.Quantity);
        }
        System.debug('Total Products Sold in ASIA = ' + totalQuantity);
    }
}