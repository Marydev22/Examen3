enum Sender { driver, supervisor, system }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.body,
    required this.createdAt,
  });

  final int id;
  final Sender sender;
  final String body;
  final DateTime createdAt;
}

abstract interface class ChatRepository {
  /// Mensajes del traslado, del más antiguo al más reciente, en tiempo real.
  Stream<List<ChatMessage>> watch();

  Future<void> send(Sender sender, String body);
}
