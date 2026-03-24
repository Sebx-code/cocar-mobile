import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/message.dart';
import 'supabase_service.dart';

class MessageService {
  static final _db = SupabaseService.client;

  /// Récupère toutes les conversations de l'utilisateur connecté
  static Future<List<Conversation>> getConversations() async {
    final userId = SupabaseService.currentUserId!;

    final data = await _db
        .from('conversations')
        .select('''
          *,
          conversation_user!inner(user_id, last_read_at),
          participants:conversation_user(
            user:profiles(id, name, avatar)
          ),
          trip:trips(id, departure_city, arrival_city, departure_date),
          last_message:messages(content, created_at, sender_id)
        ''')
        .eq('conversation_user.user_id', userId)
        .order('last_message_at', ascending: false);

    return (data as List).map((e) => Conversation.fromJson(e)).toList();
  }

  /// Récupère les messages d'une conversation
  static Future<List<Message>> getMessages(dynamic conversationId) async {
    final data = await _db
        .from('messages')
        .select('''
          *,
          sender:profiles!messages_sender_id_fkey(id, name, avatar)
        ''')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    // Marquer les messages comme lus
    await markAsRead(conversationId);

    return (data as List).map((e) => Message.fromJson(e)).toList();
  }

  /// Envoie un message
  static Future<Message> sendMessage({
    required dynamic conversationId,
    required String content,
    String type = 'text',
  }) async {
    final userId = SupabaseService.currentUserId!;

    final data = await _db
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': userId,
          'content': content,
          'type': type,
        })
        .select('''
          *,
          sender:profiles!messages_sender_id_fkey(id, name, avatar)
        ''')
        .single();

    // Mettre à jour last_message_at de la conversation
    await _db
        .from('conversations')
        .update({'last_message_at': DateTime.now().toIso8601String()})
        .eq('id', conversationId);

    return Message.fromJson(data);
  }

  /// Crée ou récupère une conversation pour un trajet entre deux utilisateurs
  static Future<Conversation> getOrCreateConversation({
    required dynamic tripId,
    required String otherUserId,
  }) async {
    final userId = SupabaseService.currentUserId!;

    // Chercher une conversation existante pour ce trajet entre ces deux utilisateurs
    final existing = await _db
        .from('conversations')
        .select('''
          id,
          conversation_user!inner(user_id)
        ''')
        .eq('trip_id', tripId)
        .eq('conversation_user.user_id', userId);

    if (existing.isNotEmpty) {
      // Vérifier si l'autre utilisateur est aussi dans cette conversation
      for (final conv in existing as List) {
        final participants = await _db
            .from('conversation_user')
            .select('user_id')
            .eq('conversation_id', conv['id']);

        final userIds = (participants as List).map((p) => p['user_id']).toSet();
        if (userIds.contains(userId) && userIds.contains(otherUserId)) {
          return await _getConversationById(conv['id']);
        }
      }
    }

    // Créer une nouvelle conversation
    final conv = await _db
        .from('conversations')
        .insert({'trip_id': tripId, 'type': 'trip'})
        .select()
        .single();

    final convId = conv['id'];

    // Ajouter les participants
    await _db.from('conversation_user').insert([
      {'conversation_id': convId, 'user_id': userId},
      {'conversation_id': convId, 'user_id': otherUserId},
    ]);

    return await _getConversationById(convId);
  }

  /// Récupère une conversation par ID
  static Future<Conversation> _getConversationById(dynamic convId) async {
    final data = await _db
        .from('conversations')
        .select('''
          *,
          participants:conversation_user(
            user:profiles(id, name, avatar)
          ),
          trip:trips(id, departure_city, arrival_city, departure_date)
        ''')
        .eq('id', convId)
        .single();

    return Conversation.fromJson(data);
  }

  /// Marque les messages d'une conversation comme lus
  static Future<void> markAsRead(dynamic conversationId) async {
    final userId = SupabaseService.currentUserId!;
    await _db
        .from('conversation_user')
        .update({'last_read_at': DateTime.now().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('user_id', userId);
  }

  /// Compte les messages non lus
  static Future<int> getUnreadCount() async {
    final userId = SupabaseService.currentUserId!;

    // Récupérer les conversations de l'utilisateur
    final participations = await _db
        .from('conversation_user')
        .select('conversation_id, last_read_at')
        .eq('user_id', userId);

    int total = 0;
    for (final p in participations as List) {
      final lastRead = p['last_read_at'];
      var query = _db
          .from('messages')
          .select('id')
          .eq('conversation_id', p['conversation_id'])
          .neq('sender_id', userId);

      if (lastRead != null) {
        query = query.gt('created_at', lastRead);
      }

      final result = await query;
      total += (result as List).length;
    }
    return total;
  }

  /// Écoute en temps réel les nouveaux messages d'une conversation
  static RealtimeChannel watchMessages(
      dynamic conversationId, void Function(Message) onMessage) {
    return _db
        .channel('messages_$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) async {
            try {
              final data = await _db
                  .from('messages')
                  .select('''
                    *,
                    sender:profiles!messages_sender_id_fkey(id, name, avatar)
                  ''')
                  .eq('id', payload.newRecord['id'])
                  .single();
              onMessage(Message.fromJson(data));
            } catch (_) {}
          },
        )
        .subscribe();
  }
}
