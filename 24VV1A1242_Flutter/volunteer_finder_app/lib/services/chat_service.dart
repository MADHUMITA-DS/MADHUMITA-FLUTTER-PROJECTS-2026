import '../models/chat.dart';
import '../models/message.dart';
import '../models/session_request.dart';
import '../models/app_user.dart';
import '../utils/helpers.dart';
import 'database_store.dart';

class ChatService {
  final DatabaseStore _store;

  ChatService(this._store);

  Chat? chatById(String chatId) => _store.chats[chatId];

  Chat? chatByRequest(String requestId) {
    for (final chat in _store.chats.values) {
      if (chat.requestId == requestId) return chat;
    }
    return null;
  }

  Chat getOrCreate({required AppUser requester, required AppUser volunteer, required SessionRequest request}) {
    final existing = chatByRequest(request.requestId);
    if (existing != null) return existing;

    final chatId = Helpers.chatIdFor(requester.uid, volunteer.uid);
    final existingById = _store.chats[chatId];
    if (existingById != null) return existingById;

    final now = DateTime.now();
    final chat = Chat(
      chatId: chatId,
      requesterId: requester.uid,
      volunteerId: volunteer.uid,
      requestId: request.requestId,
      createdAt: now,
      lastMessage: '',
      lastMessageAt: now,
    );
    _store.chats[chatId] = chat;
    _store.refresh();
    return chat;
  }

  List<Chat> chatsForUser(String uid) {
    final list = _store.chats.values
        .where((c) => c.includes(uid))
        .toList();
    list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    return list;
  }

  List<Message> messagesFor(String chatId) {
    final list = _store.messages[chatId] ?? const <Message>[];
    final sorted = List<Message>.of(list)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sorted;
  }

  Message? lastMessageFor(String chatId) {
    final messages = messagesFor(chatId);
    return messages.isEmpty ? null : messages.last;
  }

  Future<Message> sendMessage({
    required String chatId,
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final now = DateTime.now();
    final message = Message(
      messageId: _store.newId(),
      chatId: chatId,
      senderId: senderId,
      receiverId: receiverId,
      text: text,
      timestamp: now,
    );
    _store.messages.putIfAbsent(chatId, () => []).add(message);
    final chat = _store.chats[chatId];
    if (chat != null) {
      _store.chats[chatId] = chat.copyWith(
        lastMessage: text,
        lastMessageAt: now,
      );
    }
    _store.refresh();
    return message;
  }

  void deleteChat(String chatId) {
    _store.chats.remove(chatId);
    _store.messages.remove(chatId);
    _store.refresh();
  }
}