import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/chat.dart';
import '../models/user.dart';
import '../services/authentication.dart';
import '../services/session_controller.dart';
import '../theme/app_colors.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final _searchController = TextEditingController();
  List<ChatConversation> _conversations = [];
  bool _isLoading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    SessionController.instance.addListener(_sessionChanged);
    if (SessionController.instance.isAuthenticated) loadConversations();
  }

  @override
  void dispose() {
    SessionController.instance.removeListener(_sessionChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _sessionChanged() {
    if (!mounted) return;
    if (SessionController.instance.isAuthenticated) {
      loadConversations();
    } else {
      setState(() {
        _conversations = [];
        _error = null;
        _isLoading = false;
      });
    }
  }

  Future<void> loadConversations() async {
    if (!SessionController.instance.isAuthenticated) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final conversations = await DatabaseHelper.instance.getConversations();
      if (!mounted) return;
      setState(() {
        _conversations = conversations;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _signIn() async {
    if (!await requireAuthentication(context) || !mounted) return;
    await loadConversations();
  }

  Future<void> _startConversation() async {
    if (!await requireAuthentication(context) || !mounted) return;
    final contact = await Navigator.of(context).push<LocalUser>(
      MaterialPageRoute(builder: (_) => const DemoContactPickerScreen()),
    );
    if (contact == null || !mounted) return;
    try {
      final conversation = await DatabaseHelper.instance.startConversation(
        contactId: contact.id,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              ChatConversationScreen(conversationId: conversation.id),
        ),
      );
      if (mounted) await loadConversations();
    } catch (error) {
      if (!mounted) return;
      _showError('Unable to start this conversation: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final conversations = _conversations
        .where(
          (conversation) =>
              conversation.contactName.toLowerCase().contains(query),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 4),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Chats',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (SessionController.instance.isAuthenticated)
                IconButton(
                  tooltip: 'New conversation',
                  onPressed: _startConversation,
                  icon: const Icon(Icons.edit_square, color: AppColors.primary),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Local demo chat · messages stay on this device',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ),
        const SizedBox(height: 12),
        if (SessionController.instance.isAuthenticated)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: !SessionController.instance.isAuthenticated
              ? _ChatState(
                  icon: Icons.lock_outline,
                  message: 'Sign in to view conversations and send messages.',
                  actionLabel: 'Sign In',
                  onAction: _signIn,
                )
              : _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _ChatState(
                  icon: Icons.error_outline,
                  message: 'Unable to load conversations.',
                  actionLabel: 'Try again',
                  onAction: loadConversations,
                )
              : _conversations.isEmpty
              ? _ChatState(
                  icon: Icons.chat_bubble_outline_rounded,
                  message:
                      'No conversations yet. Start one with a registered demo account.',
                  actionLabel: 'New conversation',
                  onAction: _startConversation,
                )
              : conversations.isEmpty
              ? const _ChatState(
                  icon: Icons.search_off_rounded,
                  message: 'No conversations match that name.',
                )
              : RefreshIndicator(
                  onRefresh: loadConversations,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    itemCount: conversations.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      indent: 76,
                      color: AppColors.divider,
                    ),
                    itemBuilder: (context, index) {
                      final conversation = conversations[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.sky,
                          foregroundColor: AppColors.primaryDark,
                          child: Text(_initials(conversation.contactName)),
                        ),
                        title: Text(
                          conversation.contactName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          conversation.lastMessage ??
                              'No messages yet · Tap to chat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatConversationTime(
                                conversation.lastMessageAt,
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                            if (conversation.unreadCount > 0) ...[
                              const SizedBox(height: 5),
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  conversation.unreadCount > 99
                                      ? '99+'
                                      : '${conversation.unreadCount}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        onTap: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => ChatConversationScreen(
                                conversationId: conversation.id,
                              ),
                            ),
                          );
                          if (mounted) await loadConversations();
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class DemoContactPickerScreen extends StatefulWidget {
  const DemoContactPickerScreen({super.key});

  @override
  State<DemoContactPickerScreen> createState() =>
      _DemoContactPickerScreenState();
}

class _DemoContactPickerScreenState extends State<DemoContactPickerScreen> {
  late final Future<List<LocalUser>> _contacts = DatabaseHelper.instance
      .getChatContacts();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New conversation')),
      body: FutureBuilder<List<LocalUser>>(
        future: _contacts,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ChatState(
              icon: Icons.error_outline,
              message: 'Unable to load registered demo accounts.',
              actionLabel: 'Try again',
              onAction: () => setState(() {}),
            );
          }
          final contacts = snapshot.data ?? [];
          if (contacts.isEmpty) {
            return const _ChatState(
              icon: Icons.people_outline,
              message:
                  'No other registered demo accounts are available yet. Create another local demo account to test both sides of a chat.',
            );
          }
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  'Choose a registered account on this device. Messages are not delivered to another device.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
              ...contacts.map(
                (contact) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.sky,
                    foregroundColor: AppColors.primaryDark,
                    child: Text(_initials(contact.name)),
                  ),
                  title: Text(contact.name),
                  subtitle: Text(contact.email),
                  onTap: () => Navigator.of(context).pop(contact),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ChatConversationScreen extends StatefulWidget {
  final int conversationId;

  const ChatConversationScreen({super.key, required this.conversationId});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  ChatConversation? _conversation;
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final conversation = await DatabaseHelper.instance.getConversation(
        widget.conversationId,
      );
      final messages = await DatabaseHelper.instance.getMessages(
        widget.conversationId,
      );
      if (!mounted) return;
      setState(() {
        _conversation = conversation;
        _messages = messages;
        _isLoading = false;
      });
      _scrollToLatest();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _send() async {
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a message before sending.')),
      );
      return;
    }
    setState(() => _isSending = true);
    try {
      final message = await DatabaseHelper.instance.sendMessage(
        conversationId: widget.conversationId,
        body: _messageController.text,
      );
      if (!mounted) return;
      _messageController.clear();
      setState(() {
        _messages = [..._messages, message];
        _isSending = false;
      });
      await _loadConversationMetadata();
      _scrollToLatest();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save message: $error')));
    }
  }

  Future<void> _loadConversationMetadata() async {
    try {
      final conversation = await DatabaseHelper.instance.getConversation(
        widget.conversationId,
      );
      if (mounted) setState(() => _conversation = conversation);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to refresh conversation: $error')),
        );
      }
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversation = _conversation;
    return Scaffold(
      appBar: AppBar(title: Text(conversation?.contactName ?? 'Conversation')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.sky,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: const Text(
              'Local demo chat. Messages are saved on this device only.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.primaryDark),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _ChatState(
                    icon: Icons.error_outline,
                    message: 'Unable to load this conversation.',
                    actionLabel: 'Try again',
                    onAction: _loadMessages,
                  )
                : _messages.isEmpty
                ? const _ChatState(
                    icon: Icons.waving_hand_outlined,
                    message:
                        'No messages yet. Send a message to start this conversation.',
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isMine =
                          message.senderId == SessionController.instance.userId;
                      return _MessageBubble(message: message, isMine: isMine);
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Write a message',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _isSending ? null : _send,
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;

  const _MessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    final alignment = isMine ? Alignment.centerRight : Alignment.centerLeft;
    final color = isMine ? AppColors.primary : AppColors.sky;
    final foreground = isMine ? Colors.white : AppColors.textDark;
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMine ? 16 : 4),
              bottomRight: Radius.circular(isMine ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    message.senderName,
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.75),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(message.body, style: TextStyle(color: foreground)),
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  _formatTime(message.createdAt),
                  style: TextStyle(
                    color: foreground.withValues(alpha: 0.72),
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _ChatState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first.characters.first.toUpperCase();
  return '${parts.first.characters.first}${parts.last.characters.first}'
      .toUpperCase();
}

String _formatTime(String? value) {
  if (value == null) return '';
  final date = DateTime.tryParse(value);
  if (date == null) return '';
  final local = date.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

String _formatConversationTime(String? value) {
  if (value == null) return '';
  final date = DateTime.tryParse(value);
  if (date == null) return '';
  final local = date.toLocal();
  final now = DateTime.now();
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return _formatTime(value);
  }
  return '${local.month}/${local.day}';
}
