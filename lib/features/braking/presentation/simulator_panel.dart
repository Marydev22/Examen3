import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/accelerometer_sources.dart';
import '../domain/sensor.dart';
import 'braking_providers.dart';

/// Controles de prueba. Viven fuera de la pantalla del conductor.
class SimulatorPanel extends ConsumerStatefulWidget {
  const SimulatorPanel({super.key});

  @override
  ConsumerState<SimulatorPanel> createState() => _SimulatorPanelState();
}

class _SimulatorPanelState extends ConsumerState<SimulatorPanel> {
  Timer? _cooldown;

  @override
  void dispose() {
    _cooldown?.cancel();
    super.dispose();
  }

  void _simulateBrake() {
    ref.read(sensorModeProvider.notifier).select(SensorMode.simulated);
    ref.read(simulatedAccelerometerProvider).simulateBrake();
    // El detector ignora una segunda frenada durante 2 segundos.
    setState(() {
      _cooldown = Timer(const Duration(milliseconds: 2500), () {
        setState(() => _cooldown = null);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final simulated = ref.watch(sensorModeProvider) == SensorMode.simulated;
    final source = ref.watch(simulatedAccelerometerProvider);
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.science_rounded, color: scheme.primary),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Modo simulado')),
                  Switch(
                    value: simulated,
                    onChanged: (value) => ref
                        .read(sensorModeProvider.notifier)
                        .select(value ? SensorMode.simulated : SensorMode.real),
                  ),
                ],
              ),
              Slider(
                value: source.level,
                max: 12,
                label: '${source.level.toStringAsFixed(1)} m/s²',
                divisions: 120,
                semanticFormatterCallback: (value) =>
                    'Lectura simulada ${value.toStringAsFixed(1)}',
                onChanged: simulated
                    ? (value) => setState(() => source.level = value)
                    : null,
              ),
              FilledButton.icon(
                onPressed: _cooldown == null ? _simulateBrake : null,
                icon: const Icon(Icons.emergency_rounded),
                label: Text(
                  _cooldown == null
                      ? 'Simular frenazo'
                      : 'Frenando a ${SimulatedAccelerometerSource.brakeMagnitude} m/s²',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
