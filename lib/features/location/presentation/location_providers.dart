import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_provider.dart';
import '../data/geolocator_location_source.dart';
import '../data/supabase_position_repository.dart';
import '../domain/location.dart';
import '../domain/position_sharing.dart';

final locationSourceProvider = Provider<LocationSource>(
  (ref) => GeolocatorLocationSource(),
);

final positionRepositoryProvider = Provider<PositionRepository>(
  (ref) => SupabasePositionRepository(ref.watch(supabaseProvider)),
);

/// Posición que ve el supervisor.
final vehiclePositionProvider = StreamProvider.autoDispose<VehiclePosition?>(
  (ref) => ref.watch(positionRepositoryProvider).watchLatest(),
  retry: (_, _) => null,
);

typedef SharingState = ({SharingStatus status, Object? error});

/// Vive solo mientras la pantalla del conductor está abierta.
final positionSharingProvider =
    NotifierProvider.autoDispose<PositionSharingController, SharingState>(
      PositionSharingController.new,
    );

class PositionSharingController extends Notifier<SharingState> {
  late PositionSharing _sharing;

  @override
  SharingState build() {
    _sharing = PositionSharing(
      ref.watch(locationSourceProvider),
      ref.watch(positionRepositoryProvider),
      onStatus: (status, error) => state = (status: status, error: error),
    );
    ref.onDispose(_sharing.stop);
    _sharing.start();
    return (status: SharingStatus.starting, error: null);
  }

  Future<void> stop() {
    state = (status: SharingStatus.stopped, error: null);
    return _sharing.stop();
  }
}
