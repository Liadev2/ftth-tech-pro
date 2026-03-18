import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/ticket.dart';
import '../models/video_capture.dart';
import '../../core/services/api_service.dart';
import '../../core/services/hive_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/agente_service.dart';
import '../widgets/llm_chat_floating.dart';
import 'qr_scanner_screen.dart';
import '../../core/services/firma_service.dart';
import '../../core/services/pdf_service.dart';
import '../../core/services/supabase_service.dart';
import '../widgets/ticket_form_dynamic.dart';
import 'video_barrido_screen.dart';

class TicketDetailScreen extends StatefulWidget {
  final Ticket ticket;
  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  bool isLoading = false;
  String diagnosticoIa = "";
  List<String> fotos = [];
  final TextEditingController notasController = TextEditingController();
  final ImagePicker picker = ImagePicker();
  final stt.SpeechToText speech = stt.SpeechToText();
  bool _isLaunchingWhatsapp = false;
  bool _isLaunchingEmail = false;

  // GPS + geofencing (SPEC 3.4: auto-status sin clicks)
  Position? _posCliente;
  Timer? _geofenceTimer;
  DateTime? _timestampLlegadaEnSitio;
  List<String> _materialItems = [];
  final Map<String, bool> _materialChecked = {};

  final _formDynamicKey = GlobalKey<TicketFormDynamicState>();

  /// Capturas de vídeo IA guardadas (Hive offline). SPEC 3.2.
  List<VideoCapture> _capturasTicket = [];

  bool get _haLlegado =>
      widget.ticket.estado == "En sitio" || widget.ticket.estado == "En casa cliente" || widget.ticket.estado == "Inicio trabajo";

  @override
  void initState() {
    super.initState();
    _inicializarGeoYMaterial();
    _cargarCapturas();
  }

  Future<void> _cargarCapturas() async {
    await HiveService.ensureCapturasInit();
    if (!mounted) return;
    setState(() {
      _capturasTicket = HiveService.getCapturasForTicket(widget.ticket.id);
    });
  }

  @override
  void dispose() {
    _geofenceTimer?.cancel();
    super.dispose();
  }

  Future<void> _inicializarGeoYMaterial() async {
    // Auto-status: Pendiente → En camino al abrir (sin click)
    if (widget.ticket.estado == "Pendiente") {
      widget.ticket.estado = "En camino";
      await widget.ticket.save();
      await _syncEstadoSiHayRed();
    }

    final hasPermission = await LocationService.requestPermissions();
    if (!hasPermission) return;

    // Geocodificar dirección del cliente
    final pos = await LocationService.geocodeAddress(widget.ticket.direccion);
    if (pos != null) {
      setState(() => _posCliente = pos);
      _iniciarGeofencing();
    }

    // Material inteligente desde agente-ia-isp (checklist mínima: patchcord, conector, etc.)
    final materiales = await AgenteService.getMaterialList(widget.ticket);
    setState(() {
      _materialItems = materiales;
      for (final m in materiales) {
        _materialChecked[m] = false;
      }
    });
  }

  void _iniciarGeofencing() {
    _geofenceTimer?.cancel();
    _geofenceTimer = Timer.periodic(const Duration(seconds: 15), (_) => _comprobarGeofence());
    _comprobarGeofence(); // primera comprobación inmediata
  }

  Future<void> _comprobarGeofence() async {
    if (_posCliente == null || widget.ticket.estado == "Cerrado") return;

    final current = await LocationService.getCurrentPosition();
    if (current == null) return;

    if (LocationService.isWithinRadius(current, _posCliente!)) {
      if (widget.ticket.estado == "En camino" || widget.ticket.estado == "Pendiente") {
        widget.ticket.estado = "En casa cliente";
        _timestampLlegadaEnSitio = DateTime.now();
        await widget.ticket.save();
        await _syncEstadoSiHayRed();
        if (mounted) {
          setState(() {});
          Fluttertoast.showToast(msg: "✅ En casa del cliente", backgroundColor: Colors.green);
        }
      } else if ((widget.ticket.estado == "En casa cliente" || widget.ticket.estado == "En sitio") &&
          _timestampLlegadaEnSitio != null) {
        final segundosEnSitio = DateTime.now().difference(_timestampLlegadaEnSitio!).inSeconds;
        if (segundosEnSitio >= 60) {
          widget.ticket.estado = "Inicio trabajo";
          await widget.ticket.save();
          await _syncEstadoSiHayRed();
          if (mounted) setState(() {});
        }
      } else if (widget.ticket.estado == "En sitio") {
        _timestampLlegadaEnSitio ??= DateTime.now();
      }
    }
  }

