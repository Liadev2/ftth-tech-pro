import 'dart:io';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/video_capture.dart';

/// Servicio: grabar barrido 15-20s → procesar frames → extraer ID/serial/señal (OCR).
/// Usa google_ml_kit (on-device). tflite_flutter disponible para modelo OCR custom.
/// Fallback manual si precisión < 80%.
class VideoBarridoService {
  static const int _duracionSegundos = 18;
  static const int _intervaloFramesMs = 1500;
  static const double _umbralPrecision = 0.8;

  static final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Ejecuta barrido: abre cámara, captura frames cada ~1.5s durante 15-20s.
  /// Retorna [VideoCapture] con datos extraídos o indicando fallback manual.
  static Future<VideoCapture> ejecutarBarrido(String ticketId) async {
    final status = await Permission.camera.request();
    if (!status.isGranted) throw StateError('Permiso de cámara denegado');

    final cameras = await availableCameras();
    if (cameras.isEmpty) throw StateError('No hay cámaras disponibles');
    final camera = cameras.first;

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await controller.initialize();

    final dir = await getTemporaryDirectory();
    final framePaths = <String>[];
    final endTime = DateTime.now().add(Duration(seconds: _duracionSegundos));
    int frameCount = 0;

    while (DateTime.now().isBefore(endTime)) {
      try {
        final xfile = await controller.takePicture();
        final path = '${dir.path}/barrido_${ticketId}_${frameCount}.jpg';
        await File(xfile.path).copy(path);
        framePaths.add(path);
        frameCount++;
      } catch (_) {}
      await Future<void>.delayed(Duration(milliseconds: _intervaloFramesMs));
    }
    await controller.dispose();

    final textos = <String>[];
    for (final p in framePaths) {
      final text = await _ocrFrame(p);
      if (text.isNotEmpty) textos.add(text);
    }
    final textoCompleto = textos.join(' ');

    final (idCliente, serialOnu, senalDbm) = _extraerDatos(textoCompleto);
    final confidence = _estimarConfianza(textoCompleto, idCliente, serialOnu, senalDbm);

    return VideoCapture(
      id: 'VC-${DateTime.now().millisecondsSinceEpoch}',
      ticketId: ticketId,
      idCliente: idCliente,
      serialOnu: serialOnu,
      senalDbm: senalDbm,
      confidence: confidence,
      timestamp: DateTime.now(),
      framePaths: framePaths,
    );
  }

  static Future<String> _ocrFrame(String path) async {
    try {
      final inputImage = InputImage.fromFilePath(path);
      final recognized = await _textRecognizer.processImage(inputImage);
      return recognized.text;
    } catch (_) {
      return '';
    }
  }

  /// Extrae ID cliente, serial ONU, señal dBm con regex.
  static (String, String, String) _extraerDatos(String texto) {
    String idCliente = '';
    String serialOnu = '';
    String senalDbm = '';

    // ID: TKT-123, cliente 456, números...
    final idMatch = RegExp(r'(?:TKT-|ID[:\s]*|cliente[:\s]*)(\d{4,})', caseSensitive: false).firstMatch(texto);
    if (idMatch != null) idCliente = idMatch.group(1) ?? '';

    // Serial: alfanumérico 8-20 chars (ONU/ONT typical)
    final serialMatch = RegExp(r'[A-Z0-9]{8,20}').allMatches(texto);
    for (final m in serialMatch) {
      final s = m.group(0) ?? '';
      if (!RegExp(r'^\d+$').hasMatch(s) && s.length >= 8) {
        serialOnu = s;
        break;
      }
    }

    // Señal dBm: -XX.X o -XX
    final dbmMatch = RegExp(r'-?\d{1,2}\.?\d*\s*(?:dBm|dbm)').firstMatch(texto);
    if (dbmMatch != null) {
      senalDbm = RegExp(r'-?\d{1,2}\.?\d*').firstMatch(dbmMatch.group(0) ?? '')?.group(0) ?? '';
    }

    return (idCliente, serialOnu, senalDbm);
  }

  static double _estimarConfianza(String texto, String id, String serial, String senal) {
    if (texto.isEmpty) return 0.0;
    int hits = 0;
    if (id.isNotEmpty) hits++;
    if (serial.isNotEmpty) hits++;
    if (senal.isNotEmpty) hits++;
    return (hits / 3).clamp(0.0, 1.0);
  }

  static void dispose() => _textRecognizer.close();
}
