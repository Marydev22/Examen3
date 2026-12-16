import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/trip.dart';
import '../domain/location.dart';

class SupabasePositionRepository implements PositionRepository {
  SupabasePositionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> save(GeoPoint point, DateTime at) {
    return _client.from('positions').insert({
      'trip_id': Trip.id,
      'lat': point.lat,
      'lng': point.lng,
      'speed': point.speed,
      'recorded_at': at.toUtc().toIso8601String(),
    });
  }

  @override
  Stream<VehiclePosition?> watchLatest() {
    return _client
        .from('positions')
        .stream(primaryKey: ['id'])
        .eq('trip_id', Trip.id)
        .order('recorded_at', ascending: false)
        .limit(1)
        .map((rows) => rows.isEmpty ? null : _fromRow(rows.first));
  }

  VehiclePosition _fromRow(Map<String, dynamic> row) => VehiclePosition(
    GeoPoint(
      (row['lat'] as num).toDouble(),
      (row['lng'] as num).toDouble(),
      speed: (row['speed'] as num?)?.toDouble(),
    ),
    DateTime.parse(row['recorded_at'] as String).toLocal(),
  );
}
