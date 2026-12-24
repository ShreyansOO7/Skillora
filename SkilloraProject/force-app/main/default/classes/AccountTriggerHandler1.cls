public class AccountTriggerHandler1 {
    public static void getOpportunityAmount(){
        Map<Id,Decimal> getAmountMap = new Map<Id,Decimal>();
        List<Opportunity> oppList = [select AccountId,Amount from opportunity where AccountId!=null];
        for(opportunity opp: oppList)
        {
            if(getAmountMap.containskey(opp.AccountId))
            {
                getAmountMap.put(opp.AccountId,getAmountMap.get(opp.AccountId)+opp.Amount);
            }
            else{
                getAmountMap.put(opp.AccountId,opp.Amount);
            }
        }
        System.debug(getAmountMap);
    }


    public static void creatingContact(List<Account> accList) {

        List<Contact> conList = new List<Contact>();

        for (Account acc : accList)
        {
            Contact c = new Contact();
                c.LastName = 'Primary Contacty';
                c.AccountId = acc.Id;
            conList.add(c);
        }

        if (!conList.isEmpty()) {
            insert conList;
        }
    }
}