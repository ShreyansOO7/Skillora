public class Covid19 {

    public Integer NumberOfPatientInCity = 0;
    public static Integer NumberOfPatientInCountry = 0;

    // Default Constructor
    public Covid19() {
        System.debug('Blank Constructor');
    }

    // Parameterized Constructor
    public Covid19(Integer numberOfPatient) {
        this.NumberOfPatientInCity = numberOfPatient;
        NumberOfPatientInCountry += numberOfPatient;
    }

    // Display Method
    public void display() {
        System.debug('Number of Cases in City: ' + this.NumberOfPatientInCity);
        System.debug('Number of Cases in Country: ' + NumberOfPatientInCountry);
        
    }
}