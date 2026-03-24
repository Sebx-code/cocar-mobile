class Conversation {
  final int id;
  final String? type;
  final String? lastMessageAt;
  final List<Map<String, dynamic>> participants;
  final Map<String, dynamic>? trip;

  Conversation({
    required this.id,
    this.type,
    this.lastMessageAt,
    required this.participants,
    this.trip,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    // Extraire les participants depuis conversation_user
    List<Map<String, dynamic>> parts = [];
    if (json['participants'] != null) {
      for (final p in json['participants'] as List) {
        if (p['user'] != null) parts.add(Map<String, dynamic>.from(p['user']));
      }
    }

    Map<String, dynamic>? tripData;
    if (json['trip'] != null) {
      tripData = Map<String, dynamic>.from(json['trip']);
    }

    return Conversation(
      id: json['id'] ?? 0,
      type: json['type'],
      lastMessageAt: json['last_message_at'],
      participants: parts,
      trip: tripData,
    );
  }
}

class Message {
  final int id;
  final int conversationId;
  final String senderId;
  final String content;
  final String type;
  final bool isRead;
  final String createdAt;
  final Map<String, dynamic>? sender;

  Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.sender,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] ?? 0,
      conversationId: json['conversation_id'] ?? 0,
      senderId: json['sender_id']?.toString() ?? '',
      content: json['content'] ?? '',
      type: json['type'] ?? 'text',
      isRead: json['is_read'] == true,
      createdAt: json['created_at'] ?? '',
      sender: json['sender'] != null ? Map<String, dynamic>.from(json['sender']) : null,
    );
  }
}
