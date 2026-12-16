import 'package:flutter_test/flutter_test.dart';
import 'package:tracker_car/features/braking/domain/brake_detector.dart';
import 'package:tracker_car/features/braking/domain/register_braking.dart';
import 'package:tracker_car/features/braking/domain/sensor.dart';
import 'package:tracker_car/features/location/domain/location.dart';

class _Repository implements BrakingRepository {
  final saved = <BrakingEvent>[];
  bool fail = false;

  @override
  Future<void> save(BrakingEvent event) async {
    if (fail) throw Exception('sin red');
    saved.add(event);
  }
}

void main() {
  final start = DateTime(2026, 1, 1, 10);
  DateTime at(int ms) => start.add(Duration(milliseconds: ms));

  group('BrakeDetector', () {
    test('en reposo no detecta nada', () {
      final detector = BrakeDetector();
      for (var ms = 0; ms < 2000; ms += 20) {
        expect(detector.add(0.1, at(ms)), isFalse);
      }
    });

    test('ignora un golpe instantáneo', () {
      final detector = BrakeDetector();
      expect(detector.add(9, at(0)), isFalse);
      expect(detector.add(0, at(20)), isFalse);
      expect(detector.add(9, at(40)), isFalse);
    });

    test('una desaceleración sostenida cuenta una sola vez', () {
      final detector = BrakeDetector();
      var count = 0;
      for (var ms = 0; ms < 5000; ms += 20) {
        if (detector.add(7, at(ms))) count++;
      }
      expect(count, 1);
    });

    test('una sacudida repetida en la misma frenada no cuenta doble', () {
      final detector = BrakeDetector();
      var count = 0;
      for (final ms in [0, 120, 200, 220, 340]) {
        if (detector.add(ms == 200 ? 0 : 7, at(ms))) count++;
      }
      expect(count, 1);
    });
  });

  group('RegisterBraking', () {
    late _Repository repository;
    late List<String> alerts;
    late RegisterBraking register;

    setUp(() {
      repository = _Repository();
      alerts = [];
      register = RegisterBraking(
        repository: repository,
        locate: () async => const GeoPoint(-0.2, -78.49),
        alertSupervisor: (message) async => alerts.add(message),
      );
    });

    Future<BrakingResult> brake(Duration after) => register(
      magnitude: 7,
      source: SensorMode.simulated,
      at: start.add(after),
    );

    test('ESC2: aislado se guarda con posición y no avisa', () async {
      await brake(Duration.zero);
      expect(repository.saved.single.position?.lat, -0.2);
      expect(alerts, isEmpty);
    });

    test('ESC3: otro antes de un minuto avisa al supervisor', () async {
      await brake(Duration.zero);
      final second = await brake(const Duration(seconds: 59));
      expect(second.alerted, isTrue);
      expect(repository.saved.last.isDangerous, isTrue);
      expect(alerts, [RegisterBraking.alertMessage]);
    });

    test('ESC4: separados más de un minuto no avisan', () async {
      await brake(Duration.zero);
      await brake(const Duration(seconds: 61));
      expect(repository.saved, hasLength(2));
      expect(alerts, isEmpty);
    });

    test('el aviso sale aunque falle el guardado', () async {
      repository.fail = true;
      await brake(Duration.zero);
      final second = await brake(const Duration(seconds: 10));
      expect(second.saved, isFalse);
      expect(alerts, hasLength(1));
    });
  });
}
