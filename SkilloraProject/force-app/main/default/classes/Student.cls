public class Student extends Person {
    public Integer studentId;
    public Student(String name, Date dob, Integer studentId) {
        super(name, dob);
        this.studentId = studentId;
    }
    public void displayStudent() {
        displayPerson();
        System.debug('Student ID : ' + studentId);
    }
}