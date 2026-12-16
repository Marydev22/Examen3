import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_provider.dart';
import '../../chat/domain/chat_message.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../location/presentation/location_providers.dart';
import '../data/accelerometer_sources.dart';
import '../data/supabase_braking_repository.dart';
import '../domain/brake_detector.dart';
import '../domain/register_braking.dart';
import '../domain/sensor.dart';

// --- Fuente del sensor (se cambia fuera de la pantalla) ---------------------

final deviceAccelerometerProvider = Provider<AccelerometerSource>(
  (ref) => DeviceAccelerometerSource(),
);

final simulatedAccelerometerProvider = Provider(
  (ref) => SimulatedAccelerometerSource(),
);

final sensorModeProvider = NotifierProvider<SensorModeController, SensorMode>(
  SensorModeController.new,
);

class SensorModeController extends Notifier<SensorMode> {
  @override
  SensorMode build() => SensorMode.real;

  void select(SensorMode mode) => state = mode;
}

final accelerometerSourceProvider = Provider<AccelerometerSource>((ref) {
  return switch (ref.watch(sensorModeProvider)) {
    SensorMode.real => ref.watch(deviceAccelerometerProvider),
    SensorMode.simulated => ref.watch(simulatedAccelerometerProvider),
  };
});

// --- Registro ---------------------------------------------------------------

final brakingRepositoryProvider = Provider<BrakingRepository>(
  (ref) => SupabaseBrakingRepository(ref.watch(supabaseProvider)),
);

/// Dura toda la app: recuerda el último frenazo aunque se salga de la pantalla.
final registerBrakingProvider = Provider<RegisterBraking>((ref) {
  final location = ref.watch(locationSourceProvider);
  final chat = ref.watch(chatRepositoryProvider);
  return RegisterBraking(
    repository: ref.watch(brakingRepositoryProvider),
    locate: location.current,
    alertSupervisor: (message) => chat.send(Sender.system, message),
  );
});

// --- Monitoreo en vivo -------------------------------------------------------

class MonitorState {
  const MonitorState({
    this.magnitude = 0,
    this.sensorFailed = false,
    this.results = const [],
  });

  final double magnitude;
  final bool sensorFailed;

  /// Frenazos de esta sesión, el más reciente primero.
  final List<BrakingResult> results;

  MonitorState copyWith({
    double? magnitude,
    bool? sensorFailed,
    List<BrakingResult>? results,
  }) => MonitorState(
    magnitude: magnitude ?? this.magnitude,
    sensorFailed: sensorFailed ?? this.sensorFailed,
    results: results ?? this.results,
  );
}

final brakeMonitorProvider =
    NotifierProvider.autoDispose<BrakeMonitor, MonitorState>(BrakeMonitor.new);

class BrakeMonitor extends Notifier<MonitorState> {
  static const _refresh = Duration(milliseconds: 100);

  final _detector = BrakeDetector();
  StreamSubscription<double>? _subscription;
  DateTime? _lastRefresh;
  double _peak = 0;

  @override
  MonitorState build() {
    ref.listen(
      accelerometerSourceProvider,
      (_, source) => _listen(source),
      fireImmediately: false,
    );
    ref.onDispose(() => _subscription?.cancel());
    _listen(ref.read(accelerometerSourceProvider));
    return const MonitorState();
  }

  void _listen(AccelerometerSource source) {
    _subscription?.cancel();
    _detector.restart();
    _peak = 0;
    _subscription = source.magnitudes().listen(
      _onReading,
      onError: (Object _) => state = state.copyWith(sensorFailed: true),
    );
  }

  void _onReading(double magnitude) {
    final now = DateTime.now();
    if (magnitude > _peak) _peak = magnitude;
    if (_detector.add(magnitude, now)) _register(magnitude, now);

    // El sensor entrega ~50 lecturas por segundo; la pantalla usa 10.
    final last = _lastRefresh;
    if (last != null && now.difference(last) < _refresh) return;
    _lastRefresh = now;
    state = state.copyWith(magnitude: _peak, sensorFailed: false);
    _peak = 0;
  }

  Future<void> _register(double magnitude, DateTime at) async {
    final register = ref.read(registerBrakingProvider);
    final result = await register(
      magnitude: magnitude,
      source: ref.read(sensorModeProvider),
      at: at,
    );
    if (!ref.mounted) return;
    state = state.copyWith(results: [result, ...state.results.take(9)]);
  }
}
