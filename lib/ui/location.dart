// Phone GPS position (geolocator). Returns null with a French message when
// the position cannot be obtained.

import 'package:geolocator/geolocator.dart';

import '../core/geo.dart';

class LocationResult {
  const LocationResult({this.point, this.error});
  final GeoPoint? point;
  final String? error;
}

Future<LocationResult> currentLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult(error: 'La localisation (GPS) est désactivée sur le téléphone.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return const LocationResult(error: 'Autorisation de localisation refusée.');
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
    );
    final point = GeoPoint(pos.latitude, pos.longitude);
    if (!GrandTunisArea.contains(point)) {
      return const LocationResult(error: 'Votre position est hors du Grand Tunis.');
    }
    return LocationResult(point: point);
  } catch (_) {
    return const LocationResult(error: 'Position introuvable. Réessayez à l’extérieur ou choisissez sur la carte.');
  }
}
