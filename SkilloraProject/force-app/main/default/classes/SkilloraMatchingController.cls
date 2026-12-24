public with sharing class SkilloraMatchingController {

    @AuraEnabled(cacheable=true)
    public static List<DeveloperMatch> getMatches(Id projectId) {
        if (projectId == null) {
            return new List<DeveloperMatch>();
        }
        Map<Id, List<DeveloperMatch>> bulkResult = getMatchesByProject(new Set<Id>{ projectId });
        return bulkResult.containsKey(projectId)
            ? bulkResult.get(projectId)
            : new List<DeveloperMatch>();
    }

    /**
     * Bulkified skill-based matching for one or more projects.
     * Single SOQL per object — governor-limit safe for triggers and batch processes.
     */
    public static Map<Id, List<DeveloperMatch>> getMatchesByProject(Set<Id> projectIds) {
        Map<Id, List<DeveloperMatch>> resultsByProject = new Map<Id, List<DeveloperMatch>>();
        if (projectIds == null || projectIds.isEmpty()) {
            return resultsByProject;
        }

        // 1. Load Project Skills for all requested projects
        Map<Id, List<Project_Skill__c>> skillsByProject = new Map<Id, List<Project_Skill__c>>();
        Set<Id> allRequiredSkillIds = new Set<Id>();

        for (Project_Skill__c ps : [
            SELECT Id,
                   Project__c,
                   Skill__c,
                   Skill__r.Name,
                   Required_Level__c,
                   Minimum_Experience__c,
                   Priority__c,
                   Weight__c
            FROM Project_Skill__c
            WHERE Project__c IN :projectIds
            AND Skill__c != null
        ]) {
            if (!skillsByProject.containsKey(ps.Project__c)) {
                skillsByProject.put(ps.Project__c, new List<Project_Skill__c>());
            }
            skillsByProject.get(ps.Project__c).add(ps);
            allRequiredSkillIds.add(ps.Skill__c);
        }

        if (allRequiredSkillIds.isEmpty()) {
            for (Id pId : projectIds) {
                resultsByProject.put(pId, new List<DeveloperMatch>());
            }
            return resultsByProject;
        }

        // 2. Load all Active developers (inactive developers are excluded from new assignments)
        List<Developer__c> developers = [
            SELECT Id,
                   Name,
                   Developer_ID__c,
                   Email__c,
                   Experience_Level__c,
                   Years_of_Experience__c,
                   Availability__c,
                   Profile_Status__c,
                   Rating__c
            FROM Developer__c
            WHERE Profile_Status__c = 'Active'
            ORDER BY Rating__c DESC NULLS LAST, Years_of_Experience__c DESC NULLS LAST
        ];

        Set<Id> developerIds = new Set<Id>();
        for (Developer__c dev : developers) {
            developerIds.add(dev.Id);
        }

        // 3. Load ongoing project assignments in bulk
        Map<Id, Set<Id>> ongoingMap = SkilloraAvailabilityService.getOngoingProjectIdsByDeveloper(developerIds);

        // 4. Load matching Developer_Skill__c records using direct API names
        Map<Id, Map<Id, Developer_Skill__c>> devSkillMap = new Map<Id, Map<Id, Developer_Skill__c>>();
        for (Developer_Skill__c ds : [
            SELECT Id,
                   Developer__c,
                   Skill__c,
                   Experience_Level__c,
                   Years_of_Experience__c,
                   Certified__c
            FROM Developer_Skill__c
            WHERE Skill__c IN :allRequiredSkillIds
            AND Developer__c IN :developerIds
        ]) {
            if (!devSkillMap.containsKey(ds.Developer__c)) {
                devSkillMap.put(ds.Developer__c, new Map<Id, Developer_Skill__c>());
            }
            devSkillMap.get(ds.Developer__c).put(ds.Skill__c, ds);
        }

        // 5. Score developers per project
        for (Id projectId : projectIds) {
            List<DeveloperMatch> matches = new List<DeveloperMatch>();
            List<Project_Skill__c> projectSkills = skillsByProject.get(projectId);

            if (projectSkills == null || projectSkills.isEmpty()) {
                resultsByProject.put(projectId, matches);
                continue;
            }

            for (Developer__c dev : developers) {
                Map<Id, Developer_Skill__c> actualSkills = devSkillMap.get(dev.Id);
                Decimal totalWeight = 0;
                Decimal achievedWeight = 0;
                Integer matchedSkills = 0;
                List<String> matchedSkillNames = new List<String>();

                for (Project_Skill__c req : projectSkills) {
                    Decimal weight = (req.Weight__c == null || req.Weight__c <= 0) ? 1 : req.Weight__c;
                    totalWeight += weight;

                    if (actualSkills != null && actualSkills.containsKey(req.Skill__c)) {
                        Developer_Skill__c ds = actualSkills.get(req.Skill__c);
                        matchedSkills++;
                        if (req.Skill__r != null && String.isNotBlank(req.Skill__r.Name)) {
                            matchedSkillNames.add(req.Skill__r.Name);
                        }

                        Decimal score = calculateSkillScore(ds.Experience_Level__c, req.Required_Level__c);

                        // Experience factor: skill years if present, otherwise profile years
                        Decimal actualExp = ds.Years_of_Experience__c != null
                            ? ds.Years_of_Experience__c
                            : dev.Years_of_Experience__c;
                        if (req.Minimum_Experience__c != null && req.Minimum_Experience__c > 0) {
                            if (actualExp == null || actualExp < req.Minimum_Experience__c) {
                                score *= 0.75;
                            }
                        }

                        // Small certification bonus (capped at 1.0)
                        if (ds.Certified__c == true) {
                            score = Math.min(1.0, score + 0.05);
                        }

                        achievedWeight += weight * score;
                    }
                }

                // Compute final score: NEVER award availability bonus if 0 skills matched
                Decimal matchScore = 0;
                if (matchedSkills > 0 && totalWeight > 0) {
                    matchScore = (achievedWeight / totalWeight) * 100;
                    if (dev.Availability__c == 'Available') {
                        matchScore += 5;
                    }
                    if (matchScore > 100) {
                        matchScore = 100;
                    }
                }

                // Determine ongoing project status excluding the current project
                Boolean hasOngoingOther = false;
                if (ongoingMap.containsKey(dev.Id)) {
                    for (Id ongoingProjId : ongoingMap.get(dev.Id)) {
                        if (ongoingProjId != projectId) {
                            hasOngoingOther = true;
                            break;
                        }
                    }
                }

                Boolean isEligible = true;
                List<String> reasons = new List<String>();

                if (dev.Profile_Status__c != 'Active') {
                    isEligible = false;
                    reasons.add('Profile is not Active');
                }
                if (dev.Availability__c != 'Available') {
                    isEligible = false;
                    reasons.add('Developer is ' + (dev.Availability__c == null ? 'Unavailable' : dev.Availability__c));
                }
                if (hasOngoingOther) {
                    isEligible = false;
                    reasons.add('Assigned to another ongoing project');
                }
                if (matchedSkills == 0) {
                    isEligible = false;
                    reasons.add('No matching required skills');
                }

                DeveloperMatch m = new DeveloperMatch();
                m.developerId = dev.Id;
                m.developerCode = dev.Developer_ID__c;
                m.developerName = dev.Name;
                m.email = dev.Email__c;
                m.experienceLevel = dev.Experience_Level__c;
                m.yearsOfExperience = dev.Years_of_Experience__c;
                m.availability = dev.Availability__c;
                m.profileStatus = dev.Profile_Status__c;
                m.rating = dev.Rating__c;
                m.matchScore = matchScore.setScale(2);
                m.matchedSkills = matchedSkills;
                m.requiredSkills = projectSkills.size();
                m.matchedSkillNames = String.join(matchedSkillNames, ', ');
                m.hasOngoingProject = hasOngoingOther;
                m.isEligible = isEligible;
                m.ineligibilityReason = String.join(reasons, '; ');
                matches.add(m);
            }

            matches.sort(new MatchComparator());
            resultsByProject.put(projectId, matches);
        }

        return resultsByProject;
    }

    /**
     * Convenience map of DeveloperId -> MatchScore for a single set of project/developer pairs.
     */
    public static Map<String, Decimal> getScoreMap(Set<Id> projectIds) {
        Map<String, Decimal> scoreMap = new Map<String, Decimal>();
        Map<Id, List<DeveloperMatch>> byProj = getMatchesByProject(projectIds);
        for (Id pId : byProj.keySet()) {
            for (DeveloperMatch m : byProj.get(pId)) {
                scoreMap.put(pId + '-' + m.developerId, m.matchScore);
            }
        }
        return scoreMap;
    }

    private static Decimal calculateSkillScore(String actualLevel, String requiredLevel) {
        Integer actual = levelValue(actualLevel);
        Integer required = levelValue(requiredLevel);

        if (required == 0) {
            return 1.0;
        }
        if (actual >= required) {
            return 1.0;
        }
        if (actual == required - 1) {
            return 0.75;
        }
        if (actual == required - 2) {
            return 0.50;
        }
        return 0.25;
    }

    private static Integer levelValue(String level) {
        if (String.isBlank(level)) {
            return 0;
        }
        String value = level.trim().toLowerCase();
        if (value == 'beginner')     return 1;
        if (value == 'intermediate') return 2;
        if (value == 'advanced')     return 3;
        if (value == 'expert')       return 4;
        return 0;
    }

    public class DeveloperMatch {
        @AuraEnabled public Id developerId;
        @AuraEnabled public String developerCode;
        @AuraEnabled public String developerName;
        @AuraEnabled public String email;
        @AuraEnabled public String experienceLevel;
        @AuraEnabled public Decimal yearsOfExperience;
        @AuraEnabled public String availability;
        @AuraEnabled public String profileStatus;
        @AuraEnabled public Decimal rating;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public Integer matchedSkills;
        @AuraEnabled public Integer requiredSkills;
        @AuraEnabled public String matchedSkillNames;
        @AuraEnabled public Boolean hasOngoingProject;
        @AuraEnabled public Boolean isEligible;
        @AuraEnabled public String ineligibilityReason;
    }

    public class MatchComparator implements Comparator<DeveloperMatch> {
        public Integer compare(DeveloperMatch a, DeveloperMatch b) {
            Decimal scoreA = a.matchScore == null ? 0 : a.matchScore;
            Decimal scoreB = b.matchScore == null ? 0 : b.matchScore;
            if (scoreA != scoreB) {
                return scoreA > scoreB ? -1 : 1;
            }
            Decimal ratingA = a.rating == null ? 0 : a.rating;
            Decimal ratingB = b.rating == null ? 0 : b.rating;
            if (ratingA != ratingB) {
                return ratingA > ratingB ? -1 : 1;
            }
            Decimal expA = a.yearsOfExperience == null ? 0 : a.yearsOfExperience;
            Decimal expB = b.yearsOfExperience == null ? 0 : b.yearsOfExperience;
            if (expA != expB) {
                return expA > expB ? -1 : 1;
            }
            return 0;
        }
    }
}
