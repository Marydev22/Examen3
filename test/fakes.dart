import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracker_car/app.dart';
import 'package:tracker_car/features/braking/domain/register_braking.dart';
import 'package:tracker_car/features/braking/domain/sensor.dart';
import 'package:tracker_car/features/braking/presentation/braking_providers.dart';
import 'package:tracker_car/features/chat/domain/chat_message.dart';
import 'package:tracker_car/features/chat/presentation/chat_providers.dart';
import 'package:tracker_car/features/eta/domain/route_estimate.dart';
import 'package:tracker_car/features/eta/presentation/eta_providers.dart';
import 'package:tracker_car/features/location/domain/location.dart';
import 'package:tracker_car/features/location/presentation/location_providers.dart';
import 'package:tracker_car/features/location/presentation/vehicle_map.dart';

class FakeLocation implements LocationSource {
  LocationAccess access = LocationAccess.granted;
  final controller = StreamController<GeoPoint>.broadcast();

  @override
  Future<LocationAccess> ensureAccess() async => access;

  @override
  Future<void> openSettings(LocationAccess access) async {}

  @override
  Stream<GeoPoint> positions() => controller.stream;

  @override
  Future<GeoPoint?> current() async => const GeoPoint(-0.2, -78.49);
}

class FakePositions implements PositionRepository {
  final saved = <GeoPoint>[];
  final _live = StreamController<VehiclePosition?>.broadcast();
  VehiclePosition? latest;

  @override
  Future<void> save(GeoPoint point, DateTime at) async {
    saved.add(point);
    publish(point, at);
  }

  void publish(GeoPoint point, [DateTime? at]) {
    latest = VehiclePosition(point, at ?? DateTime.now());
    _live.add(latest);
  }

  @override
  Stream<VehiclePosition?> watchLatest() async* {
    yield latest;
    yield* _live.stream;
  }
}

class FakeBraking implements BrakingRepository {
  final saved = <BrakingEvent>[];

  @override
  Future<void> save(BrakingEvent event) async => saved.add(event);
}

class FakeChat implements ChatRepository {
  final messages = <ChatMessage>[];
  final _live = StreamController<List<ChatMessage>>.broadcast();

  @override
  Stream<List<ChatMessage>> watch() async* {
    yield List.of(messages);
    yield* _live.stream;
  }

  @override
  Future<void> send(Sender sender, String body) async {
    messages.add(
      ChatMessage(
        id: messages.length + 1,
        sender: sender,
        body: body,
        createdAt: DateTime.now(),
      ),
    );
    _live.add(List.of(messages));
  }
}

class FakeRoute implements RouteService {
  bool fail = false;
  int calls = 0;
  double meters = 7154;

  @override
  Future<RouteEstimate> route(GeoPoint from, GeoPoint to) async {
    calls++;
    if (fail) throw Exception('sin servicio');
    return RouteEstimate(
      distanceMeters: meters,
      duration: const Duration(seconds: 896),
      path: [from, to],
      computedAt: DateTime.now(),
    );
  }
}

class _RestingSensor implements AccelerometerSource {
  @override
  Stream<double> magnitudes() => const Stream.empty();
}

/// La app completa con todo lo externo sustituido.
class Harness {
  final location = FakeLocation();
  final positions = FakePositions();
  final braking = FakeBraking();
  final chat = FakeChat();
  final route = FakeRoute();

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationSourceProvider.overrideWithValue(location),
          positionRepositoryProvider.overrideWithValue(positions),
          brakingRepositoryProvider.overrideWithValue(braking),
          chatRepositoryProvider.overrideWithValue(chat),
          routeServiceProvider.overrideWithValue(route),
          mapTileLayerProvider.overrideWithValue(const SizedBox.shrink()),
          deviceAccelerometerProvider.overrideWithValue(_RestingSensor()),
        ],
        child: const TransferApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String role) async {
    await tester.tap(find.text('Entrar como $role'));
    await tester.pumpAndSettle();
  }
}
