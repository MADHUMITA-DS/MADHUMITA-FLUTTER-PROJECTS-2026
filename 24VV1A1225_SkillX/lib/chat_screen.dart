import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class ChatScreen extends StatefulWidget {
  final int connectionId;
  final String partnerId;
  final String partnerName;

  const ChatScreen({
    super.key,
    required this.connectionId,
    required this.partnerId,
    required this.partnerName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const int _maxFileSizeBytes = 10 * 1024 * 1024;

  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final ImagePicker _imagePicker = ImagePicker();

  final Map<String, Future<String>> _signedUrlCache = {};

  List<Map<String, dynamic>> _messages = [];

  RealtimeChannel? _messageChannel;

  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploading = false;
  bool _isBlocked = false;
  bool _isCheckingBlock = true;

  String? _chatError;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  @override
  void dispose() {
    if (_messageChannel != null) {
      _supabase.removeChannel(_messageChannel!);
      _messageChannel = null;
    }

    _messageController.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  Future<void> _initializeChat() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _chatError = 'Please log in again.';
        _isLoading = false;
        _isCheckingBlock = false;
      });

      return;
    }

    await _validateConnection();

    if (!mounted) return;

    if (_chatError != null) {
      setState(() {
        _isLoading = false;
        _isCheckingBlock = false;
      });

      return;
    }

    await _checkBlockStatus();

    if (!mounted) return;

    if (_isBlocked) {
      setState(() {
        _isLoading = false;
        _isCheckingBlock = false;
      });

      return;
    }

    await _loadMessages();
    await _markMessagesAsRead();
    _subscribeToMessages();

    if (!mounted) return;

    setState(() {
      _isCheckingBlock = false;
    });
  }

  Future<void> _validateConnection() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) return;

    try {
      final connection = await _supabase
          .from('connections')
          .select('id, user1_id, user2_id')
          .eq('id', widget.connectionId)
          .maybeSingle();

      if (!mounted) return;

      if (connection == null) {
        setState(() {
          _chatError = 'This connection is no longer available.';
        });

        return;
      }

      final user1Id = connection['user1_id']?.toString();
      final user2Id = connection['user2_id']?.toString();

      if (user1Id == null ||
          user2Id == null ||
          (user1Id != currentUser.id && user2Id != currentUser.id)) {
        setState(() {
          _chatError = "You don't have permission to use this chat.";
        });

        return;
      }
    } catch (e) {
      debugPrint('CHAT CONNECTION VALIDATION ERROR: $e');

      if (!mounted) return;

      setState(() {
        _chatError = "You don't have permission to use this chat.";
      });
    }
  }

  Future<void> _checkBlockStatus() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _chatError = 'Please log in again.';
      });

      return;
    }

    try {
      final rows = await _supabase
          .from('blocked_users')
          .select('id')
          .or(
            'and(blocker_id.eq.${currentUser.id},blocked_user_id.eq.${widget.partnerId}),'
            'and(blocker_id.eq.${widget.partnerId},blocked_user_id.eq.${currentUser.id})',
          );

      if (!mounted) return;

      setState(() {
        _isBlocked = (rows as List).isNotEmpty;
        _isCheckingBlock = false;
      });
    } catch (e) {
      debugPrint('BLOCK STATUS CHECK ERROR: $e');

      if (!mounted) return;

      // Do not block the chat because the check failed. The database
      // policies remain the final protection against blocked messaging.
      setState(() {
        _isBlocked = false;
        _isCheckingBlock = false;
      });
    }
  }

  Future<void> _loadMessages() async {
    if (_isBlocked) return;

    try {
      final rows = await _supabase
          .from('messages')
          .select('''
            id,
            connection_id,
            sender_id,
            message_text,
            message_type,
            file_url,
            file_name,
            is_read,
            created_at
          ''')
          .eq('connection_id', widget.connectionId)
          .order('created_at', ascending: true);

      if (!mounted) return;

      setState(() {
        _messages = List<Map<String, dynamic>>.from(rows);
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('CHAT LOAD MESSAGES ERROR: $e');

      if (!mounted) return;

      setState(() {
        _messages = [];
        _isLoading = false;
        _chatError = 'Failed to load messages. Please try again.';
      });
    }
  }

  void _sortMessages() {
    _messages.sort((a, b) {
      final aTime = DateTime.tryParse(
        a['created_at']?.toString() ?? '',
      );

      final bTime = DateTime.tryParse(
        b['created_at']?.toString() ?? '',
      );

      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return -1;
      if (bTime == null) return 1;

      return aTime.compareTo(bTime);
    });
  }

  Future<void> _markMessagesAsRead() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null || _messages.isEmpty) {
      return;
    }

    try {
      await _supabase
          .from('messages')
          .update({'is_read': true})
          .eq('connection_id', widget.connectionId)
          .eq('is_read', false)
          .neq('sender_id', currentUser.id);

      // The chatter is actively viewing this chat, so any chat
      // notifications from the partner are already "seen".
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', currentUser.id)
          .eq('type', 'message')
          .eq('related_user_id', widget.partnerId)
          .eq('is_read', false);
    } catch (e) {
      debugPrint('CHAT MARK ALL READ ERROR: $e');
    }
  }

  void _subscribeToMessages() {
    _messageChannel = _supabase
        .channel('chat-${widget.connectionId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'connection_id',
            value: widget.connectionId,
          ),
          callback: (payload) {
            final newMessage =
                Map<String, dynamic>.from(payload.newRecord);

            if (!mounted) return;

            final alreadyExists = _messages.any(
              (message) =>
                  message['id'].toString() ==
                  newMessage['id'].toString(),
            );

            if (alreadyExists) {
              return;
            }

            setState(() {
              _messages.add(newMessage);
              _sortMessages();
            });

            final currentUser = _supabase.auth.currentUser;

            if (currentUser != null &&
                newMessage['sender_id'] != currentUser.id) {
              _markSingleMessageAsRead(newMessage['id']);

              _markChatNotificationRead(
                newMessage['sender_id'],
              );
            }

            _scrollToBottom();
          },
        )
        .subscribe((status, error) {
          debugPrint(
            'CHAT REALTIME STATUS: $status error: $error',
          );

          if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) {
            _showMessage(
              'Realtime connection unavailable. Refresh the chat.',
            );
          }
        });
  }

  Future<void> _markSingleMessageAsRead(
    dynamic messageId,
  ) async {
    try {
      await _supabase
          .from('messages')
          .update({'is_read': true})
          .eq('id', messageId);
    } catch (e) {
      debugPrint('CHAT MARK ONE READ ERROR: $e');
    }
  }

  Future<void> _markChatNotificationRead(
    dynamic senderId,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null || senderId == null) {
      return;
    }

    try {
      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', currentUser.id)
          .eq('type', 'message')
          .eq('related_user_id', senderId.toString())
          .eq('is_read', false);
    } catch (e) {
      debugPrint('CHAT MARK NOTIFICATION READ ERROR: $e');
    }
  }

  Future<bool> _checkBlockedBeforeSending() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage('Please log in again.');
      return true;
    }

    if (_chatError != null) {
      _showMessage(_chatError!);
      return true;
    }

    if (_isBlocked) {
      _showBlockedMessage();
      return true;
    }

    try {
      final blockedRows = await _supabase
          .from('blocked_users')
          .select('id')
          .or(
            'and(blocker_id.eq.${currentUser.id},blocked_user_id.eq.${widget.partnerId}),'
            'and(blocker_id.eq.${widget.partnerId},blocked_user_id.eq.${currentUser.id})',
          );

      if ((blockedRows as List).isNotEmpty) {
        if (!mounted) return true;

        setState(() {
          _isBlocked = true;
        });

        _showBlockedMessage();
        return true;
      }
    } catch (e) {
      debugPrint('CHAT BLOCK RE-CHECK ERROR: $e');

      // Database policies remain the final protection.
    }

    return false;
  }

  Future<void> _sendMessage() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage('Please log in again.');
      return;
    }

    if (_isSending || _isUploading) {
      return;
    }

    final blocked = await _checkBlockedBeforeSending();

    if (blocked) {
      return;
    }

    final message = _messageController.text.trim();

    if (message.isEmpty) {
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      final inserted = await _supabase
          .from('messages')
          .insert({
            'connection_id': widget.connectionId,
            'sender_id': currentUser.id,
            'message_text': message,
            'message_type': 'text',
            'is_read': false,
          })
          .select('''
            id,
            connection_id,
            sender_id,
            message_text,
            message_type,
            file_url,
            file_name,
            is_read,
            created_at
          ''')
          .single();

      _messageController.clear();

      _addMessageIfNeeded(
        Map<String, dynamic>.from(inserted),
      );

      _notifyRecipient(
        messageText: message,
        messageType: 'text',
      );
    } catch (e) {
      debugPrint('CHAT SEND MESSAGE ERROR: $e');

      if (!mounted) return;

      _showMessage('Message could not be sent. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _showAttachmentOptions() async {
    if (_isBlocked || _isUploading || _isSending) {
      return;
    }

    FocusScope.of(context).unfocus();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SkillXColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: SkillXColors.borderStrong,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Share something',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: SkillXColors.ink,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _attachmentOption(
                        icon: Icons.photo_rounded,
                        title: 'Image',
                        gradient: SkillXColors.gradientBluePurple,
                        onTap: () {
                          Navigator.pop(context);
                          _pickImage();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _attachmentOption(
                        icon: Icons.insert_drive_file_rounded,
                        title: 'File',
                        gradient: SkillXColors.gradientPurplePink,
                        onTap: () {
                          Navigator.pop(context);
                          _pickFile();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _attachmentOption({
    required IconData icon,
    required String title,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Material(
      color: SkillXColors.surfaceSoft,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 20,
          ),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(gradient),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: SkillXTypography.bodyMedium.copyWith(
                  color: SkillXColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) {
        return;
      }

      final size = await image.length();

      if (size > _maxFileSizeBytes) {
        _showMessage('Image is too large (max 10 MB).');
        return;
      }

      await _uploadAttachment(
        bytes: await image.readAsBytes(),
        fileName: image.name,
        messageType: 'image',
      );
    } catch (e) {
      debugPrint('CHAT PICK IMAGE ERROR: $e');
      _showMessage('Unable to select image.');
    }
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles();

      if (files.isEmpty) {
        return;
      }

      final file = files.single;

      final size = await file.length();

      if (size != null && size > _maxFileSizeBytes) {
        _showMessage('File is too large (max 10 MB).');
        return;
      }

      await _uploadAttachment(
        bytes: await file.readAsBytes(),
        fileName: file.name,
        messageType: 'file',
      );
    } on Exception catch (e) {
      debugPrint('CHAT PICK FILE ERROR: $e');
      _showMessage('Unable to select file.');
    }
  }

  Future<void> _uploadAttachment({
    required Uint8List bytes,
    required String fileName,
    required String messageType,
  }) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage('Please log in again.');
      return;
    }

    if (await _checkBlockedBeforeSending()) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final safeFileName = fileName
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

      final path =
          '${currentUser.id}/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

      await _supabase.storage
          .from('chat-files')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              upsert: false,
            ),
          );

      final inserted = await _supabase
          .from('messages')
          .insert({
            'connection_id': widget.connectionId,
            'sender_id': currentUser.id,
            'message_text': null,
            'message_type': messageType,
            'file_url': path,
            'file_name': fileName,
            'is_read': false,
          })
          .select('''
            id,
            connection_id,
            sender_id,
            message_text,
            message_type,
            file_url,
            file_name,
            is_read,
            created_at
          ''')
          .single();

      _addMessageIfNeeded(
        Map<String, dynamic>.from(inserted),
      );

      _notifyRecipient(
        messageText: fileName,
        messageType: messageType,
      );

      _showMessage(
        messageType == 'image' ? 'Image sent.' : 'File sent.',
      );
    } catch (e) {
      debugPrint('CHAT UPLOAD ATTACHMENT ERROR: $e');
      _showMessage('File upload failed. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _addMessageIfNeeded(
    Map<String, dynamic> message,
  ) {
    final alreadyExists = _messages.any(
      (existing) =>
          existing['id'].toString() ==
          message['id'].toString(),
    );

    if (alreadyExists || !mounted) {
      return;
    }

    setState(() {
      _messages.add(message);
      _sortMessages();
    });

    _scrollToBottom();
  }

  Future<void> _notifyRecipient({
    required String messageText,
    required String messageType,
  }) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    try {
      // Respect the recipient's notification preference.
      final settings = await _supabase
          .from('user_settings')
          .select('notifications_enabled')
          .eq('user_id', widget.partnerId)
          .maybeSingle();

      if (settings?['notifications_enabled'] == false) {
        return;
      }

      final profile = await _supabase
          .from('profiles')
          .select('full_name')
          .eq('id', currentUser.id)
          .maybeSingle();

      final senderName =
          profile?['full_name']?.toString() ??
          currentUser.userMetadata?['full_name']?.toString() ??
          'Student';

      final preview = switch (messageType) {
        'image' => 'Sent a photo',
        'file' => 'Sent a file',
        _ => messageText,
      };

      await _supabase.from('notifications').insert({
        'user_id': widget.partnerId,
        'type': 'message',
        'title': 'New message from $senderName',
        'message': preview,
        'related_user_id': currentUser.id,
        'is_read': false,
      });
    } catch (e) {
      debugPrint('CHAT NOTIFY RECIPIENT ERROR: $e');
    }
  }

  Future<void> _openAttachment(
    Map<String, dynamic> message,
  ) async {
    final path = message['file_url']?.toString();

    if (path == null || path.isEmpty) {
      _showMessage('Attachment is unavailable.');
      return;
    }

    try {
      final signedUrl = await _supabase.storage
          .from('chat-files')
          .createSignedUrl(
            path,
            60 * 10,
          );

      final uri = Uri.parse(signedUrl);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        _showMessage('Unable to open this resource.');
      }
    } catch (e) {
      debugPrint('CHAT OPEN ATTACHMENT ERROR: $e');
      _showMessage('Unable to open this resource.');
    }
  }

  Future<String> _signUrl(String path) {
    return _signedUrlCache.putIfAbsent(
      path,
      () async {
        return _supabase.storage
            .from('chat-files')
            .createSignedUrl(path, 60 * 10);
      },
    );
  }

  void _showBlockedMessage() {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: SkillXColors.red,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text(
            'Messaging is unavailable because one of the users is blocked.',
          ),
        ),
      );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: SkillXColors.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (!_scrollController.hasClients) {
          return;
        }

        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      },
    );
  }

  String _formatTime(String? value) {
    if (value == null || value.isEmpty) {
      return '';
    }

    try {
      final date = DateTime.parse(value).toLocal();

      final hour =
          date.hour == 0 ? 12 : date.hour > 12 ? date.hour - 12 : date.hour;

      final minute = date.minute.toString().padLeft(2, '0');

      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> message,
  ) {
    final currentUserId = _supabase.auth.currentUser?.id;

    final senderId = message['sender_id']?.toString();

    final isMine = senderId != null && senderId == currentUserId;

    final type = message['message_type']?.toString() ?? 'text';

    final text = message['message_text']?.toString() ?? '';

    final fileName = message['file_name']?.toString() ?? '';

    final isRead = message['is_read'] == true;

    final time = _formatTime(
      message['created_at']?.toString(),
    );

    final Color textColor =
        isMine ? Colors.white : SkillXColors.ink;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          gradient: isMine
              ? SkillXColors.brandLinear()
              : null,
          color: isMine ? null : SkillXColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMine ? 18 : 5),
            bottomRight: Radius.circular(isMine ? 5 : 18),
          ),
          border: isMine
              ? null
              : Border.all(
                  color: SkillXColors.border,
                ),
          boxShadow: [
            BoxShadow(
              color: SkillXColors.ink.withValues(alpha: 0.05),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (type == 'image')
              _buildImageAttachment(message, isMine, fileName)
            else if (type == 'file')
              _buildFileAttachment(message, isMine, fileName)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: textColor,
                  ),
                ),
              ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isMine) ...[
                    Icon(
                      isRead
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 13,
                      color: isMine
                          ? Colors.white.withValues(alpha: 0.72)
                          : SkillXColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 10,
                      color: isMine
                          ? Colors.white.withValues(alpha: 0.72)
                          : SkillXColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildImageAttachment(
    Map<String, dynamic> message,
    bool isMine,
    String fileName,
  ) {
    final path = message['file_url']?.toString() ?? '';

    return GestureDetector(
      onTap: () => _openAttachment(message),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: path.isEmpty
                ? Container(
                    width: 200,
                    height: 130,
                    color: isMine
                        ? Colors.white.withValues(alpha: 0.10)
                        : SkillXColors.surfaceSoft,
                    child: const Icon(
                      Icons.image_rounded,
                      color: SkillXColors.textSecondary,
                      size: 34,
                    ),
                  )
                : FutureBuilder<String>(
                    future: _signUrl(path),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        final signedUrl = snapshot.data!;

                        return Image.network(
                          signedUrl,
                          width: 200,
                          height: 130,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) {
                              return child;
                            }

                            return Container(
                              width: 200,
                              height: 130,
                              color: isMine
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : SkillXColors.surfaceSoft,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: SkillXColors.blue,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stack) {
                            return Container(
                              width: 200,
                              height: 130,
                              color: isMine
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : SkillXColors.surfaceSoft,
                              child: const Icon(
                                Icons.broken_image_rounded,
                                color: SkillXColors.textSecondary,
                                size: 32,
                              ),
                            );
                          },
                        );
                      }

                      if (snapshot.hasError) {
                        debugPrint(
                          'CHAT IMAGE SIGNED URL ERROR: ${snapshot.error}',
                        );

                        return Container(
                          width: 200,
                          height: 130,
                          color: isMine
                              ? Colors.white.withValues(alpha: 0.10)
                              : SkillXColors.surfaceSoft,
                          child: const Icon(
                            Icons.broken_image_rounded,
                            color: SkillXColors.textSecondary,
                            size: 32,
                          ),
                        );
                      }

                      return Container(
                        width: 200,
                        height: 130,
                        color: isMine
                            ? Colors.white.withValues(alpha: 0.10)
                            : SkillXColors.surfaceSoft,
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: SkillXColors.blue,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (fileName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isMine
                    ? Colors.white.withValues(alpha: 0.85)
                    : SkillXColors.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFileAttachment(
    Map<String, dynamic> message,
    bool isMine,
    String fileName,
  ) {
    return InkWell(
      onTap: () => _openAttachment(message),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMine
              ? Colors.white.withValues(alpha: 0.10)
              : SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file_rounded,
              color: isMine ? Colors.white : SkillXColors.blue,
              size: 28,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                fileName.isEmpty ? 'File' : fileName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isMine ? Colors.white : SkillXColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockedChat() {
    return _buildMessageTile(
      icon: Icons.block_rounded,
      iconColor: SkillXColors.red,
      title: 'Chat unavailable',
      message:
          'You cannot message ${widget.partnerName} because one of the users is blocked.',
    );
  }

  Widget _buildErrorChat() {
    return _buildMessageTile(
      icon: Icons.error_outline_rounded,
      iconColor: SkillXColors.red,
      title: 'Chat unavailable',
      message: _chatError ?? 'Something went wrong.',
    );
  }

  Widget _buildMessageTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 44,
                color: iconColor,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: SkillXTypography.titleMedium.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: SkillXTypography.bodyMedium.copyWith(
                fontSize: 14,
                height: 1.55,
                color: SkillXColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            SkillXButton(
              onPressed: () {
                Navigator.pop(context);
              },
              type: SkillXButtonType.outline,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_rounded,
                    size: 19,
                    color: SkillXColors.blue,
                  ),
                  SizedBox(width: 8),
                  Text('Go Back'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChat() {
    return Center(
      child: SkillXEmptyState(
        icon: Icons.chat_outlined,
        iconColor: SkillXColors.blue,
        iconGradient: SkillXColors.gradientBluePurple,
        title: 'Start the conversation',
        message:
            'Send a message to ${widget.partnerName} and start your skill exchange.',
      ),
    );
  }

  Widget _buildMessageInput() {
    if (_isBlocked || _chatError != null) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          8,
          9,
          12,
          10,
        ),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          border: const Border(
            top: BorderSide(
              color: SkillXColors.border,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: SkillXColors.ink.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Material(
              color: SkillXColors.surfaceSoft,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _showAttachmentOptions,
                child: const SizedBox(
                  width: 46,
                  height: 46,
                  child: Center(
                    child: Icon(
                      Icons.add_rounded,
                      color: SkillXColors.blue,
                      size: 25,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: const TextStyle(
                    color: SkillXColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: SkillXColors.surfaceSoft,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(
                      color: SkillXColors.blue,
                      width: 1.2,
                    ),
                  ),
                ),
                onSubmitted: (_) {
                  _sendMessage();
                },
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap:
                    (_isSending || _isUploading) ? null : _sendMessage,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: SkillXColors.brandLinear(),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: (_isSending || _isUploading)
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;

    if (_isCheckingBlock) {
      body = const Center(
        child: CircularProgressIndicator(
          color: SkillXColors.blue,
        ),
      );
    } else if (_chatError != null) {
      body = _buildErrorChat();
    } else if (_isBlocked) {
      body = _buildBlockedChat();
    } else {
      body = Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: SkillXColors.blue,
                    ),
                  )
                : _messages.isEmpty
                    ? _buildEmptyChat()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          18,
                          16,
                          12,
                        ),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          return PopIn(
                            key: ValueKey(
                              _messages[index]['id'],
                            ),
                            child: _buildMessageBubble(
                              _messages[index],
                            ),
                          );
                        },
                      ),
          ),
          _buildMessageInput(),
        ],
      );
    }

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            SkillXAvatar(
              name: widget.partnerName,
              radius: 21,
              gradient: SkillXColors.gradientBluePurple,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.partnerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SkillXTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: SkillXColors.ink,
                ),
              ),
            ),
            if (_isBlocked)
              const Padding(
                padding: EdgeInsets.only(right: 12),
                child: Icon(
                  Icons.block_rounded,
                  color: SkillXColors.red,
                  size: 21,
                ),
              ),
          ],
        ),
      ),
      body: body,
    );
  }
}