class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
  final bool isMe;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestamp,
    required this.isMe,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'isMe': isMe,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      text: map['text'] ?? '',
      timestamp: DateTime.parse(map['timestamp']),
      isMe: map['isMe'] ?? false,
    );
  }
}

class Conversation {
  final String id;
  final String itemId;
  final String itemName;
  final String otherUserId;
  final String otherUserName;
  final List<ChatMessage> messages;
  final DateTime lastMessageAt;

  Conversation({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.otherUserId,
    required this.otherUserName,
    required this.messages,
    required this.lastMessageAt,
  });

  ChatMessage? get lastMessage => messages.isNotEmpty ? messages.last : null;
}
