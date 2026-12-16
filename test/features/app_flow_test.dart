import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracker_car/features/chat/domain/chat_message.dart';
import 'package:tracker_car/features/location/domain/location.dart';

import '../fakes.dart';

void main() {
  testWidgets('cada rol abre su pantalla y Salir vuelve al inicio', (
    tester,
  ) async {
    final app = Harness();
    await app.pump(tester);

    await app.enter(tester, 'supervisor');
    expect(find.text('Supervisor'), findsOneWidget);
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();

    await app.enter(tester, 'conductor');
    expect(find.text('Conductor'), findsOneWidget);
    expect(find.text('Lectura real'), findsOneWidget);
    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar como conductor'), findsOneWidget);
  });

  testWidgets('envía cada 15 segundos y deja de hacerlo al salir', (
    tester,
  ) async {
    final app = Harness();
    await app.pump(tester);
    await app.enter(tester, 'conductor');

    app.location.controller.add(const GeoPoint(-0.2, -78.49));
    await tester.pump();
    expect(app.positions.saved, hasLength(1));

    await tester.pump(const Duration(seconds: 14));
    expect(app.positions.saved, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    expect(app.positions.saved, hasLength(2));

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 45));
    expect(app.location.controller.hasListener, isFalse);
    expect(app.positions.saved, hasLength(2));
  });

  testWidgets('sin permiso explica para qué se necesita la ubicación', (
    tester,
  ) async {
    final app = Harness()..location.access = LocationAccess.denied;
    await app.pump(tester);
    await app.enter(tester, 'conductor');

    expect(find.text('Falta el permiso de ubicación'), findsOneWidget);
    expect(find.textContaining('Tu ubicación sirve para'), findsOneWidget);
    expect(tester.takeException(), isNull);

    app.location.access = LocationAccess.granted;
    await tester.tap(find.text('Permitir ubicación'));
    await tester.pumpAndSettle();
    expect(find.text('Falta el permiso de ubicación'), findsNothing);
  });

  testWidgets('la cámara sigue al vehículo sin recargar', (tester) async {
    final app = Harness()..positions.publish(const GeoPoint(-0.18, -78.47));
    await app.pump(tester);
    await app.enter(tester, 'supervisor');

    MapCamera camera() => tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;

    expect(camera().zoom, 16);
    expect(camera().center.latitude, closeTo(-0.18, 1e-6));

    app.positions.publish(const GeoPoint(-0.19, -78.48));
    await tester.pumpAndSettle();
    expect(camera().center.latitude, closeTo(-0.19, 1e-6));
    expect(camera().center.longitude, closeTo(-78.48, 1e-6));

    // Vista general: la cámara queda quieta y se mueve el marcador.
    await tester.tap(find.byTooltip('Ver vehículo y entrega'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delivery-marker')), findsOneWidget);
    final vehicle = find.byKey(const Key('vehicle-marker'));
    final before = tester.getCenter(vehicle);
    final center = camera().center;

    app.positions.publish(const GeoPoint(-0.195, -78.484));
    await tester.pumpAndSettle();
    expect(tester.getCenter(vehicle), isNot(before));
    expect(camera().center, center);

    await tester.tap(find.byTooltip('Seguir al vehículo'));
    await tester.pumpAndSettle();
    expect(camera().center.latitude, closeTo(-0.195, 1e-6));
  });

  testWidgets('muestra distancia y tiempo, y Actualizar consulta otra vez', (
    tester,
  ) async {
    final app = Harness()..positions.publish(const GeoPoint(-0.18, -78.47));
    await app.pump(tester);
    await app.enter(tester, 'supervisor');

    expect(find.text('15 min'), findsOneWidget);
    expect(find.text('7,2 km'), findsOneWidget);
    expect(app.route.calls, 1);

    // Las posiciones nuevas no gastan cuota por sí solas.
    app.positions.publish(const GeoPoint(-0.19, -78.48));
    await tester.pumpAndSettle();
    expect(app.route.calls, 1);

    app.route.meters = 850;
    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(find.text('850 m'), findsOneWidget);
    expect(app.route.calls, 2);
  });

  testWidgets('si la API falla ofrece Reintentar', (tester) async {
    final app = Harness()
      ..positions.publish(const GeoPoint(-0.18, -78.47))
      ..route.fail = true;
    await app.pump(tester);
    await app.enter(tester, 'supervisor');

    expect(
      find.text('No se pudo calcular el tiempo de llegada'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    app.route.fail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('15 min'), findsOneWidget);
  });

  testWidgets('el chat muestra historial y lo nuevo sin recargar', (
    tester,
  ) async {
    final app = Harness();
    await app.chat.send(Sender.driver, 'Salgo del patio');
    await app.chat.send(Sender.system, 'Alerta de prueba');
    await app.pump(tester);
    await app.enter(tester, 'supervisor');
    await tester.tap(find.byTooltip('Chat'));
    await tester.pumpAndSettle();

    // Las alertas se distinguen de lo que escriben las personas.
    expect(find.textContaining('Conductor, '), findsOneWidget);
    expect(find.textContaining('Sistema, '), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Salgo del patio')).dy,
      lessThan(tester.getTopLeft(find.text('Alerta de prueba').last).dy),
    );

    // Mensaje del otro dispositivo.
    await app.chat.send(Sender.driver, 'Voy en camino');
    await tester.pumpAndSettle();
    expect(find.text('Voy en camino'), findsOneWidget);

    // Mensaje propio.
    await tester.enterText(find.byType(TextField), '  Recibido  ');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
    expect(app.chat.messages.last.body, 'Recibido');
    expect(app.chat.messages.last.sender, Sender.supervisor);
    expect(find.text('Recibido'), findsOneWidget);
  });

  testWidgets('dos frenazos simulados dejan una alerta en el chat', (
    tester,
  ) async {
    final app = Harness();
    await app.pump(tester);
    await app.enter(tester, 'conductor');

    Future<void> simulate() async {
      await tester.tap(find.text('Simular frenazo'));
      // El detector usa el reloj real; las esperas también deben serlo.
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await simulate();
    expect(find.text('Lectura simulada'), findsOneWidget);
    expect(find.text('Guardado'), findsOneWidget);
    expect(app.chat.messages, isEmpty);

    await simulate();
    expect(find.text('Supervisor avisado'), findsOneWidget);
    expect(app.chat.messages.single.sender, Sender.system);
  });
}
