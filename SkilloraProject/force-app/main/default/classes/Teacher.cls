public class Teacher extends Person {
    public Decimal salary;
    public String subject;
    public Teacher(String name, Date dob, Decimal salary, String subject) {
        super(name, dob);
        this.salary = salary;
        this.subject = subject;
    }
    public void displayTeacher() {
        displayPerson();
        System.debug('Salary : ' + salary);
        System.debug('Subject : ' + subject);
    }
}