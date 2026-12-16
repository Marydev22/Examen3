import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/trip.dart';
import '../../../core/data/supabase_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/location.dart';
import 'location_providers.dart';

/// Proveedor de teselas en un solo lugar, para poder cambiarlo.
final mapTileLayerProvider = Provider<Widget>(
  (ref) => TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    // La política de OSM exige identificar la aplicación.
    userAgentPackageName: 'com.example.tracker_car',
  ),
);

const _delivery = LatLng(Trip.deliveryLat, Trip.deliveryLng);

LatLng _toLatLng(GeoPoint point) => LatLng(point.lat, point.lng);

/// Mapa con el punto de entrega fijo y el vehículo en tiempo real.
class VehicleMap extends ConsumerStatefulWidget {
  const VehicleMap({super.key, this.route = const []});

  final List<GeoPoint> route;

  @override
  ConsumerState<VehicleMap> createState() => _VehicleMapState();
}

class _VehicleMapState extends ConsumerState<VehicleMap>
    with SingleTickerProviderStateMixin {
  /// Zoom de seguimiento: unas pocas cuadras, para notar cada avance.
  static const _followZoom = 16.0;

  final _controller = MapController();
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..addListener(_onGlide);

  LatLng? _from;
  LatLng? _to;
  bool _ready = false;
  bool _following = true;

  /// Punto donde se dibuja el vehículo mientras se desliza.
  LatLng? get _vehicle {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return null;
    if (!_glide.isAnimating) return to;
    final t = Curves.easeInOut.transform(_glide.value);
    return LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
  }

  @override
  void dispose() {
    _glide.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onPosition(VehiclePosition? position) {
    if (position == null) return;
    final target = _toLatLng(position.point);
    if (target == _to) return;
    final current = _vehicle;
    _from = current ?? target;
    _to = target;
    if (current == null) {
      setState(() {});
      _centerOnVehicle();
    } else {
      _glide.forward(from: 0);
    }
  }

  void _onGlide() {
    setState(() {});
    _centerOnVehicle();
  }

  /// La cámara acompaña al vehículo hasta que el usuario mueve el mapa.
  void _centerOnVehicle() {
    final vehicle = _vehicle;
    if (_ready && _following && vehicle != null) {
      _controller.move(vehicle, _followZoom);
    }
  }

  void _follow() {
    setState(() => _following = true);
    _centerOnVehicle();
  }

  /// Vista general con el vehículo y el punto de entrega.
  void _showBoth() {
    final vehicle = _vehicle;
    if (!_ready || vehicle == null) return;
    setState(() => _following = false);
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: [vehicle, _delivery],
        padding: const EdgeInsets.all(56),
        maxZoom: _followZoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(vehiclePositionProvider);
    final position = async.value;
    final vehicle = _vehicle;

    ref.listen(vehiclePositionProvider, (_, next) => _onPosition(next.value));

    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: _delivery,
            initialZoom: 14,
            onMapReady: () {
              _ready = true;
              _onPosition(ref.read(vehiclePositionProvider).value);
              _centerOnVehicle();
            },
            onPositionChanged: (_, hasGesture) {
              if (hasGesture && _following) {
                setState(() => _following = false);
              }
            },
          ),
          children: [
            ref.watch(mapTileLayerProvider),
            if (widget.route.length > 1)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: widget.route.map(_toLatLng).toList(),
                    strokeWidth: 5,
                    color: AppColors.ocean,
                  ),
                ],
              ),
            const MarkerLayer(
              markers: [
                Marker(
                  point: _delivery,
                  width: 48,
                  height: 48,
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.location_on_rounded,
                    key: Key('delivery-marker'),
                    size: 48,
                    color: AppColors.night,
                    semanticLabel: 'Punto de entrega',
                  ),
                ),
              ],
            ),
            if (vehicle != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: vehicle,
                    width: 44,
                    height: 44,
                    child: const _VehicleIcon(),
                  ),
                ],
              ),
            // La atribución a OpenStreetMap es obligatoria y visible.
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
            ),
          ],
        ),
        Positioned(
          left: 12,
          top: 12,
          right: 72,
          child: _Status(position: position, error: async.error),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: IconButton.filled(
            tooltip: _following
                ? 'Ver vehículo y entrega'
                : 'Seguir al vehículo',
            onPressed: _following ? _showBoth : _follow,
            icon: Icon(
              _following
                  ? Icons.zoom_out_map_rounded
                  : Icons.navigation_rounded,
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleIcon extends StatelessWidget {
  const _VehicleIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('vehicle-marker'),
      decoration: BoxDecoration(
        color: AppColors.aqua,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.night, width: 3),
      ),
      child: const Icon(
        Icons.directions_car_filled_rounded,
        color: AppColors.night,
        semanticLabel: 'Vehículo',
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.position, required this.error});

  final VehiclePosition? position;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final position = this.position;
    final text = error != null
        ? 'Sin posición en vivo. ${describeDataError(error)}'
        : position == null
        ? 'Esperando la posición del conductor'
        : 'Última posición: '
              '${TimeOfDay.fromDateTime(position.recordedAt).format(context)}';

    return Align(
      alignment: Alignment.topLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text),
      ),
    );
  }
}
