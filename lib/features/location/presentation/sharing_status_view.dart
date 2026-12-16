import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/supabase_provider.dart';
import '../domain/location.dart';
import '../domain/position_sharing.dart';
import 'location_providers.dart';

/// Estado del envío de posición, con la salida cuando falta el permiso.
class SharingStatusView extends ConsumerWidget {
  const SharingStatusView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sharing = ref.watch(positionSharingProvider);
    final scheme = Theme.of(context).colorScheme;

    final blocked = switch (sharing.status) {
      SharingStatus.denied => LocationAccess.denied,
      SharingStatus.deniedForever => LocationAccess.deniedForever,
      SharingStatus.serviceOff => LocationAccess.serviceOff,
      _ => null,
    };
    if (blocked != null) return _Blocked(access: blocked);

    final (icon, text) = switch (sharing.status) {
      SharingStatus.sharing => (
        Icons.gps_fixed_rounded,
        'Enviando posición cada 15 segundos',
      ),
      SharingStatus.failed => (
        Icons.cloud_off_rounded,
        'Posición sin enviar. ${describeDataError(sharing.error ?? '')}',
      ),
      SharingStatus.stopped => (Icons.gps_off_rounded, 'Envío detenido'),
      _ => (Icons.gps_not_fixed_rounded, 'Buscando GPS'),
    };
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _Blocked extends ConsumerWidget {
  const _Blocked({required this.access});

  final LocationAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final serviceOff = access == LocationAccess.serviceOff;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.location_off_rounded, color: scheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  serviceOff
                      ? 'El GPS está apagado'
                      : 'Falta el permiso de ubicación',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Tu ubicación sirve para que el supervisor vea por dónde va el '
            'vehículo, calcule cuánto falta para la entrega y sepa dónde '
            'ocurrió cada frenazo.',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.end,
            children: [
              if (access != LocationAccess.denied)
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(locationSourceProvider).openSettings(access),
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Abrir ajustes'),
                ),
              TextButton.icon(
                // Vuelve a pedir el permiso y reinicia el envío.
                onPressed: () => ref.invalidate(positionSharingProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(
                  access == LocationAccess.denied
                      ? 'Permitir ubicación'
                      : 'Ya lo activé',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
