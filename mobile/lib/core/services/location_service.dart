import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationAccess {
  granted,

  /// Not asked yet, or refused in a way that lets the app ask again.
  askable,

  /// Refused for good. Only the phone's settings can change it.
  blocked,

  /// Location is switched off for the whole phone.
  off,
}

class LocationFix {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;
}

abstract interface class LocationService {
  Future<LocationAccess> access();

  /// Shows the phone's permission question.
  Future<LocationAccess> request();

  /// Reads the position once. Null if it could not be found in time.
  Future<LocationFix?> current();
  Future<void> openSettings();
}

class PlatformLocationService implements LocationService {
  const PlatformLocationService();

  static const _timeLimit = Duration(seconds: 15);

  Future<LocationAccess> _from(LocationPermission permission) async {
    switch (permission) {
      case LocationPermission.denied || LocationPermission.unableToDetermine:
        return LocationAccess.askable;
      case LocationPermission.deniedForever:
        return LocationAccess.blocked;
      case LocationPermission.whileInUse || LocationPermission.always:
        return await Geolocator.isLocationServiceEnabled()
            ? LocationAccess.granted
            : LocationAccess.off;
    }
  }

  @override
  Future<LocationAccess> access() async =>
      _from(await Geolocator.checkPermission());

  @override
  Future<LocationAccess> request() async =>
      _from(await Geolocator.requestPermission());

  @override
  Future<LocationFix?> current() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: _timeLimit),
      );
      return LocationFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
      );
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const PlatformLocationService(),
);
