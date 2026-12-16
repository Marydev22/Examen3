import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/supabase_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/chat_message.dart';
import 'chat_providers.dart';

/// Lista de mensajes, con el más reciente abajo.
class ChatFeed extends ConsumerWidget {
  const ChatFeed({super.key, required this.viewer});

  final Sender viewer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(chatMessagesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Notice(
            icon: Icons.cloud_off_rounded,
            text: 'No se pudo cargar el chat. ${describeDataError(error)}',
            onRetry: () => ref.invalidate(chatMessagesProvider),
          ),
          data: (messages) => messages.isEmpty
              ? const _Notice(
                  icon: Icons.forum_outlined,
                  text: 'Aún no hay mensajes en este traslado.',
                )
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) => _Bubble(
                    message: messages[messages.length - 1 - index],
                    viewer: viewer,
                  ),
                ),
        );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.viewer});

  final ChatMessage message;
  final Sender viewer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSystem = message.sender == Sender.system;
    final isMine = message.sender == viewer;
    final sentAt = message.createdAt;
    var time = TimeOfDay.fromDateTime(sentAt).format(context);
    // En el historial de días anteriores la hora sola no basta.
    if (!DateUtils.isSameDay(sentAt, DateTime.now())) {
      time = '${sentAt.day}/${sentAt.month}, $time';
    }
    final author = switch (message.sender) {
      Sender.system => 'Sistema',
      Sender.driver => 'Conductor',
      Sender.supervisor => 'Supervisor',
    };

    return Align(
      alignment: isSystem
          ? Alignment.center
          : (isMine ? Alignment.centerRight : Alignment.centerLeft),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: isSystem
              ? AppColors.coral.withValues(alpha: 0.18)
              : (isMine ? scheme.primary : scheme.surfaceContainer),
          borderRadius: BorderRadius.circular(14),
          border: isSystem ? Border.all(color: AppColors.coral) : null,
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: isMine && !isSystem ? scheme.onPrimary : scheme.onSurface,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSystem)
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: AppColors.coral,
                ),
              Text(message.body),
              const SizedBox(height: 2),
              Text(
                isMine ? time : '$author, $time',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
