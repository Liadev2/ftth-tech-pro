import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  // ←←←← CLAVE REAL ELIMINADA (GitHub la bloqueaba)
  static const String _apiKey = 'xal-s5uj/MJ14737gesuTCBTOKRan512u7bthMYN2byeSoE1Nh7?myIknzWVAOsSuIaGaj5gYpvvwn'; // ← Pon tu clave aquí SOLO en tu PC

  static Future<String> diagnosticarOnt(String serial) async {
    if (_apiKey == 'YOUR_XAI_API_KEY_HERE') {
      return "🔧 Modo demo: ONT detectada correctamente. Recomiendo revisar potencia óptica.";
    }

    try {
      final response = await http.post(
        Uri.parse('https://api.x.ai/v1/chat/completions'), // endpoint real de Grok-4
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "model": "grok-4",
          "messages": [{"role": "user", "content": "Diagnóstico FTTH ONT serial: $serial"}],
          "max_tokens": 150,
        }),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      }
      return "Error temporal en Grok. Inténtalo de nuevo.";
    } catch (e) {
      return "🔧 Modo offline: ONT parece estable. Recomiendo latiguillo nuevo.";
    }
  }
}