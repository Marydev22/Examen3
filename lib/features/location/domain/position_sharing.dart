import 'dart:async';

import 'location.dart';

enum SharingStatus {
  starting,
  sharing,
  denied,
  deniedForever,
  serviceOff,
  failed,
  stopped,
}

/// Envía la posición del conductor cada [interval] hasta que se llama a [stop].
class PositionSharing {
  PositionSharing(
    this._source,
    this._repository, {
    required this.onStatus,
    this.interval = const Duration(seconds: 15),
    this.clock = DateTime.now,
  });

  final LocationSource _source;
  final PositionRepository _repository;
  final void Function(SharingStatus status, Object? error) onStatus;
  final Duration interval;
  final DateTime Function() clock;

  StreamSubscription<GeoPoint>? _subscription;
  Timer? _timer;
  GeoPoint? _latest;
  bool _active = false;

  Future<void> start() async {
    _active = true;
    final access = await _source.ensureAccess();
    // El usuario pudo salir mientras se pedía el permiso.
    if (!_active) return;

    final blocked = switch (access) {
      LocationAccess.granted => null,
      LocationAccess.denied => SharingStatus.denied,
      LocationAccess.deniedForever => SharingStatus.deniedForever,
      LocationAccess.serviceOff => SharingStatus.serviceOff,
    };
    if (blocked != null) {
      onStatus(blocked, null);
      return;
    }

    _subscription = _source.positions().listen(
      _onPosition,
      onError: (Object error) => _report(SharingStatus.failed, error),
    );
  }

  Future<void> stop() async {
    _active = false;
    _timer?.cancel();
    _timer = null;
    await _subscription?.cancel();
    _subscription = null;
  }

  void _onPosition(GeoPoint point) {
    if (!_active) return;
    _latest = point;
    if (_timer != null) return;
    // La primera se envía enseguida; después, al ritmo del temporizador,
    // aunque el vehículo esté detenido.
    _timer = Timer.periodic(interval, (_) => _send());
    _send();
  }

  Future<void> _send() async {
    final point = _latest;
    if (!_active || point == null) return;
    try {
      await _repository.save(point, clock());
      _report(SharingStatus.sharing);
    } catch (error) {
      _report(SharingStatus.failed, error);
    }
  }

  void _report(SharingStatus status, [Object? error]) {
    if (_active) onStatus(status, error);
  }
}
