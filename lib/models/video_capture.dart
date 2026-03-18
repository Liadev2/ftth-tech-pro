import 'package:hive/hive.dart';

part 'video_capture.g.dart';

@HiveType(typeId: 1)
class VideoCapture extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String ticketId;

  @HiveField(2)
  String idCliente;

  @HiveField(3)
  String serialOnu;

  @HiveField(4)
  String senalDbm;

  @HiveField(5)
  final double confidence;

  @HiveField(6)
  final DateTime timestamp;

  @HiveField(7)
  final List<String> framePaths;

  VideoCapture({
    required this.id,
    required this.ticketId,
    required this.idCliente,
    required this.serialOnu,
    required this.senalDbm,
    required this.confidence,
    required this.timestamp,
    this.framePaths = const [],
  });

  /// SPEC: precisión mínima 75% → fallback manual (reintentar).
  bool get needsManualFallback => confidence < 0.75;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ticketId': ticketId,
        'idCliente': idCliente,
        'serialOnu': serialOnu,
        'senalDbm': senalDbm,
        'confidence': confidence,
        'timestamp': timestamp.toIso8601String(),
      };
}
