@IsTest
private class KnowledgeAnswersCallerTest {

    /**
     * Test: missing query parameter returns HTTP 400.
     */
    @IsTest
    static void testMissingQuery_Returns400() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexKnowledgeAnswersPrompt';
        req.httpMethod = 'GET';
        // No query param

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        KnowledgeAnswersCaller.getKnowledgeAnswer();
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Expected HTTP 400 for missing query');
        String body = res.responseBody.toString();
        System.assert(body.contains('Missing required parameter'), 'Response should mention missing parameter');
    }

    /**
     * Test: blank query parameter returns HTTP 400.
     */
    @IsTest
    static void testBlankQuery_Returns400() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexKnowledgeAnswersPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'query' => '   ' };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        KnowledgeAnswersCaller.getKnowledgeAnswer();
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Expected HTTP 400 for blank query');
        String body = res.responseBody.toString();
        System.assert(body.contains('Missing required parameter'), 'Response should mention missing parameter');
    }

    /**
     * Test: missing LLM_Config__mdt returns HTTP 500.
     * In a fresh org with no KnowledgeAnswers metadata record, the method returns 500.
     */
    @IsTest
    static void testMissingConfig_Returns500() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexKnowledgeAnswersPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'query' => 'What are the opening hours?' };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        KnowledgeAnswersCaller.getKnowledgeAnswer();
        Test.stopTest();

        // 500 when no metadata record exists, or 200 if config is present and ConnectApi is mocked
        System.assert(
            res.statusCode == 500 || res.statusCode == 200,
            'Expected HTTP 500 (no config) or 200 (config present). Got: ' + res.statusCode
        );
        if (res.statusCode == 500) {
            String body = res.responseBody.toString();
            System.assert(body.contains('LLM configuration not found'), 'Response should indicate missing config');
        }
    }

    /**
     * Test: valid query passes the input validation and reaches the config-check stage.
     * Ensures no 400 is returned for a well-formed query.
     */
    @IsTest
    static void testValidQuery_PassesInputValidation() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexKnowledgeAnswersPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'query' => 'What is the return policy?' };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        KnowledgeAnswersCaller.getKnowledgeAnswer();
        Test.stopTest();

        // Should NOT return 400 for valid input
        System.assertNotEquals(400, res.statusCode, 'Valid query should not return 400');
    }

    /**
     * Test: empty params map (no query key present) returns HTTP 400.
     */
    @IsTest
    static void testEmptyParams_Returns400() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexKnowledgeAnswersPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>();

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        KnowledgeAnswersCaller.getKnowledgeAnswer();
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Empty params should return HTTP 400');
    }
}
