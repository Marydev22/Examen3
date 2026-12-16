import 'package:geolocator/geolocator.dart';

import '../domain/location.dart';

class GeolocatorLocationSource implements LocationSource {
  GeoPoint? _last;

  @override
  Future<LocationAccess> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Future<void> openSettings(LocationAccess access) async {
    if (access == LocationAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Stream<GeoPoint> positions() {
    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: const Duration(seconds: 5),
      ),
    ).map((position) => _last = _toPoint(position));
  }

  @override
  Future<GeoPoint?> current() async {
    if (_last != null) return _last;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 5),
        ),
      );
      return _last = _toPoint(position);
    } catch (_) {
      // Sin permiso o sin señal: el frenazo se guarda sin posición.
      return null;
    }
  }

  GeoPoint _toPoint(Position p) =>
      GeoPoint(p.latitude, p.longitude, speed: p.speed);
}
