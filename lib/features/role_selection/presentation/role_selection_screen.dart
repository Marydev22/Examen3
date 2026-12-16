import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/user_role.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key, required this.onRoleSelected});

  final ValueChanged<UserRole> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      // Sin AppBar hay que pedir iconos claros en la barra de estado.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        const _Route(),
                        const SizedBox(height: 32),
                        const Text(
                          'Traslado de vehículos',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Del patio del concesionario al punto de entrega.',
                          style: TextStyle(color: AppColors.lime, fontSize: 16),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: () => onRoleSelected(UserRole.driver),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.aqua,
                            foregroundColor: AppColors.night,
                          ),
                          icon: const Icon(Icons.directions_car_filled_rounded),
                          label: const Text('Entrar como conductor'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => onRoleSelected(UserRole.supervisor),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.ocean,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.support_agent_rounded),
                          label: const Text('Entrar como supervisor'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Recorrido del patio a la entrega; el auto avanza una sola vez al abrir.
class _Route extends StatelessWidget {
  const _Route();

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: 40,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 1400),
        curve: Curves.easeInOutCubic,
        builder: (context, progress, _) => LayoutBuilder(
          builder: (context, constraints) {
            final travel = constraints.maxWidth - 72;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                const Icon(Icons.warehouse_rounded, color: AppColors.cyan),
                Positioned(
                  left: 36,
                  width: travel * progress,
                  child: Container(height: 3, color: AppColors.cyan),
                ),
                Positioned(
                  left: 32 + (travel - 24) * progress,
                  child: const Icon(
                    Icons.local_shipping_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Icon(Icons.location_on_rounded, color: AppColors.aqua),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
