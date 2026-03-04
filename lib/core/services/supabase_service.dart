import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/ticket.dart';           // ← Ruta corregida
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

  static Future<void> syncLocalTickets() async {
    final localTickets = HiveService.getAllTickets();
    for (final ticket in localTickets) {
      if (ticket.estado == "Cerrado") {
        await _client.from('tickets').upsert(ticket.toJson());
      }
    }
  }

  static Future<AuthResponse> signInWithEmail(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  static Future<AuthResponse> signUpWithEmail(String email, String password) =>
      _client.auth.signUp(email: email, password: password);

  static Future<void> signOut() => _client.auth.signOut();
}