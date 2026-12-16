import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tracker_car/features/eta/data/open_route_service.dart';
import 'package:tracker_car/features/location/domain/location.dart';

void main() {
  const from = GeoPoint(-0.1807, -78.4678);
  const to = GeoPoint(-0.2105, -78.4910);

  test('pide la ruta en orden longitud, latitud y lee la respuesta', () async {
    final service = OpenRouteService(
      apiKey: 'clave',
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'clave');
        expect(jsonDecode(request.body)['coordinates'], [
          [-78.4678, -0.1807],
          [-78.4910, -0.2105],
        ]);
        return http.Response(
          jsonEncode({
            'features': [
              {
                'properties': {
                  'summary': {'distance': 7154.3, 'duration': 896.4},
                },
                'geometry': {
                  'coordinates': [
                    [-78.4678, -0.1807],
                    [-78.4910, -0.2105],
                  ],
                },
              },
            ],
          }),
          200,
        );
      }),
    );

    final estimate = await service.route(from, to);
    expect(estimate.distanceLabel, '7,2 km');
    expect(estimate.durationLabel, '15 min');
    expect(estimate.path.first.lat, -0.1807);
  });

  test('un error de la API se convierte en excepción', () {
    final service = OpenRouteService(
      apiKey: 'clave',
      client: MockClient((_) async => http.Response('cuota agotada', 403)),
    );
    expect(service.route(from, to), throwsA(isA<http.ClientException>()));
  });
}
