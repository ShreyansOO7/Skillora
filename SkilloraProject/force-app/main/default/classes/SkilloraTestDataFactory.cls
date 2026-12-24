@IsTest
public class SkilloraTestDataFactory {

    public static Skill__c createSkill(String name, String category) {
        Skill__c s = new Skill__c(
            Name = name,
            Category__c = category,
            Status__c = 'Active'
        );
        insert s;
        return s;
    }

    public static Developer__c createDeveloper(
        String name,
        String email,
        String profileStatus,
        String availability,
        String expLevel,
        Decimal yearsExp,
        Decimal rating
    ) {
        Developer__c d = new Developer__c(
            Name = name,
            Email__c = email,
            Profile_Status__c = profileStatus,
            Availability__c = availability,
            Experience_Level__c = expLevel,
            Years_of_Experience__c = yearsExp,
            Rating__c = rating
        );
        insert d;
        return [
            SELECT Id, Name, Developer_ID__c, Email__c, Profile_Status__c,
                   Availability__c, Experience_Level__c, Years_of_Experience__c, Rating__c
            FROM Developer__c
            WHERE Id = :d.Id
        ];
    }

    public static Developer_Skill__c addDeveloperSkill(
        Id devId,
        Id skillId,
        String expLevel,
        Decimal yearsExp,
        Boolean certified
    ) {
        Developer_Skill__c ds = new Developer_Skill__c(
            Developer__c = devId,
            Skill__c = skillId,
            Experience_Level__c = expLevel,
            Years_of_Experience__c = yearsExp,
            Certified__c = certified
        );
        insert ds;
        return ds;
    }

    public static Project__c createProject(
        String name,
        String status,
        Decimal teamSize,
        Date startDate,
        Date deadline,
        String category
    ) {
        Project__c p = new Project__c(
            Name = name,
            Description__c = 'Test project description for ' + name,
            Status__c = status,
            Team_Size__c = teamSize,
            Start_Date__c = startDate,
            Deadline__c = deadline,
            Category__c = category,
            Priority__c = 'High'
        );
        insert p;
        return p;
    }

    public static Project_Skill__c addProjectSkill(
        Id projectId,
        Id skillId,
        String reqLevel,
        Decimal minExp,
        Decimal weight
    ) {
        Project_Skill__c ps = new Project_Skill__c(
            Project__c = projectId,
            Skill__c = skillId,
            Required_Level__c = reqLevel,
            Minimum_Experience__c = minExp,
            Priority__c = 'High',
            Weight__c = weight
        );
        insert ps;
        return ps;
    }

    public static void resetAllHandlerStates() {
        SkilloraEmailNotification.resetTestState();
        SkilloraApplicationHandler.resetTestState();
        SkilloraProjectAllocationHandler.resetTestState();
    }
}
