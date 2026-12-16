/// Decide cuándo una serie de lecturas es un frenazo brusco.
class BrakeDetector {
  BrakeDetector({
    this.threshold = 4.0,
    this.minDuration = const Duration(milliseconds: 100),
    this.lockout = const Duration(seconds: 2),
  });

  /// m/s². Se ajusta tras probar con el teléfono fijo en el vehículo.
  final double threshold;

  /// Descarta golpes instantáneos.
  final Duration minDuration;

  /// Evita que una sola frenada cuente dos veces.
  final Duration lockout;

  DateTime? _aboveSince;
  DateTime? _lastDetection;
  bool _armed = true;

  /// Devuelve `true` solo en la lectura que completa un frenazo.
  bool add(double magnitude, DateTime at) {
    if (magnitude < threshold) {
      _aboveSince = null;
      _armed = true;
      return false;
    }
    final since = _aboveSince ??= at;
    final last = _lastDetection;
    if (!_armed ||
        at.difference(since) < minDuration ||
        (last != null && at.difference(last) < lockout)) {
      return false;
    }
    _armed = false;
    _lastDetection = at;
    return true;
  }

  /// Se usa al cambiar de fuente para no mezclar lecturas.
  void restart() {
    _aboveSince = null;
    _armed = true;
  }
}
