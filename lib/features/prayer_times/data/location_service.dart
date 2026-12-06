import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

sealed class LocationResult {}

final class LocationFound extends LocationResult {
  LocationFound(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}

/// Permission denied, now or permanently.
final class LocationDenied extends LocationResult {}

/// Location services off, timeout, or any other failure.
final class LocationUnavailable extends LocationResult {}

abstract interface class LocationService {
  /// Asks the OS for permission only when [requestPermission] is true.
  Future<LocationResult> locate({required bool requestPermission});
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationResult> locate({required bool requestPermission}) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return LocationDenied();
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationUnavailable();
      }
      try {
        final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 10),
          ),
        );
        return LocationFound(p.latitude, p.longitude);
      } catch (_) {
        final last = await Geolocator.getLastKnownPosition();
        if (last == null) return LocationUnavailable();
        return LocationFound(last.latitude, last.longitude);
      }
    } catch (_) {
      return LocationUnavailable();
    }
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => GeolocatorLocationService(),
);
