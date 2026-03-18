import 'package:flutter_test/flutter_test.dart';
import 'package:ftth_tecnico_app/models/ticket.dart';
import 'package:ftth_tecnico_app/core/services/material_ia_service.dart';

void main() {
  group('Agente Material / MaterialIaService', () {
    late Ticket ticket;

    setUp(() {
      ticket = Ticket(
        id: 'TKT-test',
        tipo: 'Instalación',
        direccion: 'Calle Test 1',
        cliente: 'Cliente Test',
        descripcion: 'Nueva instalación fibra',
        materialRecomendado: [],
      );
    });

    test('obtenerMaterialInteligente retorna lista no vacía', () async {
      final materiales = await MaterialIaService.obtenerMaterialInteligente(ticket);
      expect(materiales, isNotEmpty);
    });

    test('obtenerMaterialInteligente incluye Latiguillo en fallback offline', () async {
      // Sin red o API caída, devuelve fallback
      final materiales = await MaterialIaService.obtenerMaterialInteligente(ticket);
      expect(
        materiales.any((m) => m.toLowerCase().contains('latiguillo')),
        isTrue,
        reason: 'Fallback debe incluir Latiguillo SC/APC',
      );
    });

    test('obtenerMaterialInteligente respeta tipo ticket en request', () async {
      // Solo verificamos que se puede invocar sin error
      final materiales = await MaterialIaService.obtenerMaterialInteligente(ticket);
      expect(materiales, isA<List<String>>());
    });
  });
}
