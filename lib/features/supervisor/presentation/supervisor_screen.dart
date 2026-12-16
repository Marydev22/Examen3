import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/trip.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/domain/chat_message.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../chat/presentation/chat_view.dart';
import '../../eta/presentation/eta_card.dart';
import '../../eta/presentation/eta_providers.dart';
import '../../location/presentation/vehicle_map.dart';

class SupervisorScreen extends ConsumerStatefulWidget {
  const SupervisorScreen({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  ConsumerState<SupervisorScreen> createState() => _SupervisorScreenState();
}

class _SupervisorScreenState extends ConsumerState<SupervisorScreen> {
  /// Alertas anteriores a esta antigüedad quedan solo en el chat.
  static const _recent = Duration(minutes: 5);

  int? _dismissedId;

  ChatMessage? _activeAlert(List<ChatMessage> messages) {
    for (final message in messages.reversed) {
      if (message.sender != Sender.system) continue;
      final old = DateTime.now().difference(message.createdAt) > _recent;
      return old || message.id == _dismissedId ? null : message;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatMessagesProvider).value ?? const [];
    final alert = _activeAlert(messages);
    final route = ref.watch(etaProvider).estimate?.path ?? const [];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Supervisor'),
        actions: [
          IconButton(
            tooltip: 'Chat',
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => showChatSheet(context, Sender.supervisor),
          ),
          TextButton.icon(
            onPressed: widget.onExit,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Salir'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Traslado ${Trip.id}, ${Trip.vehicle}'),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: alert == null
                ? const SizedBox(width: double.infinity)
                : _AlertBanner(
                    alert: alert,
                    onDismiss: () => setState(() => _dismissedId = alert.id),
                  ),
          ),
          Expanded(child: VehicleMap(route: route)),
          const EtaCard(),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.alert, required this.onDismiss});

  final ChatMessage alert;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        decoration: BoxDecoration(
          color: AppColors.coral,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.night,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                alert.body,
                style: const TextStyle(
                  color: AppColors.night,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Cerrar aviso',
              color: AppColors.night,
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
