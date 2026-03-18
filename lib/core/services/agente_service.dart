/// Integración con agente-ia-isp. SPEC 3.5 + 3.7.
/// Material inteligente, asignación de tickets por cercanía GPS.
/// Usa LLM genérico (Groq/OpenAI/Ollama) como fallback.
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../../models/ticket.dart';
import '../llm_provider.dart';
import 'hive_service.dart';
import 'location_service.dart';
import '../env_loader_stub.dart' if (dart.library.io) 'env_loader_io.dart' as env;

String? get _baseUrl => env.getEnv('AGENTE_IA_ISP_URL');
const String _supabaseUrl = 'https://ftth-tecnico-pro.supabase.co';

const Duration _timeout = Duration(seconds: 10);

/// Checklist mínima FTTH: patchcord, conector, latiguillo (SPEC 3.5).
const List<String> _fallbackMaterialMinimo = [
  'Patchcord SC/APC',
  'Conector',
  'Latiguillo SC/APC',
];

class AgenteService {
  /// Obtiene lista de material del agente-ia-isp. Fallback: LLM genérico → lista mínima.
  static Future<List<String>> getMaterialList(Ticket ticket) async {
    // 1. API agente-ia-isp o Supabase Edge Function
    final apiList = await _callMaterialApi(ticket);
    if (apiList != null && apiList.isNotEmpty) return apiList;

    // 2. LLM genérico (Groq/OpenAI/Ollama)
    final llmList = await _materialViaLlm(ticket);
    if (llmList.isNotEmpty) return llmList;

    return List.from(_fallbackMaterialMinimo);
  }

  static Future<List<String>?> _callMaterialApi(Ticket ticket) async {
    final url = _baseUrl != null
        ? '$_baseUrl/material'
        : '$_supabaseUrl/functions/v1/material-inteligente';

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
          return list.map((e) => e.toString().trim()).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<List<String>> _materialViaLlm(Ticket ticket) async {
    try {
      const prompt =
          'Para ticket FTTH tipo "{tipo}". Lista MÍNIMA de material (solo lo esencial): patchcord, conector, latiguillo, etc. Una línea, separado por comas. Ejemplo: Patchcord SC/APC, Conector, Latiguillo';
      final r = await LlmProvider.diagnostico(
        prompt.replaceAll('{tipo}', ticket.tipo),
      );
      if (r.isEmpty) return [];
      return r
          .split(RegExp(r'[,;]'))
          .map((s) => s.trim())
          .where((s) => s.length > 2)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Recibe tickets asignados por cercanía (endpoint /tickets/assign).
  /// Auto-asignación según GPS. Guarda en Hive (offline-first).
  static Future<int> fetchAssignedTickets({Position? position}) async {
    final pos = position ?? await LocationService.getCurrentPosition();
    if (pos == null) return 0;

    final url = _baseUrl != null
        ? '$_baseUrl/tickets/assign?lat=${pos.latitude}&lng=${pos.longitude}'
        : '$_supabaseUrl/functions/v1/tickets-assign?lat=${pos.latitude}&lng=${pos.longitude}';

    try {
      final response = await http.get(Uri.parse(url)).timeout(_timeout);
      if (response.statusCode != 200) return 0;

      final data = jsonDecode(response.body);
      final list = data['tickets'] as List? ?? data as List?;
      if (list == null || list.isEmpty) return 0;

      int saved = 0;
      for (final t in list) {
        final map = t is Map ? Map<String, dynamic>.from(t) : {};
        final ticket = _mapToTicket(map);
        if (ticket != null) {
          await HiveService.saveTicket(ticket);
          saved++;
        }
      }
      return saved;
    } catch (_) {
      return 0;
    }
  }

  static Ticket? _mapToTicket(Map<String, dynamic> m) {
    final id = m['id']?.toString();
    if (id == null || id.isEmpty) return null;

    return Ticket(
      id: id,
      tipo: m['tipo']?.toString() ?? 'Incidencia',
      direccion: m['direccion']?.toString() ?? '',
      cliente: m['cliente']?.toString() ?? '',
      descripcion: m['descripcion']?.toString() ?? '',
      materialRecomendado: _parseMaterialList(m['materialRecomendado']),
      estado: m['estado']?.toString() ?? 'Pendiente',
      notas: m['notas']?.toString(),
      fotos: List<String>.from((m['fotos'] as List?)?.cast<String>() ?? []),
    );
  }

  static List<String> _parseMaterialList(dynamic v) {
    if (v == null) return List.from(_fallbackMaterialMinimo);
    if (v is List) return v.map((e) => e.toString()).toList();
    return List.from(_fallbackMaterialMinimo);
  }
}
