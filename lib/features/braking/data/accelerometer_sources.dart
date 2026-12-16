import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

import '../domain/sensor.dart';

class DeviceAccelerometerSource implements AccelerometerSource {
  @override
  Stream<double> magnitudes() {
    return userAccelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).map((e) => sqrt(e.x * e.x + e.y * e.y + e.z * e.z));
  }
}

class SimulatedAccelerometerSource implements AccelerometerSource {
  static const brakeMagnitude = 7.5;
  static const _brakeDuration = Duration(milliseconds: 400);
  static const _sampling = Duration(milliseconds: 50);

  /// Lectura en reposo que fija el control deslizante.
  double level = 0;

  int _pendingBrakeSamples = 0;

  void simulateBrake() {
    _pendingBrakeSamples =
        _brakeDuration.inMilliseconds ~/ _sampling.inMilliseconds;
  }

  @override
  Stream<double> magnitudes() {
    return Stream.periodic(_sampling, (_) {
      if (_pendingBrakeSamples == 0) return level;
      _pendingBrakeSamples--;
      return brakeMagnitude;
    });
  }
}
