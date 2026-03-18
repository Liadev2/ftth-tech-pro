import 'package:flutter_test/flutter_test.dart';
import 'package:ftth_tecnico_app/models/video_capture.dart';

void main() {
  group('VideoOcr / VideoCapture', () {
    test('needsManualFallback true cuando confidence < 0.75', () {
      final c = VideoCapture(
        id: 'VC-1',
        ticketId: 'TKT-1',
        idCliente: '123',
        serialOnu: 'ABC123',
        senalDbm: '-20',
        confidence: 0.5,
        timestamp: DateTime.now(),
      );
      expect(c.needsManualFallback, isTrue);
    });

    test('needsManualFallback false cuando confidence >= 0.75', () {
      final c = VideoCapture(
        id: 'VC-2',
        ticketId: 'TKT-2',
        idCliente: '456',
        serialOnu: 'XYZ789',
        senalDbm: '-18.5',
        confidence: 0.85,
        timestamp: DateTime.now(),
      );
      expect(c.needsManualFallback, isFalse);
    });

    test('toJson incluye todos los campos de metadata', () {
      final c = VideoCapture(
        id: 'VC-3',
        ticketId: 'TKT-3',
        idCliente: '789',
        serialOnu: 'ONU12345',
        senalDbm: '-22',
        confidence: 0.8,
        timestamp: DateTime(2026, 3, 18, 12, 0),
      );
      final json = c.toJson();
      expect(json['id'], 'VC-3');
      expect(json['ticketId'], 'TKT-3');
      expect(json['idCliente'], '789');
      expect(json['serialOnu'], 'ONU12345');
      expect(json['senalDbm'], '-22');
      expect(json['confidence'], 0.8);
      expect(json['timestamp'], isNotEmpty);
    });
  });
}
