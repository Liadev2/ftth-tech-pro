import '../llm_provider.dart';

class ApiService {
  /// Delegado en LlmProvider: Groq (Llama-3.1-70B) por defecto,
  /// fallback OpenAI y Ollama local. Diagnóstico <4s cuando hay red.
  static Future<String> diagnosticarOnt(String serial) async {
    return LlmProvider.diagnostico(serial);
  }
}