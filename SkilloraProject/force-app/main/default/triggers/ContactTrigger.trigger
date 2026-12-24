trigger ContactTrigger on Contact (before insert) {
    for(Contact con : Trigger.new) {
        if(String.isBlank(con.Department)) {
            con.Department = 'Sales';
        }
    }
}