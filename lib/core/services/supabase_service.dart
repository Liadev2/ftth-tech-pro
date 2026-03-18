import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/ticket.dart';
import '../../models/video_capture.dart';
import 'firma_service.dart';
import 'hive_service.dart';

class SupabaseService {
  static late final SupabaseClient _client;

  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
    _client = Supabase.instance.client;
  }

  static SupabaseClient get client => _client;

  /// Sync tickets + formDataJson + firma link + capturas vídeo. Offline-first.
  static Future<void> syncLocalTickets() async {
    try {
      final localTickets = HiveService.getAllTickets();
      for (final ticket in localTickets) {
        final json = Map<String, dynamic>.from(ticket.toJson());
        json['firmaLink'] = FirmaService.generarLinkFirma(ticket.id);
        await _client.from('tickets').upsert(json);
      }
      await syncLocalVideoCaptures();
    } catch (_) {
      // Offline: no hay red, se reintentará en próxima acción
    }
  }

  /// Sync capturas de vídeo OCR (metadata) a Supabase.
  static Future<void> syncLocalVideoCaptures() async {
    try {
      await HiveService.ensureCapturasInit();
      final capturas = HiveService.capturasBox.values.toList();
      for (final c in capturas) {
        await _client.from('video_captures').upsert(c.toJson());
      }
    } catch (_) {}
  }

  static Future<AuthResponse> signInWithEmail(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  static Future<AuthResponse> signUpWithEmail(String email, String password) =>
      _client.auth.signUp(email: email, password: password);

  static Future<void> signOut() => _client.auth.signOut();
}