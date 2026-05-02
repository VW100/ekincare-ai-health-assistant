ActiveSupport::Inflector.inflections(:en) do |inflect|
  # The class is named LLMService (all caps), so tell Zeitwerk that
  # the file 'llm_service.rb' should resolve to LLMService not LlmService.
  inflect.acronym "LLM"
end
