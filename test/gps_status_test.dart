import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ftth_tecnico_app/core/services/location_service.dart';

void main() {
  group('GPS / LocationService', () {
    test('distanceInMeters calcula distancia entre dos posiciones', () {
      // Marbella aprox: 36.5, -4.9
      final a = Position(
        latitude: 36.5,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      // ~1km al norte
      final b = Position(
        latitude: 36.509,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      final dist = LocationService.distanceInMeters(a, b);
      expect(dist, greaterThan(800));
      expect(dist, lessThan(1200));
    });

    test('isWithinRadius true cuando distancia <= 100m', () {
      final centro = Position(
        latitude: 36.5,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      // ~50m de distancia (aprox 0.00045 grados lat)
      final cercano = Position(
        latitude: 36.50045,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      expect(LocationService.isWithinRadius(cercano, centro), isTrue);
    });

    test('isWithinRadius false cuando distancia > 100m', () {
      final centro = Position(
        latitude: 36.5,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      final lejano = Position(
        latitude: 36.52,
        longitude: -4.9,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      expect(LocationService.isWithinRadius(lejano, centro), isFalse);
    });
  });
}
