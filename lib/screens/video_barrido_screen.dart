import 'dart:async';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../core/services/hive_service.dart';
import '../../core/services/video_barrido_service.dart';
import '../../core/services/video_ocr_service.dart';
import '../../models/video_capture.dart';
import '../models/ticket.dart';

/// Barrido 15-20s → OCR → extraer ID/serial/señal. Fallback manual si precisión < 75%.
class VideoBarridoScreen extends StatefulWidget {
  final Ticket ticket;
  /// true = grabar vídeo real; false = captura fotos en secuencia.
  final bool useVideoRecording;

  const VideoBarridoScreen({super.key, required this.ticket, this.useVideoRecording = false});

  @override
  State<VideoBarridoScreen> createState() => _VideoBarridoScreenState();
}

class _VideoBarridoScreenState extends State<VideoBarridoScreen> {
  bool _isRunning = false;
  double _progress = 0.0;
  VideoCapture? _resultado;

  Future<void> _ejecutarBarrido() async {
    setState(() {
      _isRunning = true;
      _progress = 0.0;
      _resultado = null;
    });

    try {
      await HiveService.ensureCapturasInit();

      final barridoFuture = widget.useVideoRecording
          ? VideoOcrService.startVideoScan(widget.ticket.id)
          : VideoBarridoService.ejecutarBarrido(widget.ticket.id);
      Timer? t;
      t = Timer.periodic(const Duration(milliseconds: 400), (_) {
        if (!mounted || _resultado != null) {
          t?.cancel();
          return;
        }
        setState(() => _progress = (_progress + 0.025).clamp(0.0, 0.95));
      });
      late VideoCapture capture;
      try {
        capture = await barridoFuture;
      } finally {
        t.cancel();
      }

      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _resultado = capture;
      });

      if (capture.needsManualFallback) {
        Fluttertoast.showToast(
          msg: 'Precisión <75%. Revisa y edita o reintenta.',
          backgroundColor: Colors.orange,
        );
      } else {
        Fluttertoast.showToast(msg: 'Captura completada', backgroundColor: Colors.green);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRunning = false);
      Fluttertoast.showToast(msg: 'Error: $e', backgroundColor: Colors.red);
    }
  }

  Future<void> _guardarYVolver() async {
    if (_resultado == null) return;
    await HiveService.ensureCapturasInit();
    await HiveService.saveVideoCapture(_resultado!);
    Fluttertoast.showToast(msg: 'Guardado offline', backgroundColor: Colors.green);
    if (mounted) Navigator.pop(context, _resultado);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barrido vídeo OCR'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 12, bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: Colors.deepPurple.shade100, borderRadius: BorderRadius.circular(8)),
            child: const Text('IA on-device', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isRunning) ...[
              Text(widget.useVideoRecording ? 'Grabando vídeo 15-20 s...' : 'Barriendo 15-20 s sobre etiquetas/equipos...'),
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progress),
            ] else if (_resultado != null) ...[
              _ResultadoCard(
                capture: _resultado!,
                useVideoRecording: widget.useVideoRecording,
                onGuardar: _guardarYVolver,
                onVolver: () => Navigator.pop(context),
                onReintentar: _ejecutarBarrido,
              ),
            ] else ...[
              Text(
                widget.useVideoRecording
                    ? 'Grabarás un vídeo de 15-20 s. Haz un barrido lento con una mano sobre etiquetas (ID, serial ONU, señal dBm).'
                    : 'Haz un barrido de 15-20 s sobre ID cliente, serial ONU y nivel de señal.\nSe capturarán frames y se extraerá el texto automáticamente.',
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _ejecutarBarrido,
                icon: const Icon(Icons.videocam),
                label: Text(widget.useVideoRecording ? 'Grabar vídeo' : 'Iniciar barrido'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultadoCard extends StatefulWidget {
  final VideoCapture capture;
  final bool useVideoRecording;
  final VoidCallback onGuardar;
  final VoidCallback onVolver;
  final VoidCallback onReintentar;

  const _ResultadoCard({
    required this.capture,
    required this.useVideoRecording,
    required this.onGuardar,
    required this.onVolver,
    required this.onReintentar,
  });

  @override
  State<_ResultadoCard> createState() => _ResultadoCardState();
}

class _ResultadoCardState extends State<_ResultadoCard> {
  late TextEditingController _idController;
  late TextEditingController _serialController;
  late TextEditingController _senalController;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.capture.idCliente);
    _serialController = TextEditingController(text: widget.capture.serialOnu);
    _senalController = TextEditingController(text: widget.capture.senalDbm);
  }

  @override
  void dispose() {
    _idController.dispose();
    _serialController.dispose();
    _senalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.capture;
    final fallback = c.needsManualFallback;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Precisión: ${(c.confidence * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                color: fallback ? Colors.orange : Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (fallback)
              const Text('Edita los campos, guarda o reintenta', style: TextStyle(fontSize: 12)),
            if (fallback) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.onReintentar,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _idController,
              decoration: const InputDecoration(labelText: 'ID Cliente'),
            ),
            TextField(
              controller: _serialController,
              decoration: const InputDecoration(labelText: 'Serial ONU'),
            ),
            TextField(
              controller: _senalController,
              decoration: const InputDecoration(labelText: 'Señal dBm'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onVolver,
                    child: const Text('Descartar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      c.idCliente = _idController.text;
                      c.serialOnu = _serialController.text;
                      c.senalDbm = _senalController.text;
                      widget.onGuardar();
                    },
                    child: const Text('Guardar en Hive'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
