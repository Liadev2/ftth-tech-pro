/// Provider genérico de LLM: Groq (default) → OpenAI → Ollama local.
/// Objetivo: diagnóstico <4s cuando hay red. Offline-first.
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'env_loader_stub.dart' if (dart.library.io) 'env_loader_io.dart' as env;

/// Tiempo máximo para diagnóstico cuando hay red (especificación: <4s)
const Duration _diagnosticoTimeout = Duration(seconds: 4);

/// Mensaje cuando no hay red o fallan todos los proveedores
const String _fallbackOffline =
    "🔧 Modo offline: ONT parece estable. Recomiendo latiguillo nuevo.";

/// Mensaje cuando hay error temporal del proveedor
const String _fallbackError =
    "Error temporal en el asistente IA. Inténtalo de nuevo.";

class LlmProvider {
  /// Obtiene API keys desde variables de entorno. Nunca en código.
  static String? get _groqKey => env.getEnv('GROQ_API_KEY');
  static String? get _openAiKey => env.getEnv('OPENAI_API_KEY');

  /// Diagnóstico FTTH: usa Groq (Llama-3.1-70B) por defecto,
  /// fallback OpenAI y Ollama local. Respetando <4s.
  static Future<String> diagnostico(String contexto) async {
    final prompt =
        "Diagnóstico FTTH ONT: $contexto. Responde breve (máx 2-3 líneas).";

    // 1. Groq (Llama-3.1-70B) — más rápido, ideal para <4s
    final groqRes = await _callGroq(prompt);
    if (groqRes != null) return groqRes;

    // 2. Fallback OpenAI
    final openAiRes = await _callOpenAi(prompt);
    if (openAiRes != null) return openAiRes;

    // 3. Fallback Ollama local
    final ollamaRes = await _callOllama(prompt);
    if (ollamaRes != null) return ollamaRes;

    return _fallbackOffline;
  }

  static Future<String?> _callGroq(String userMessage) async {
    final key = _groqKey;
    if (key == null || key.isEmpty) return null;

    try {
      final response = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $key',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'llama-3.1-70b-versatile',
              'messages': [
                {'role': 'user', 'content': userMessage}
              ],
              'max_tokens': 150,
            }),
          )
          .timeout(_diagnosticoTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String?;
      }
      return _fallbackError;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _callOpenAi(String userMessage) async {
    final key = _openAiKey;
    if (key == null || key.isEmpty) return null;

    try {
      final response = await http
          .post(
            Uri.parse('https://api.openai.com/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $key',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': 'gpt-4o-mini',
              'messages': [
                {'role': 'user', 'content': userMessage}
              ],
              'max_tokens': 150,
            }),
          )
          .timeout(_diagnosticoTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String?;
      }
      return _fallbackError;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _callOllama(String userMessage) async {
    try {
      final response = await http
          .post(
            Uri.parse('http://localhost:11434/api/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'model': 'llama3.1',
              'messages': [
                {'role': 'user', 'content': userMessage}
              ],
              'stream': false,
            }),
          )
          .timeout(_diagnosticoTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['message']['content'] as String?;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
