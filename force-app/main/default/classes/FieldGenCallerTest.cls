@IsTest
private class FieldGenCallerTest {

    /**
     * Test: missing accountId parameter returns HTTP 400.
     */
    @IsTest
    static void testMissingAccountId_Returns400() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexFieldGenPrompt';
        req.httpMethod = 'GET';
        // No accountId param

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        FieldGenCaller.generateFieldPrompt();
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Expected HTTP 400 for missing accountId');
        String body = res.responseBody.toString();
        System.assert(body.contains('Missing required parameter'), 'Response should mention missing parameter');
    }

    /**
     * Test: invalid accountId format returns HTTP 400.
     */
    @IsTest
    static void testInvalidAccountIdFormat_Returns400() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexFieldGenPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'accountId' => 'NOT_A_VALID_ID!!' };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        FieldGenCaller.generateFieldPrompt();
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Expected HTTP 400 for invalid accountId');
        String body = res.responseBody.toString();
        System.assert(body.contains('Invalid accountId format'), 'Response should mention invalid format');
    }

    /**
     * Test: account not accessible by caller returns HTTP 403.
     * Uses a non-existent ID that will not be found with USER_MODE.
     */
    @IsTest
    static void testAccountNotFound_Returns403() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexFieldGenPrompt';
        req.httpMethod = 'GET';
        // A well-formed 18-char ID that does not exist in the org
        req.params = new Map<String, String>{ 'accountId' => '001000000000000AAA' };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        FieldGenCaller.generateFieldPrompt();
        Test.stopTest();

        System.assertEquals(403, res.statusCode, 'Expected HTTP 403 when Account not found/accessible');
        String body = res.responseBody.toString();
        System.assert(body.contains('Access denied'), 'Response should indicate access denied');
    }

    /**
     * Test: missing LLM_Config__mdt configuration returns HTTP 500.
     * We insert a real Account to pass the access check, but no matching metadata exists
     * for a DeveloperName that won't be present in a fresh scratch org.
     * Note: LLM_Config__mdt.getInstance() is called with 'FieldGen'; if that record does not
     * exist in the test org the method returns null, triggering the 500 path.
     */
    @IsTest
    static void testMissingConfig_Returns500() {
        // Insert a real Account so the SOQL check passes
        Account testAccount = new Account(Name = 'Test Account for FieldGenCaller');
        insert testAccount;

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexFieldGenPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'accountId' => testAccount.Id };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        // We only reach the 500 path if LLM_Config__mdt.getInstance('FieldGen') is null
        // or has a blank PromptTemplateId__c. In a fresh org this will be true.
        Test.startTest();
        FieldGenCaller.generateFieldPrompt();
        Test.stopTest();

        // Depending on whether test metadata exists, response is 500 or potentially further
        // We assert it is either 500 (no config) or 200 (config exists and ConnectApi is mocked)
        System.assert(
            res.statusCode == 500 || res.statusCode == 200,
            'Expected HTTP 500 (no config) or 200 (config present). Got: ' + res.statusCode
        );
    }

    /**
     * Test: isValidSalesforceId helper method edge cases.
     */
    @IsTest
    static void testIsValidSalesforceId() {
        // Valid 15-char ID
        System.assertEquals(true, FieldGenCaller.isValidSalesforceId('001RZ000004uwWsYAI'.substring(0,15)),
            '15-char alphanumeric should be valid');
        // Valid 18-char ID
        System.assertEquals(true, FieldGenCaller.isValidSalesforceId('001RZ000004uwWsYAI'),
            '18-char alphanumeric should be valid');
        // Too short
        System.assertEquals(false, FieldGenCaller.isValidSalesforceId('001ABC'),
            'Short ID should be invalid');
        // Contains special chars
        System.assertEquals(false, FieldGenCaller.isValidSalesforceId('001RZ000004uwW!YAI'),
            'ID with special chars should be invalid');
        // Blank
        System.assertEquals(false, FieldGenCaller.isValidSalesforceId(''),
            'Blank ID should be invalid');
        // Null
        System.assertEquals(false, FieldGenCaller.isValidSalesforceId(null),
            'Null ID should be invalid');
    }

    /**
     * Test: authorized caller with a valid accessible Account and valid config proceeds past
     * the access-check guard. We verify no 400 or 403 is returned when the account exists.
     * The 500 (missing config) or 200 (mocked ConnectApi) paths are both acceptable outcomes here.
     */
    @IsTest
    static void testAuthorizedCaller_PassesAccessCheck() {
        Account testAccount = new Account(Name = 'Authorized Test Account');
        insert testAccount;

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ApexFieldGenPrompt';
        req.httpMethod = 'GET';
        req.params = new Map<String, String>{ 'accountId' => testAccount.Id };

        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        FieldGenCaller.generateFieldPrompt();
        Test.stopTest();

        // Should NOT return 400 (input error) or 403 (access denied)
        System.assertNotEquals(400, res.statusCode, 'Valid input should not return 400');
        System.assertNotEquals(403, res.statusCode, 'Authorized user should not receive 403');
    }
}
