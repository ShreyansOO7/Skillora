public class SkilloraProjectTaskSeeder {

    public static void createProjectTasks() {

        // Existing Projects
        Map<String, Project__c> projectMap = new Map<String, Project__c>();

        for (Project__c p : [
            SELECT Id, Name
            FROM Project__c
            WHERE Name IN (
                'AI Resume Analyzer',
                'E-Commerce Platform',
                'School Management System',
                'Food Ordering System',
                'Hospital Management System',
                'Online Examination System',
                'Job Portal',
                'Expense Tracker',
                'Inventory Management',
                'Learning Management System',
                'Task Management App',
                'Customer Support Portal',
                'Travel Booking System',
                'Banking Service Portal',
                'Event Management Platform',
                'Procurement Management System'
            )
        ]) {
            projectMap.put(p.Name, p);
        }

        // Existing Developers
        Map<String, Developer__c> developerMap =
            new Map<String, Developer__c>();

        for (Developer__c d : [
            SELECT Id, Name
            FROM Developer__c
        ]) {
            if (!developerMap.containsKey(d.Name)) {
                developerMap.put(d.Name, d);
            }
        }

        List<Project_Task__c> tasks = new List<Project_Task__c>();

        List<String> projects = new List<String>{
            'AI Resume Analyzer',
            'E-Commerce Platform',
            'School Management System',
            'Food Ordering System',
            'Hospital Management System',
            'Online Examination System',
            'Job Portal',
            'Expense Tracker',
            'Inventory Management',
            'Learning Management System',
            'Task Management App',
            'Customer Support Portal',
            'Travel Booking System',
            'Banking Service Portal',
            'Event Management Platform',
            'Procurement Management System'
        };

        List<String> developers = new List<String>{
            'Shreyans Sharma',
            'Riya Sharma',
            'Aditya Kumar',
            'Simran Kaur',
            'Ananya Gupta',
            'Vivek Mishra',
            'Aditya Kumar',
            'Vivek Mishra',
            'Manish Kumar',
            'Rohan Gupta',
            'Nikhil Sharma',
            'Mohit Singh',
            'Kavya Singh',
            'Aditya Kumar',
            'Tanya Agarwal',
            'Shreyans Sharma'
        };

        List<String> statuses = new List<String>{
            'Completed',
            'In Progress',
            'Not Started',
            'In Progress'
        };

        List<String> priorities = new List<String>{
            'High',
            'Medium',
            'High',
            'Medium'
        };

        for (Integer i = 0; i < projects.size(); i++) {

            String projectName = projects[i];
            String developerName = developers[i];

            if (!projectMap.containsKey(projectName)) {
                System.debug(
                    'Project not found: ' + projectName
                );
                continue;
            }

            if (!developerMap.containsKey(developerName)) {
                System.debug(
                    'Developer not found: ' + developerName
                );
                continue;
            }

            Project__c projectRecord =
                projectMap.get(projectName);

            Developer__c developerRecord =
                developerMap.get(developerName);

            Project_Task__c task =
                new Project_Task__c();

            // Name
            task.Name = projectName;

            // Required Project relationship
            task.Project__c = projectRecord.Id;

            // Required Developer relationship
            task.Assigned_Developer__c =
                developerRecord.Id;

            // Status
            task.Status__c =
                statuses[Math.mod(i, statuses.size())];

            // Priority
            task.Priority__c =
                priorities[Math.mod(i, priorities.size())];

            // Random-ish dates
            Date startDate =
                Date.newInstance(
                    2026,
                    8,
                    1
                ).addDays(i * 2);

            Date dueDate =
                startDate.addDays(
                    15 + Math.mod(i, 12)
                );

            task.Start_Date__c = startDate;
            task.Due_Date__c = dueDate;

            // Completion
            if (task.Status__c == 'Completed') {
                task.Completion__c = 100;
            }
            else if (task.Status__c == 'Not Started') {
                task.Completion__c = 0;
            }
            else {
                task.Completion__c =
                    50 + Math.mod(i * 3, 35);
            }

            tasks.add(task);
        }

        if (!tasks.isEmpty()) {
            insert tasks;
        }

        System.debug(
            'Project Tasks created: ' + tasks.size()
        );
    }
}