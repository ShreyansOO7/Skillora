public virtual class Person {
    public String name;
    public Date dateOfBirth;
    public Person(String name, Date dob) {
        this.name = name;
        this.dateOfBirth = dob;
    }
    public void displayPerson() {
        System.debug('Name : ' + name);
        System.debug('Date of Birth : ' + dateOfBirth);
    }
}