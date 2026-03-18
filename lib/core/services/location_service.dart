/// Geolocator + geofencing para detectar "en casa cliente" por dirección.
/// SPEC 3.4: Auto-status "En sitio" cuando el técnico entra en geofence.
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  static const double _radioGeofenceM = 100.0;

  /// Solicita permisos de ubicación. Retorna true si concedidos.
  static Future<bool> requestPermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// Geocodifica una dirección a lat/lng. Retorna null si falla.
  static Future<Position?> geocodeAddress(String address) async {
    if (address.isEmpty) return null;
    try {
      final locations = await locationFromAddress(address);
      if (locations.isEmpty) return null;
      final loc = locations.first;
      return Position(
        latitude: loc.latitude,
        longitude: loc.longitude,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// Obtiene la posición actual del dispositivo.
  static Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Distancia en metros entre dos posiciones.
  static double distanceInMeters(Position a, Position b) {
    return Geolocator.distanceBetween(
      a.latitude, a.longitude,
      b.latitude, b.longitude,
    );
  }

  /// True si [current] está dentro de [radiusM] metros de [target].
  static bool isWithinRadius(
    Position current,
    Position target, {
    double radiusM = _radioGeofenceM,
  }) {
    return distanceInMeters(current, target) <= radiusM;
  }
}