  Future<void> _syncEstadoSiHayRed() async {
    try {
      await SupabaseService.syncLocalTickets();
    } catch (_) {}
  }

  Color _colorEstado(String estado) {
    switch (estado) {
      case "En casa cliente":
      case "En sitio":
        return Colors.green.withOpacity(0.3);
      case "Inicio trabajo":
        return Colors.teal.withOpacity(0.3);
      case "En camino":
        return Colors.blue.withOpacity(0.2);
      case "Cerrado":
        return Colors.grey.withOpacity(0.3);
      default:
        return Colors.grey.withOpacity(0.2);
    }
  }

  Future<void> _forzarEstado(String estado) async {
    widget.ticket.estado = estado;
    if (estado == "En casa cliente" || estado == "Inicio trabajo") {
      _timestampLlegadaEnSitio ??= DateTime.now();
    }
    await widget.ticket.save();
    await _syncEstadoSiHayRed();
    if (mounted) setState(() {});
    Fluttertoast.showToast(msg: "Estado: $estado");
  }

  Future<void> _tomarFoto() async {
    final XFile? photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (photo != null) {
      setState(() {
        fotos.add(photo.path);
        widget.ticket.fotos = fotos;
      });
      await widget.ticket.save();
      Fluttertoast.showToast(msg: "Foto guardada");
    }
  }

  Future<void> _barridoVideo({bool useVideoRecording = false}) async {
    final result = await Navigator.push<VideoCapture>(
      context,
      MaterialPageRoute(
        builder: (_) => VideoBarridoScreen(
          ticket: widget.ticket,
          useVideoRecording: useVideoRecording,
        ),
      ),
    );
    if (result != null && mounted) {
      await _cargarCapturas();
      Fluttertoast.showToast(msg: "Captura guardada: ${result.idCliente} / ${result.serialOnu}");
    }
  }

