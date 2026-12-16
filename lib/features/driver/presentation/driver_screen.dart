import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/trip.dart';
import '../../../core/data/supabase_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../braking/domain/brake_detector.dart';
import '../../braking/domain/register_braking.dart';
import '../../braking/domain/sensor.dart';
import '../../braking/presentation/braking_providers.dart';
import '../../braking/presentation/g_meter.dart';
import '../../chat/domain/chat_message.dart';
import '../../chat/presentation/chat_view.dart';
import '../../location/presentation/location_providers.dart';
import '../../location/presentation/sharing_status_view.dart';

class DriverScreen extends ConsumerWidget {
  const DriverScreen({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monitor = ref.watch(brakeMonitorProvider);
    final simulated = ref.watch(sensorModeProvider) == SensorMode.simulated;
    // Mantiene el envío de posición mientras la pantalla esté abierta.
    ref.watch(positionSharingProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Conductor'),
        actions: [
          IconButton(
            tooltip: 'Chat',
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => showChatSheet(context, Sender.driver),
          ),
          TextButton.icon(
            onPressed: () {
              ref.read(positionSharingProvider.notifier).stop();
              onExit();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Salir'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          const Text('Traslado ${Trip.id}, ${Trip.vehicle}'),
          const SizedBox(height: 8),
          const SharingStatusView(),
          const SizedBox(height: 12),
          Center(child: _SourceBadge(simulated: simulated)),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: GMeter(
              value: monitor.magnitude,
              threshold: BrakeDetector().threshold,
            ),
          ),
          if (monitor.sensorFailed)
            const Text(
              'Este teléfono no entrega lecturas del acelerómetro.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.coral),
            ),
          const SizedBox(height: 12),
          Text(
            'Frenazos registrados',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (monitor.results.isEmpty)
            const Text('Ninguno por ahora.')
          else
            for (final result in monitor.results)
              _BrakingTile(
                key: ValueKey(result.event.occurredAt),
                result: result,
              ),
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.simulated});

  final bool simulated;

  @override
  Widget build(BuildContext context) {
    final color = simulated ? AppColors.lime : AppColors.aqua;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(simulated),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              simulated ? Icons.science_rounded : Icons.sensors_rounded,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Text(simulated ? 'Lectura simulada' : 'Lectura real'),
          ],
        ),
      ),
    );
  }
}

class _BrakingTile extends StatelessWidget {
  const _BrakingTile({super.key, required this.result});

  final BrakingResult result;

  @override
  Widget build(BuildContext context) {
    final event = result.event;
    final position = event.position;
    final error = result.saveError ?? result.alertError;

    final status = error != null
        ? 'Sin enviar. ${describeDataError(error)}'
        : event.isDangerous
        ? 'Supervisor avisado'
        : 'Guardado';
    final place = position == null
        ? 'sin posición'
        : '${position.lat.toStringAsFixed(5)}, '
              '${position.lng.toStringAsFixed(5)}';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          event.isDangerous
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline_rounded,
          color: event.isDangerous || error != null
              ? AppColors.coral
              : AppColors.aqua,
        ),
        title: Text(status),
        subtitle: Text(
          '${TimeOfDay.fromDateTime(event.occurredAt).format(context)}, '
          '${event.magnitude.toStringAsFixed(1)} m/s², $place',
        ),
      ),
    );
  }
}
