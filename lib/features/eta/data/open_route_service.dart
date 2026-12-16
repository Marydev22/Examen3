import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../location/domain/location.dart';
import '../domain/route_estimate.dart';

class OpenRouteService implements RouteService {
  OpenRouteService({required this.client, required this.apiKey});

  final http.Client client;
  final String apiKey;

  static final _url = Uri.parse(
    'https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson',
  );

  @override
  Future<RouteEstimate> route(GeoPoint from, GeoPoint to) async {
    if (apiKey.isEmpty) {
      throw StateError('Falta ORS_API_KEY en el archivo .env');
    }
    final response = await client
        .post(
          _url,
          headers: {
            'Authorization': apiKey,
            'Content-Type': 'application/json',
          },
          // La API espera longitud y luego latitud.
          body: jsonEncode({
            'coordinates': [
              [from.lng, from.lat],
              [to.lng, to.lat],
            ],
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw http.ClientException('OpenRouteService ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final feature = (body['features'] as List).first as Map<String, dynamic>;
    final summary = feature['properties']['summary'] as Map<String, dynamic>;
    final coordinates = feature['geometry']['coordinates'] as List;

    return RouteEstimate(
      // Al estar ya en el destino, la API omite estos campos.
      distanceMeters: (summary['distance'] as num? ?? 0).toDouble(),
      duration: Duration(seconds: (summary['duration'] as num? ?? 0).round()),
      path: [
        for (final pair in coordinates.cast<List>())
          GeoPoint((pair[1] as num).toDouble(), (pair[0] as num).toDouble()),
      ],
      computedAt: DateTime.now(),
    );
  }
}
