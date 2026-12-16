import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/route_estimate.dart';
import 'eta_providers.dart';

/// Distancia y tiempo que faltan para la entrega.
class EtaCard extends ConsumerWidget {
  const EtaCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eta = ref.watch(etaProvider);
    final scheme = Theme.of(context).colorScheme;
    void refresh() => ref.read(etaProvider.notifier).refresh();

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: switch (eta.status) {
              EtaStatus.waitingPosition => const _Message(
                icon: Icons.hourglass_empty_rounded,
                text:
                    'El tiempo de llegada aparecerá cuando llegue la '
                    'posición del vehículo.',
              ),
              EtaStatus.failed => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Message(
                    icon: Icons.error_outline_rounded,
                    color: scheme.error,
                    text: 'No se pudo calcular el tiempo de llegada',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
              _ => _Estimate(
                estimate: eta.estimate,
                loading: eta.status == EtaStatus.loading,
                onRefresh: refresh,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color ?? Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _Estimate extends StatelessWidget {
  const _Estimate({
    required this.estimate,
    required this.loading,
    required this.onRefresh,
  });

  final RouteEstimate? estimate;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final estimate = this.estimate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _Value(
                icon: Icons.schedule_rounded,
                label: 'Tiempo restante',
                value: estimate?.durationLabel,
              ),
            ),
            Expanded(
              child: _Value(
                icon: Icons.route_rounded,
                label: 'Distancia por carretera',
                value: estimate?.distanceLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 4,
          child: loading ? const LinearProgressIndicator() : null,
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                estimate == null
                    ? 'Calculando'
                    : 'Calculado a las '
                          '${TimeOfDay.fromDateTime(estimate.computedAt).format(context)}'
                          ', sin tráfico',
              ),
            ),
            TextButton.icon(
              onPressed: loading ? null : onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            value ?? '--',
            key: ValueKey(value),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
