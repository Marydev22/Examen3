class GeoPoint {
  const GeoPoint(this.lat, this.lng, {this.speed});

  final double lat;
  final double lng;
  final double? speed;
}

/// Última posición que el conductor envió.
class VehiclePosition {
  const VehiclePosition(this.point, this.recordedAt);

  final GeoPoint point;
  final DateTime recordedAt;
}

enum LocationAccess { granted, denied, deniedForever, serviceOff }

abstract interface class LocationSource {
  Future<LocationAccess> ensureAccess();

  /// Abre los ajustes del sistema para resolver [access].
  Future<void> openSettings(LocationAccess access);

  Stream<GeoPoint> positions();

  /// Última posición conocida, o `null` si no se puede obtener.
  Future<GeoPoint?> current();
}

abstract interface class PositionRepository {
  Future<void> save(GeoPoint point, DateTime at);

  /// La posición más reciente del traslado, en tiempo real.
  Stream<VehiclePosition?> watchLatest();
}
