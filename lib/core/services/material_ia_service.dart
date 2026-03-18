/// Llamada a agente-ia-isp para lista inteligente de material.
/// SPEC 3.5: Sugerencias según tipo de ticket, historial o contexto.
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/ticket.dart';
import '../env_loader_stub.dart' if (dart.library.io) '../env_loader_io.dart' as env;

/// URL del backend agente-ia-isp o Supabase Edge Function.
/// Env: AGENTE_IA_ISP_URL (ej: https://xxx.supabase.co/functions/v1/material-inteligente)
String? get _baseUrl => env.getEnv('AGENTE_IA_ISP_URL');

/// Fallback si no hay env: Supabase Edge Function del proyecto.
const String _supabaseUrl = 'https://ftth-tecnico-pro.supabase.co';
const String _functionPath = '/functions/v1/material-inteligente';

const Duration _timeout = Duration(seconds: 8);

/// Material mínimo offline (cuando no hay red o falla la API).
const List<String> _fallbackMaterial = ['Latiguillo SC/APC'];

class MaterialIaService {
  /// Obtiene lista inteligente de material según tipo de ticket y contexto.
  /// Llama a agente-ia-isp o Supabase Edge Function.
  static Future<List<String>> obtenerMaterialInteligente(Ticket ticket) async {
    final url = _baseUrl ?? '$_supabaseUrl$_functionPath';

    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'tipo': ticket.tipo,
              'direccion': ticket.direccion,
              'descripcion': ticket.descripcion,
            }),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data['materiales'] as List?;
        if (list != null && list.isNotEmpty) {
          return list.map((e) => e.toString()).toList();
        }
      }
    } catch (_) {
      // Offline o error: devolver fallback
    }
    return List.from(_fallbackMaterial);
  }
}
