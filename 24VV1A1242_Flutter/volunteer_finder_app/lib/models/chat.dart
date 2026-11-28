class Chat {
  final String chatId;
  final String requesterId;
  final String volunteerId;
  final String requestId;
  final DateTime createdAt;
  final String lastMessage;
  final DateTime lastMessageAt;

  const Chat({
    required this.chatId,
    required this.requesterId,
    required this.volunteerId,
    required this.requestId,
    required this.createdAt,
    this.lastMessage = '',
    required this.lastMessageAt,
  });

  bool includes(String userId) =>
      userId == requesterId || userId == volunteerId;

  Chat copyWith({String? lastMessage, DateTime? lastMessageAt}) {
    return Chat(
      chatId: chatId,
      requesterId: requesterId,
      volunteerId: volunteerId,
      requestId: requestId,
      createdAt: createdAt,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }
}