  Future<void> _escanearQr() async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => QrScannerScreen()));
    if (result != null) {
      Fluttertoast.showToast(msg: "Serial detectado: $result");
    }
  }

  Future<void> _dictarNotas() async {
    bool available = await speech.initialize();
    if (available) {
      await speech.listen(onResult: (result) {
        setState(() {
          notasController.text = result.recognizedWords;
        });
      });
    } else {
      Fluttertoast.showToast(msg: "Micrófono no disponible");
    }
  }

  Future<void> _llamarBackend() async {
    setState(() => isLoading = true);
    final resultado = await ApiService.diagnosticarOnt(widget.ticket.id);
    setState(() {
      diagnosticoIa = resultado;
      isLoading = false;
    });
    Fluttertoast.showToast(msg: "✅ Diagnóstico IA recibido");
  }

  Future<void> _enviarFirmaWhatsapp() async {
    if (_isLaunchingWhatsapp) return;
    _formDynamicKey.currentState?.saveFormIfValid();

    var telefono = (widget.ticket.formData['telefono_cliente'] ?? '').toString().trim();
    if (telefono.isEmpty) {
      telefono = await _pedirTelefonoOEmail(context, isWhatsApp: true);
    }
    if (telefono.isEmpty) return;

    setState(() => _isLaunchingWhatsapp = true);
    Fluttertoast.showToast(msg: "Abriendo WhatsApp...", backgroundColor: Colors.green);

    final link = FirmaService.generarLinkFirma(widget.ticket.id);
    try {
      final ok = await FirmaService.abrirWhatsAppFirma(widget.ticket, link, telefono);
      if (ok) {
        Fluttertoast.showToast(msg: "WhatsApp abierto ✅", backgroundColor: Colors.green);
      } else {
        Fluttertoast.showToast(msg: "No se pudo abrir WhatsApp", backgroundColor: Colors.orange);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e", backgroundColor: Colors.red);
    }
    if (mounted) setState(() => _isLaunchingWhatsapp = false);
  }

  Future<void> _enviarFirmaEmail() async {
    if (_isLaunchingEmail) return;
    _formDynamicKey.currentState?.saveFormIfValid();

    var email = (widget.ticket.formData['email_cliente'] ?? '').toString().trim();
    if (email.isEmpty) {
      email = await _pedirTelefonoOEmail(context, isWhatsApp: false);
    }
    if (email.isEmpty) return;

    setState(() => _isLaunchingEmail = true);
    Fluttertoast.showToast(msg: "Abriendo correo...", backgroundColor: Colors.green);

    final link = FirmaService.generarLinkFirma(widget.ticket.id);
    try {
      final ok = await FirmaService.abrirEmailFirma(widget.ticket, link, email);
      if (ok) {
        Fluttertoast.showToast(msg: "Correo abierto ✅", backgroundColor: Colors.green);
      } else {
        Fluttertoast.showToast(msg: "No se pudo abrir el correo", backgroundColor: Colors.orange);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e", backgroundColor: Colors.red);
    }
    if (mounted) setState(() => _isLaunchingEmail = false);
  }

  Future<String> _pedirTelefonoOEmail(BuildContext context, {required bool isWhatsApp}) async {
    final c = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isWhatsApp ? 'Teléfono WhatsApp' : 'Email cliente'),
        content: TextField(
          controller: c,
          decoration: InputDecoration(
            hintText: isWhatsApp ? 'Ej: 34612345678' : 'cliente@ejemplo.com',
          ),
          keyboardType: isWhatsApp ? TextInputType.phone : TextInputType.emailAddress,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Abrir')),
        ],
      ),
    );
    return result ?? '';
  }

  Future<void> _cerrarTicket() async {
    _formDynamicKey.currentState?.saveFormIfValid();
    widget.ticket.estado = "Cerrado";
    widget.ticket.notas = notasController.text.trim().isNotEmpty
        ? notasController.text.trim()
        : (widget.ticket.formData['comentarios']?.toString() ?? '').trim();
    widget.ticket.fotos = fotos;
    await widget.ticket.save();

    await SupabaseService.syncLocalTickets();
    await PdfService.generarYEnviarPdf(widget.ticket);

    Fluttertoast.showToast(msg: "✅ Ticket cerrado y sincronizado", backgroundColor: Colors.green);
    if (mounted) Navigator.pop(context);
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.ticket.id)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Estado actual (auto GPS, SPEC 3.4). Override manual solo si GPS falla.
            Row(
              children: [
                Chip(
                  label: Text(widget.ticket.estado, style: const TextStyle(fontWeight: FontWeight.bold)),
                  backgroundColor: _colorEstado(widget.ticket.estado),
                ),
                const Spacer(),
                if (widget.ticket.estado != "Cerrado")
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    tooltip: "Forzar estado (si GPS falla)",
                    onSelected: _forzarEstado,
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: "En camino", child: Text("Forzar: En camino")),
                      const PopupMenuItem(value: "En casa cliente", child: Text("Forzar: En casa cliente")),
                      const PopupMenuItem(value: "Inicio trabajo", child: Text("Forzar: Inicio trabajo")),
                    ],
                  ),
              ],
            ),

            if (_haLlegado)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [Icon(Icons.check_circle, color: Colors.green, size: 32), SizedBox(width: 12), Text("¡Estás en casa del cliente!", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))]),
              ),

            // Vídeo IA — diferenciador prioritario (SPEC 3.2)
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.deepPurple.shade700.withOpacity(0.15), Colors.indigo.shade700.withOpacity(0.1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.deepPurple.shade300.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.videocam, color: Colors.deepPurple.shade700, size: 28),
                      const SizedBox(width: 8),
                      const Text("Vídeo IA", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.deepPurple.shade200, borderRadius: BorderRadius.circular(8)), child: const Text("OCR on-device", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text("Barrido 15-20 s sobre etiquetas → extrae ID, serial ONU, señal dBm.", style: TextStyle(fontSize: 13, color: Colors.black87)),
                  if (_capturasTicket.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ..._capturasTicket.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        Icon(Icons.check_circle, color: c.needsManualFallback ? Colors.orange : Colors.green, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "ID: ${c.idCliente} | ONU: ${c.serialOnu} | Señal: ${c.senalDbm} dBm | ${(c.confidence * 100).toStringAsFixed(0)}%",
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ]),
                    )),
                  ],
                  if (_capturasTicket.any((c) => c.needsManualFallback)) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _tomarFoto,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text("Tomar fotos manuales"),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _barridoVideo(useVideoRecording: true),
                      icon: const Icon(Icons.videocam, size: 28),
                      label: const Text("Grabar Vídeo Barrido (15-20s)"),
                      style: FilledButton.styleFrom(backgroundColor: Colors.deepPurple.shade700, minimumSize: const Size(double.infinity, 60)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _barridoVideo(useVideoRecording: false),
                    icon: const Icon(Icons.photo_camera, size: 20),
                    label: const Text("Barrido con fotos"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            Text(widget.ticket.tipo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(widget.ticket.direccion),
            Text("Cliente: ${widget.ticket.cliente}"),

            const SizedBox(height: 20),
            const Text("Checklist material (mínima)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Text("Patchcord, conector, latiguillo…", style: TextStyle(fontSize: 12, color: Colors.grey)),
            if (_materialItems.isEmpty)
              const Padding(padding: EdgeInsets.all(8), child: Text("Cargando...", style: TextStyle(color: Colors.grey)))
            else
              ..._materialItems.map((m) => CheckboxListTile(
                    title: Text(m),
                    value: _materialChecked[m] ?? false,
                    onChanged: (v) {
                      setState(() => _materialChecked[m] = v ?? false);
                    },
                  )),

            const SizedBox(height: 20),
            ElevatedButton.icon(onPressed: _tomarFoto, icon: const Icon(Icons.camera_alt, size: 28), label: const Text("Hacer foto"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),

            if (fotos.isNotEmpty)
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: fotos.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Image.file(File(fotos[i]), width: 120, fit: BoxFit.cover),
                  ),
                ),
              ),

            ElevatedButton.icon(onPressed: _llamarBackend, icon: const Icon(Icons.psychology), label: const Text("Consultar Asistente IA"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),
            if (isLoading) const CircularProgressIndicator(),
            if (diagnosticoIa.isNotEmpty)
              Container(padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(top: 12), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(diagnosticoIa, style: const TextStyle(fontSize: 16))),

            ElevatedButton.icon(onPressed: _escanearQr, icon: const Icon(Icons.qr_code_scanner), label: const Text("Escanear serial ONT"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),
            ElevatedButton.icon(onPressed: _dictarNotas, icon: const Icon(Icons.mic), label: const Text("Dictar notas"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),

            const SizedBox(height: 16),
            const Text("Formulario incidencia", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TicketFormDynamic(key: _formDynamicKey, ticket: widget.ticket, onSaved: () => setState(() {})),
            TextField(controller: notasController, maxLines: 2, decoration: const InputDecoration(labelText: "Notas adicionales", border: OutlineInputBorder(), hintText: "O dicta con el botón de arriba")),

            const SizedBox(height: 20),
            const Text("Firma cliente", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLaunchingWhatsapp ? null : _enviarFirmaWhatsapp,
                    icon: _isLaunchingWhatsapp
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                        : const Icon(Icons.message),
                    label: _isLaunchingWhatsapp ? const Text("Abriendo...") : const Text("Firma por WhatsApp"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLaunchingEmail ? null : _enviarFirmaEmail,
                    icon: const Icon(Icons.email),
                    label: const Text("Email"),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _cerrarTicket,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00D4A5), minimumSize: const Size(double.infinity, 56)),
                child: const Text("Cerrar ticket"),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const LlmChatFloating(),
    );
  }
}