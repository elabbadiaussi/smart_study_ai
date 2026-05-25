import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

/// Petit objet qui regroupe le résultat de la géolocalisation :
/// les coordonnées GPS + un nom lisible (ville, pays).
class LocationInfo {
  final double latitude;
  final double longitude;
  final String city; // ex: "Agadir"
  final String country; // ex: "Maroc"

  const LocationInfo({
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.country,
  });

  /// Texte court à afficher, ex : "Agadir, Maroc"
  String get label {
    if (city.isEmpty && country.isEmpty) return 'Position inconnue';
    if (city.isEmpty) return country;
    if (country.isEmpty) return city;
    return '$city, $country';
  }

  /// Coordonnées formatées, ex : "30.4202, -9.5982"
  String get coordinates =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
}

/// Exception lisible que l'UI peut afficher directement à l'utilisateur.
class LocationException implements Exception {
  final String message;
  LocationException(this.message);
  @override
  String toString() => message;
}

/// Service central de géolocalisation.
///
/// Utilisation simple :
/// ```dart
/// final info = await LocationService.getCurrentLocation();
/// print(info.label); // "Agadir, Maroc"
/// ```
class LocationService {
  LocationService._(); // pas d'instanciation, tout est statique

  /// Récupère la position actuelle + le nom de la ville.
  ///
  /// Gère automatiquement :
  /// - l'activation du GPS,
  /// - la demande de permission,
  /// - la conversion coordonnées -> ville (reverse geocoding).
  ///
  /// Lève une [LocationException] avec un message clair en cas de problème.
  static Future<LocationInfo> getCurrentLocation() async {
    // 1️⃣ Vérifier que le service de localisation (GPS) est activé
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationException(
        'La localisation est désactivée. Active le GPS dans tes réglages.',
      );
    }

    // 2️⃣ Vérifier / demander la permission
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw LocationException('Permission de localisation refusée.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Permission refusée définitivement. Active-la dans les réglages de l\'app.',
      );
    }

    // 3️⃣ Récupérer la position GPS
    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        // timeLimit: Duration(seconds: 15),
      ),
    );

    // 4️⃣ Convertir les coordonnées en nom de ville (reverse geocoding)
    String city = '';
    String country = '';
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        city = p.locality?.isNotEmpty == true
            ? p.locality!
            : (p.subAdministrativeArea ?? p.administrativeArea ?? '');
        country = p.country ?? '';
      }
    } catch (_) {
      // Si le reverse geocoding échoue (ex: pas de réseau), on garde
      // quand même les coordonnées GPS. Pas besoin de tout faire planter.
    }

    return LocationInfo(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
      country: country,
    );
  }

  /// Distance en mètres entre deux points GPS.
  /// Pratique si tu veux plus tard "lieux d'étude à proximité".
  static double distanceBetween({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }

  /// Ouvre les réglages de l'app (utile si permission refusée définitivement).
  static Future<void> openSettings() => Geolocator.openAppSettings();
}