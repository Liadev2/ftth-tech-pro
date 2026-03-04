import 'package:flutter/material.dart';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/ticket.dart';
import '../../core/services/api_service.dart';
import '../../core/services/hive_service.dart';
import '../widgets/grok_chat_floating.dart';
import 'qr_scanner_screen.dart';
import '../../core/services/pdf_service.dart';

class TicketDetailScreen extends StatefulWidget {
  final Ticket ticket;
  const TicketDetailScreen({super.key, required this.ticket});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  bool haLlegado = false;
  bool isLoading = false;
  String diagnosticoIa = "";
  List<String> fotos = [];
  final TextEditingController notasController = TextEditingController();
  final ImagePicker picker = ImagePicker();
  final stt.SpeechToText speech = stt.SpeechToText();
  bool _isLaunchingWhatsapp = false;

  // ==================== FUNCIONES ====================

  Future<void> _detectarLlegada() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      Fluttertoast.showToast(msg: "Activa el GPS");
      return;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) return;

    await Geolocator.getCurrentPosition();
    setState(() => haLlegado = true);
    Fluttertoast.showToast(msg: "✅ Llegada detectada - Material listo", backgroundColor: Colors.green);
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
    Fluttertoast.showToast(msg: "✅ Diagnóstico Grok recibido");
  }

    Future<void> _enviarFirmaWhatsapp() async {
    if (_isLaunchingWhatsapp) return;

    setState(() => _isLaunchingWhatsapp = true);
    Fluttertoast.showToast(msg: "Abriendo WhatsApp...", backgroundColor: Colors.green);

    const String miNumeroWhatsApp = "34722493283";   // ← TU NÚMERO REAL (ya lo tienes puesto)

    final mensaje = "Hola ${widget.ticket.cliente}, firma aquí tu ticket ${widget.ticket.id}:\n"
        "https://tu-firma-link.com/${widget.ticket.id}\n\n"
        "Gracias por confiar en nosotros ❤️";

    final url = "https://wa.me/$miNumeroWhatsApp?text=${Uri.encodeComponent(mensaje)}";

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        Fluttertoast.showToast(msg: "WhatsApp abierto ✅", backgroundColor: Colors.green);
      } else {
        // Fallback: abre en navegador (útil en emulador)
        await launchUrl(Uri.parse(url), mode: LaunchMode.inAppWebView);
        Fluttertoast.showToast(msg: "Abriendo en navegador (WhatsApp no instalado)", backgroundColor: Colors.orange);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error al abrir WhatsApp", backgroundColor: Colors.red);
    }

    setState(() => _isLaunchingWhatsapp = false);
  }

      Future<void> _cerrarTicket() async {
    widget.ticket.estado = "Cerrado";
    widget.ticket.notas = notasController.text;
    widget.ticket.fotos = fotos;
    await widget.ticket.save();

    // Sync automático a Supabase
    await SupabaseService.syncLocalTickets();

    // Generación automática del PDF
    await PdfService.generarYEnviarPdf(widget.ticket);

    Fluttertoast.showToast(msg: "✅ Ticket cerrado y sincronizado", backgroundColor: Colors.green);
    Navigator.pop(context);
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
            if (haLlegado)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [Icon(Icons.check_circle, color: Colors.green, size: 32), SizedBox(width: 12), Text("¡Estás en casa del cliente!", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))]),
              ),

            const SizedBox(height: 20),
            Text(widget.ticket.tipo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(widget.ticket.direccion),
            Text("Cliente: ${widget.ticket.cliente}"),

            const SizedBox(height: 20),
            const Text("Material recomendado", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ...widget.ticket.materialRecomendado.map((m) => ListTile(leading: const Icon(Icons.check, color: Color(0xFF00D4A5)), title: Text(m))),

            const SizedBox(height: 20),
            ElevatedButton.icon(onPressed: _detectarLlegada, icon: const Icon(Icons.gps_fixed, size: 28), label: const Text("Detectar llegada GPS"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),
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

            ElevatedButton.icon(onPressed: _llamarBackend, icon: const Icon(Icons.psychology), label: const Text("Consultar Grok ISP"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),
            if (isLoading) const CircularProgressIndicator(),
            if (diagnosticoIa.isNotEmpty)
              Container(padding: const EdgeInsets.all(16), margin: const EdgeInsets.only(top: 12), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(diagnosticoIa, style: const TextStyle(fontSize: 16))),

            ElevatedButton.icon(onPressed: _escanearQr, icon: const Icon(Icons.qr_code_scanner), label: const Text("Escanear serial ONT"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),
            ElevatedButton.icon(onPressed: _dictarNotas, icon: const Icon(Icons.mic), label: const Text("Dictar notas con voz"), style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 70))),

            TextField(controller: notasController, maxLines: 4, decoration: const InputDecoration(labelText: "Notas / acciones realizadas", border: OutlineInputBorder())),

            const SizedBox(height: 20),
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
                      minimumSize: const Size(double.infinity, 70),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _cerrarTicket,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00D4A5), minimumSize: const Size(double.infinity, 70)),
                    child: const Text("Cerrar ticket"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: const GrokChatFloating(),
    );
  }
}