import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/env.dart';
import '../../../core/constants/trip.dart';
import '../../location/domain/location.dart';
import '../../location/presentation/location_providers.dart';
import '../data/open_route_service.dart';
import '../domain/route_estimate.dart';

final routeServiceProvider = Provider<RouteService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return OpenRouteService(client: client, apiKey: Env.orsKey);
});

enum EtaStatus { waitingPosition, loading, ready, failed }

typedef EtaState = ({EtaStatus status, RouteEstimate? estimate});

final etaProvider = NotifierProvider.autoDispose<EtaController, EtaState>(
  EtaController.new,
);

/// Consulta la ruta al abrir la pantalla y cuando se pide actualizar.
class EtaController extends Notifier<EtaState> {
  static const _delivery = GeoPoint(Trip.deliveryLat, Trip.deliveryLng);

  @override
  EtaState build() {
    ref.listen(vehiclePositionProvider, (_, next) {
      // Solo la primera posición dispara la consulta: cuida la cuota.
      if (state.status == EtaStatus.waitingPosition && next.value != null) {
        refresh();
      }
    });
    if (ref.read(vehiclePositionProvider).value != null) {
      Future.microtask(refresh);
    }
    return (status: EtaStatus.waitingPosition, estimate: null);
  }

  Future<void> refresh() async {
    if (!ref.mounted || state.status == EtaStatus.loading) return;
    final position = ref.read(vehiclePositionProvider).value;
    if (position == null) return;

    state = (status: EtaStatus.loading, estimate: state.estimate);
    try {
      final estimate = await ref
          .read(routeServiceProvider)
          .route(position.point, _delivery);
      if (!ref.mounted) return;
      state = (status: EtaStatus.ready, estimate: estimate);
    } catch (_) {
      if (!ref.mounted) return;
      state = (status: EtaStatus.failed, estimate: null);
    }
  }
}
