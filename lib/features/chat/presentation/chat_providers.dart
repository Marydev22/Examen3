import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_provider.dart';
import '../data/supabase_chat_repository.dart';
import '../domain/chat_message.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => SupabaseChatRepository(ref.watch(supabaseProvider)),
);

final chatMessagesProvider = StreamProvider.autoDispose<List<ChatMessage>>(
  (ref) => ref.watch(chatRepositoryProvider).watch(),
  // El error se muestra con un botón para reintentar.
  retry: (_, _) => null,
);
