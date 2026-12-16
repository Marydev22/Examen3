import '../../location/domain/location.dart';
import 'sensor.dart';

class BrakingEvent {
  const BrakingEvent({
    required this.magnitude,
    required this.source,
    required this.occurredAt,
    required this.isDangerous,
    this.position,
  });

  final double magnitude;
  final SensorMode source;
  final DateTime occurredAt;

  /// Hubo otro frenazo menos de un minuto antes.
  final bool isDangerous;
  final GeoPoint? position;
}

abstract interface class BrakingRepository {
  Future<void> save(BrakingEvent event);
}

class BrakingResult {
  const BrakingResult(this.event, {this.saveError, this.alertError});

  final BrakingEvent event;
  final Object? saveError;
  final Object? alertError;

  bool get saved => saveError == null;
  bool get alerted => event.isDangerous && alertError == null;
}

/// Guarda cada frenazo y avisa al supervisor si hay dos en menos de un minuto.
class RegisterBraking {
  RegisterBraking({
    required this.repository,
    required this.locate,
    required this.alertSupervisor,
    this.window = const Duration(minutes: 1),
  });

  final BrakingRepository repository;
  final Future<GeoPoint?> Function() locate;
  final Future<void> Function(String message) alertSupervisor;
  final Duration window;

  static const alertMessage =
      'Alerta de conducción peligrosa: dos frenazos bruscos en menos de un minuto.';

  DateTime? _previous;

  Future<BrakingResult> call({
    required double magnitude,
    required SensorMode source,
    required DateTime at,
  }) async {
    final previous = _previous;
    // Se fija antes de cualquier espera para no perder un frenazo seguido.
    _previous = at;
    final isDangerous = previous != null && at.difference(previous) < window;

    final event = BrakingEvent(
      magnitude: magnitude,
      source: source,
      occurredAt: at,
      isDangerous: isDangerous,
      position: await locate(),
    );

    // Un fallo al guardar no debe impedir el aviso.
    final saveError = await _attempt(() => repository.save(event));
    final alertError = isDangerous
        ? await _attempt(() => alertSupervisor(alertMessage))
        : null;

    return BrakingResult(event, saveError: saveError, alertError: alertError);
  }

  Future<Object?> _attempt(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } catch (error) {
      return error;
    }
  }
}
