import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/braking/presentation/simulator_panel.dart';
import 'features/driver/presentation/driver_screen.dart';
import 'features/role_selection/domain/user_role.dart';
import 'features/role_selection/presentation/role_selection_screen.dart';
import 'features/supervisor/presentation/supervisor_screen.dart';

/// Une las features: navegación y composición de pantallas.
class TransferApp extends StatelessWidget {
  const TransferApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Traslado de vehículos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => RoleSelectionScreen(
          onRoleSelected: (role) => _enter(context, role),
        ),
      ),
    );
  }

  void _enter(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, _, _) {
          void exit() => Navigator.of(context).pop();
          return switch (role) {
            UserRole.driver => _driver(exit),
            UserRole.supervisor => SupervisorScreen(onExit: exit),
          };
        },
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  /// El simulador se monta junto a la pantalla, no dentro de ella.
  Widget _driver(VoidCallback exit) {
    return Theme(
      data: AppTheme.dark,
      child: Material(
        color: AppColors.night,
        child: Column(
          children: [
            Expanded(child: DriverScreen(onExit: exit)),
            const SimulatorPanel(),
          ],
        ),
      ),
    );
  }
}
