import '../../location/domain/location.dart';

class RouteEstimate {
  const RouteEstimate({
    required this.distanceMeters,
    required this.duration,
    required this.path,
    required this.computedAt,
  });

  final double distanceMeters;
  final Duration duration;

  /// Trazado por carretera, para dibujarlo en el mapa.
  final List<GeoPoint> path;
  final DateTime computedAt;

  String get distanceLabel => distanceMeters < 1000
      ? '${distanceMeters.round()} m'
      : '${(distanceMeters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  String get durationLabel {
    if (duration.inSeconds < 60) return 'Menos de 1 min';
    final minutes = (duration.inSeconds / 60).round();
    if (minutes < 60) return '$minutes min';
    return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')} min';
  }
}

abstract interface class RouteService {
  /// Lanza una excepción si no se puede calcular.
  Future<RouteEstimate> route(GeoPoint from, GeoPoint to);
}
