class ChatConversation {
  final int id;
  final String contactId;
  final String contactName;
  final String? lastMessage;
  final String? lastMessageAt;
  final int unreadCount;
  final int? rideId;

  const ChatConversation({
    required this.id,
    required this.contactId,
    required this.contactName,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.rideId,
  });

  factory ChatConversation.fromMap(Map<String, Object?> map) {
    return ChatConversation(
      id: map['id'] as int,
      contactId: map['contact_id'] as String,
      contactName: map['contact_name'] as String? ?? 'Unknown participant',
      lastMessage: map['last_message'] as String?,
      lastMessageAt: map['last_message_at'] as String?,
      unreadCount: (map['unread_count'] as int?) ?? 0,
      rideId: map['ride_id'] as int?,
    );
  }
}

class ChatMessage {
  final int id;
  final String senderId;
  final String senderName;
  final String body;
  final String createdAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.body,
    required this.createdAt,
    required this.isRead,
  });

  factory ChatMessage.fromMap(Map<String, Object?> map) {
    return ChatMessage(
      id: map['id'] as int,
      senderId: map['sender_id'] as String,
      senderName: map['sender_name'] as String? ?? 'Unknown participant',
      body: map['body'] as String,
      createdAt: map['created_at'] as String,
      isRead: map['is_read'] == 1,
    );
  }
}
