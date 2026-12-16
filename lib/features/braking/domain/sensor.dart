enum SensorMode { real, simulated }

abstract interface class AccelerometerSource {
  /// Magnitud de la aceleración sin gravedad, en m/s². En reposo ronda 0.
  Stream<double> magnitudes();
}
