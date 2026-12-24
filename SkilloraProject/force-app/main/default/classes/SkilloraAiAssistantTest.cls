@IsTest
private class SkilloraAiAssistantTest {

    private class MockLlmHttp implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"choices":[{"message":{"content":"Mocked LLM response grounded in live Skillora data."}}]}');
            return res;
        }
    }

    @IsTest
    static void testAssistantIntentsAndLiveData() {
        SkilloraTestDataFactory.resetAllHandlerStates();

        Skill__c s = SkilloraTestDataFactory.createSkill('GraphQL', 'Backend');
        Developer__c dev = SkilloraTestDataFactory.createDeveloper(
            'AI Test Dev', 'aidev@skillora-test.com', 'Active', 'Available', 'Advanced', 4, 4.9
        );
        SkilloraTestDataFactory.addDeveloperSkill(dev.Id, s.Id, 'Advanced', 4, true);

        Project__c proj = SkilloraTestDataFactory.createProject(
            'AI GraphQL Platform', 'Open', 2, Date.today(), Date.today().addDays(15), 'Web Development'
        );
        SkilloraTestDataFactory.addProjectSkill(proj.Id, s.Id, 'Intermediate', 2, 100);

        Test.startTest();
        SkilloraAiAssistantController.AiConfigStatus cfg = SkilloraAiAssistantController.getAiConfigurationStatus();
        System.assertEquals(false, cfg.externalAiConfigured);
        System.assert(SkilloraAiAssistantController.getSuggestedQuestions(true).size() >= 5);
        System.assert(SkilloraAiAssistantController.getSuggestedQuestions(false).size() >= 5);

        System.assertEquals('FCFS Allocation', SkilloraAiAssistantController.askAssistant('How does FCFS allocation work?', 'home', dev.Id).topic);
        System.assertEquals('Skill Matching', SkilloraAiAssistantController.askAssistant('How does match score work?', 'home', dev.Id).topic);
        System.assertEquals('Live Analytics', SkilloraAiAssistantController.askAssistant('Show live dashboard statistics', 'home', dev.Id).topic);
        System.assertEquals('Notification Diagnostics', SkilloraAiAssistantController.askAssistant('Why am I not receiving project notifications?', 'portal', dev.Id).topic);
        System.assertEquals('Email Logs', SkilloraAiAssistantController.askAssistant('Check email log status', 'home', dev.Id).topic);
        System.assertEquals('Deadlines', SkilloraAiAssistantController.askAssistant('Show overdue deadlines', 'home', dev.Id).topic);
        System.assertEquals('Project Matching', SkilloraAiAssistantController.askAssistant('Find matching projects for my skills', 'portal', dev.Id).topic);
        System.assertEquals('My Skills', SkilloraAiAssistantController.askAssistant('What skills are on my profile?', 'portal', dev.Id).topic);
        System.assertEquals('Skills Management', SkilloraAiAssistantController.askAssistant('How to add skills?', 'portal', dev.Id).topic);
        System.assertEquals('My Work', SkilloraAiAssistantController.askAssistant('Check my assigned projects and tasks', 'portal', dev.Id).topic);
        System.assertEquals('Teams & Tasks', SkilloraAiAssistantController.askAssistant('How to manage teams and project tasks?', 'home', dev.Id).topic);
        System.assertEquals('Developer Onboarding', SkilloraAiAssistantController.askAssistant('How to register as a developer?', 'home', dev.Id).topic);
        System.assertEquals('Project Setup', SkilloraAiAssistantController.askAssistant('How to create project required skills?', 'home', dev.Id).topic);
        System.assertEquals('Availability', SkilloraAiAssistantController.askAssistant('How does availability work?', 'portal', dev.Id).topic);
        System.assertEquals('Troubleshooting', SkilloraAiAssistantController.askAssistant('Explain common Skillora error', 'home', dev.Id).topic);

        SkilloraAiAssistantController.AiResponse fallback =
            SkilloraAiAssistantController.askAssistant('What is the weather on Mars tomorrow?', 'home', dev.Id);
        System.assertEquals(false, fallback.confident, 'Out-of-scope question must return low-confidence fallback.');
        Test.stopTest();
    }

    @IsTest
    static void testExternalNamedCredentialCalloutPath() {
        Skillora_AI_Setting__mdt mockCfg = (Skillora_AI_Setting__mdt) JSON.deserialize(
            '{"DeveloperName":"Default","Named_Credential__c":"Skillora_LLM_NC","Endpoint_Path__c":"/v1/chat/completions","Model_Name__c":"gpt-4o-mini","Is_Active__c":true}',
            Skillora_AI_Setting__mdt.class
        );
        SkilloraAiAssistantController.testSettingsOverride = new List<Skillora_AI_Setting__mdt>{ mockCfg };
        Test.setMock(HttpCalloutMock.class, new MockLlmHttp());

        Test.startTest();
        SkilloraAiAssistantController.AiConfigStatus cfg = SkilloraAiAssistantController.getAiConfigurationStatus();
        System.assertEquals(true, cfg.externalAiConfigured);

        SkilloraAiAssistantController.AiResponse resp =
            SkilloraAiAssistantController.askAssistant('How does FCFS allocation work?', 'home', null);
        System.assert(resp.answer.contains('Mocked LLM response'));
        System.assertEquals('External LLM (Named Credential)', resp.sourceMode);
        Test.stopTest();
    }
}
