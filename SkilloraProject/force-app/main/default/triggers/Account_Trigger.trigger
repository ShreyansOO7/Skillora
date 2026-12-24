trigger Account_Trigger on Account (before insert) {
//Account newAccount = Trigger.new[0];
  //  newAccount.Type ='Prospect';
    //newAccount.NumberOfEmployees = 20;
    //newAccount.Active__c = 'yes';
    //newAccount.Rating = 'Hot';
   // if(Trigger.isInsert && Trigger.isBefore){
       // AccountTriggerHandler.beforeInsert(Trigger.new);
              //  AccountTriggerHandler.updateInsert(Trigger.new);
              if(Trigger.isInsert && Trigger.isBefore){
                     AccountTriggerHandler.createRelatedOpp(Trigger.new);
              

    }
}