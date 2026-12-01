@RestResource(urlMapping='/ApexKnowledgeAnswersPrompt')
global with sharing class KnowledgeAnswersCaller {

    /**
     * Retrieves a Knowledge-grounded Einstein LLM answer for a caller-supplied query.
     *
     * The caller must supply the query string as a URL parameter:
     *   GET /services/apex/ApexKnowledgeAnswersPrompt?query=<url-encoded-question>
     *
     * The Knowledge retriever/data source ID is loaded from LLM_Config__mdt (DeveloperName = 'KnowledgeAnswers').
     * No hardcoded query strings or retriever IDs exist in source code.
     *
     * Returns HTTP 400 for missing/blank query, HTTP 500 for missing configuration,
     * and HTTP 200 on success.
     */
    @HttpGet
    global static void getKnowledgeAnswer() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        // Require caller-supplied query string
        String query = req.params.get('query');
        if (String.isBlank(query)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error":"Missing required parameter: query"}');
            return;
        }

        // Load retriever ID from Custom Metadata (never hardcoded in source)
        LLM_Config__mdt config = LLM_Config__mdt.getInstance('KnowledgeAnswers');
        if (config == null || String.isBlank(config.KnowledgeRetrieverId__c)) {
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('{"error":"LLM configuration not found for KnowledgeAnswers"}');
            return;
        }
        String retrieverId = config.KnowledgeRetrieverId__c;

        // Build prompt input using caller-supplied query and configured retriever
        ConnectApi.EinsteinPromptTemplateGenerationsInput promptGenerationsInput =
            new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        promptGenerationsInput.isPreview = false;

        Map<String, ConnectApi.WrappedValue> valueMap = new Map<String, ConnectApi.WrappedValue>();

        ConnectApi.WrappedValue queryWrappedValue = new ConnectApi.WrappedValue();
        queryWrappedValue.value = query;
        valueMap.put('Input:query', queryWrappedValue);

        ConnectApi.WrappedValue retrieverWrappedValue = new ConnectApi.WrappedValue();
        retrieverWrappedValue.value = retrieverId;
        valueMap.put('Input:retriever', retrieverWrappedValue);

        promptGenerationsInput.inputParams = valueMap;
        promptGenerationsInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
        promptGenerationsInput.additionalConfig.applicationName = 'PromptBuilderPreview';

        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation generationsOutput =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(retrieverId, promptGenerationsInput);

        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(generationsOutput));
    }
}
