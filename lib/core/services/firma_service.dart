/// Generación de link de firma dinámico (HMAC, TTL) y envío por WhatsApp/email.
/// SPEC 3.6: Link verificable, trazabilidad. Todo offline: link generado localmente.
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/ticket.dart';
import '../env_loader_stub.dart' if (dart.library.io) '../env_loader_io.dart' as env;

/// URL base de la página de firma (desplegar web app que reciba ?t=token&e=expiry).
/// Env: FIRMA_BASE_URL (ej: https://firma.ftth.com)
String _getBaseUrl() => env.getEnv('FIRMA_BASE_URL') ?? 'https://firma.ftth.com';

/// Secret para HMAC (env: FIRMA_SECRET). Si no hay, usa fallback local (menos seguro).
String _getSecret() => env.getEnv('FIRMA_SECRET') ?? 'ftth-firma-default-secret';

const Duration _ttl = Duration(hours: 24);

class FirmaService {
  /// Genera link de firma firmado con HMAC-SHA256. TTL 24h.
  static String generarLinkFirma(String ticketId) {
    final expiry = DateTime.now().add(_ttl).millisecondsSinceEpoch;
    final payload = '$ticketId:$expiry';
    final key = utf8.encode(_getSecret());
    final bytes = utf8.encode(payload);
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(bytes);
    final token = base64Url.encode(digest.bytes).replaceAll('=', '');
    final base = _getBaseUrl().replaceAll(RegExp(r'/+$'), '');
    return '$base/ticket/$ticketId?t=$token&e=$expiry';
  }

  /// Mensaje para WhatsApp o email con el link.
  static String obtenerMensajeFirma(Ticket ticket, String link) {
    return 'Hola ${ticket.cliente}, por favor firma aquí tu ticket ${ticket.id}:\n\n$link\n\nGracias por confiar en nosotros.';
  }

  /// Abre WhatsApp con el mensaje pre-rellenado.
  /// [telefonoCliente] sin prefijo + o espacios (ej: 34612345678).
  static Future<bool> abrirWhatsAppFirma(Ticket ticket, String link, String telefonoCliente) async {
    final tel = telefonoCliente.replaceAll(RegExp(r'[\s\+\-]'), '');
    final msg = obtenerMensajeFirma(ticket, link);
    final url = 'https://wa.me/$tel?text=${Uri.encodeComponent(msg)}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  /// Abre cliente de email con asunto y cuerpo pre-rellenados.
  static Future<bool> abrirEmailFirma(Ticket ticket, String link, String emailCliente) async {
    final subject = 'Firma ticket ${ticket.id} - FTTH Tech Pro';
    final body = obtenerMensajeFirma(ticket, link);
    final url = 'mailto:$emailCliente?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }
}
