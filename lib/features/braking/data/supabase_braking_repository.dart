import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/trip.dart';
import '../domain/register_braking.dart';

class SupabaseBrakingRepository implements BrakingRepository {
  SupabaseBrakingRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> save(BrakingEvent event) {
    return _client.from('braking_events').insert({
      'trip_id': Trip.id,
      'magnitude': event.magnitude,
      'lat': event.position?.lat,
      'lng': event.position?.lng,
      'source': event.source.name,
      'is_dangerous': event.isDangerous,
      'occurred_at': event.occurredAt.toUtc().toIso8601String(),
    });
  }
}
