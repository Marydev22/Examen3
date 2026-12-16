import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/trip.dart';
import '../domain/chat_message.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<List<ChatMessage>> watch() {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('trip_id', Trip.id)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(_fromRow).toList());
  }

  @override
  Future<void> send(Sender sender, String body) {
    return _client.from('messages').insert({
      'trip_id': Trip.id,
      'sender': sender.name,
      'body': body,
    });
  }

  ChatMessage _fromRow(Map<String, dynamic> row) => ChatMessage(
    id: row['id'] as int,
    sender: Sender.values.byName(row['sender'] as String),
    body: row['body'] as String,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
  );
}
