@RestResource(urlMapping='/ApexFieldGenPrompt')
global with sharing class FieldGenCaller {

    /**
     * Generates an Einstein LLM response for a given Account record using a configured Prompt Template.
     *
     * The caller must supply the Account ID in the JSON request body:
     *   { "accountId": "001XXXXXXXXXXXX" }
     *
     * The Prompt Template ID is loaded from LLM_Config__mdt (DeveloperName = 'FieldGen').
     * The calling user must have read access to the specified Account record.
     *
     * Returns HTTP 400 for missing/invalid input, HTTP 403 for access denied,
     * HTTP 500 for missing configuration, and HTTP 200 on success.
     */
    @HttpGet
    global static void generateFieldPrompt() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        // Parse caller-supplied Account ID from query parameter or request body
        String accountId = req.params.get('accountId');
        if (String.isBlank(accountId)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error":"Missing required parameter: accountId"}');
            return;
        }

        // Validate that the accountId looks like a valid Salesforce ID
        if (!isValidSalesforceId(accountId)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error":"Invalid accountId format"}');
            return;
        }

        // Check that the calling user has read access to the Account object (FLS/CRUD check)
        if (!Schema.SObjectType.Account.isAccessible()) {
            res.statusCode = 403;
            res.responseBody = Blob.valueOf('{"error":"Access denied: insufficient permissions to read Account"}');
            return;
        }

        // Verify the calling user can read the specific Account record (enforces record-level security)
        List<Account> accounts = [
            SELECT Id, Name FROM Account WHERE Id = :accountId WITH USER_MODE LIMIT 1
        ];
        if (accounts.isEmpty()) {
            res.statusCode = 403;
            res.responseBody = Blob.valueOf('{"error":"Access denied: Account not found or not accessible"}');
            return;
        }

        // Load Prompt Template ID from Custom Metadata (never hardcoded in source)
        LLM_Config__mdt config = LLM_Config__mdt.getInstance('FieldGen');
        if (config == null || String.isBlank(config.PromptTemplateId__c)) {
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('{"error":"LLM configuration not found for FieldGen"}');
            return;
        }
        String promptTemplateId = config.PromptTemplateId__c;

        // Build prompt input using caller-supplied Account ID
        ConnectApi.EinsteinPromptTemplateGenerationsInput promptGenerationsInput =
            new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        promptGenerationsInput.isPreview = false;

        Map<String, ConnectApi.WrappedValue> valueMap = new Map<String, ConnectApi.WrappedValue>();

        ConnectApi.WrappedValue account1RecordIdWrappedValue = new ConnectApi.WrappedValue();
        Map<String, String> account1RecordIdMap = new Map<String, String>();
        account1RecordIdMap.put('id', accountId);
        account1RecordIdWrappedValue.value = account1RecordIdMap;
        valueMap.put('Input:Account', account1RecordIdWrappedValue);

        promptGenerationsInput.inputParams = valueMap;
        promptGenerationsInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
        promptGenerationsInput.additionalConfig.applicationName = 'PromptBuilderPreview';

        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsOutput =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(promptTemplateId, promptGenerationsInput);

        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(generationsOutput));
    }

    /**
     * Returns true if the given string resembles a valid 15- or 18-character Salesforce ID.
     */
    @TestVisible
    private static Boolean isValidSalesforceId(String idValue) {
        if (String.isBlank(idValue)) {
            return false;
        }
        String trimmed = idValue.trim();
        return (trimmed.length() == 15 || trimmed.length() == 18)
            && trimmed.isAlphanumeric();
    }
}
