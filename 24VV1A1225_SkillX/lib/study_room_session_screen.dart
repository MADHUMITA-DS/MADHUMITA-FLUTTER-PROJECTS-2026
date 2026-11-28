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

/// Live room session: members, presence and host controls.
class StudyRoomSessionScreen extends StatefulWidget {
  const StudyRoomSessionScreen({super.key, required this.room});

  /// Initial room snapshot from the listing / join / create flow.
  final Map<String, dynamic> room;

  @override
  State<StudyRoomSessionScreen> createState() =>
      _StudyRoomSessionScreenState();
}

class _StudyRoomSessionScreenState extends State<StudyRoomSessionScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  late Map<String, dynamic> _room;

  List<Map<String, dynamic>> _participants = [];

  bool _workersLoading = true;
  bool _actionLoading = false;

  bool _endedNoticeShown = false;

  Timer? _heartbeat;
  RealtimeChannel? _channel;

  // ============================================================
  // GROUP CHAT STATE
  // ============================================================

  static const int _maxFileSizeBytes = 10 * 1024 * 1024;

  final TextEditingController _chatController = TextEditingController();

  final ScrollController _chatScroll = ScrollController();

  final ImagePicker _imagePicker = ImagePicker();

  final Map<String, Future<String>> _signedUrlCache = {};

  List<Map<String, dynamic>> _messages = [];

  Map<String, Map<String, String>> _knownProfiles = {};

  RealtimeChannel? _chatChannel;

  bool _chatLoading = true;
  bool _chatSending = false;
  bool _chatUploading = false;

  String? get _roomId => _room['id']?.toString();

  bool get _isHost {
    final userId = _supabase.auth.currentUser?.id;
    return userId != null && _room['host_id']?.toString() == userId;
  }

  bool get _isEnded => _room['status'] == 'ended';

  @override
  void initState() {
    super.initState();
    _room = Map<String, dynamic>.from(widget.room);
    _load();
    _subscribe();
    _startHeartbeat();
    _loadMessages();
    _subscribeToChat();
  }

  @override
  void dispose() {
    _heartbeat?.cancel();
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
    }
    if (_chatChannel != null) {
      _supabase.removeChannel(_chatChannel!);
    }
    _chatController.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> _load() async {
    await Future.wait([
      _loadRoom(),
      _loadParticipants(),
    ]);

    if (mounted) {
      setState(() => _workersLoading = false);
    }

    _handleEndedIfNeeded();
  }

  Future<void> _loadRoom() async {
    final id = _roomId;

    if (id == null) return;

    try {
      final data = await _supabase
          .from('study_rooms')
          .select(
            'id, host_id, topic, description, skill_tag, privacy, '
            'max_participants, status, created_at, ended_at',
          )
          .eq('id', id)
          .maybeSingle();

      if (data != null && mounted) {
        setState(() {
          _room = Map<String, dynamic>.from(_room)
            ..addAll(Map<String, dynamic>.from(data));
        });

        _handleEndedIfNeeded();
      }
    } catch (e) {
      debugPrint('Room load error: $e');
    }
  }

  Future<void> _loadParticipants() async {
    final id = _roomId;

    if (id == null) return;

    try {
      final rows = await _supabase
          .from('study_room_participants')
          .select('user_id, role, joined_at, last_seen_at')
          .eq('room_id', id)
          .isFilter('left_at', null)
          .order('joined_at');

      final userIds = rows.map((r) => r['user_id']?.toString() ?? '').toSet();

      List<Map<String, dynamic>> profileRows = [];

      if (userIds.isNotEmpty) {
        profileRows = await _supabase
            .from('profiles')
            .select('id, full_name, profile_image')
            .inFilter('id', userIds.toList());
      }

      final profilesById = <String, dynamic>{
        for (final p in profileRows) p['id']?.toString() ?? '': p,
      };

      final participants = rows.map((row) {
        final userId = row['user_id']?.toString() ?? '';
        final profile = profilesById[userId];

        return <String, dynamic>{
          'user_id': userId,
          'role': row['role']?.toString() ?? 'participant',
          'joined_at': row['joined_at'],
          'last_seen_at': row['last_seen_at'],
          'full_name': profile?['full_name']?.toString() ?? 'SkillX user',
          'profile_image': profile?['profile_image']?.toString(),
        };
      }).toList();

      participants.sort((a, b) {
        final hostDiff =
            ((b['role'] == 'host') ? 0 : 1).compareTo(
                (a['role'] == 'host') ? 0 : 1);

        if (hostDiff != 0) return hostDiff;

        return (a['full_name'] as String)
            .toLowerCase()
            .compareTo((b['full_name'] as String).toLowerCase());
      });

      if (mounted) {
        setState(() => _participants = participants);
      }
    } catch (e) {
      debugPrint('Participants load error: $e');
    }
  }

  // ============================================================
  // REALTIME + PRESENCE
  // ============================================================

  void _subscribe() {
    final userId = _supabase.auth.currentUser?.id;
    final id = _roomId;

    if (userId == null || id == null) return;

    void handleParticipantChange(PostgresChangePayload payload) {
      final record = payload.newRecord.isNotEmpty
          ? payload.newRecord
          : payload.oldRecord;

      final roomId = record['room_id']?.toString();

      if (roomId == id) _reload();
    }

    _channel = _supabase
        .channel('study-room-$id-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'study_room_participants',
          callback: handleParticipantChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'study_room_participants',
          callback: handleParticipantChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'study_room_participants',
          callback: handleParticipantChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'study_rooms',
          callback: (payload) {
            final record = payload.newRecord.isNotEmpty
                ? payload.newRecord
                : payload.oldRecord;

            if (record['id']?.toString() == id) _loadRoom();
          },
        )
        .subscribe();
  }

  Future<void> _reload() async {
    await Future.wait([
      _loadRoom(),
      _loadParticipants(),
    ]);
  }

  void _startHeartbeat() {
    _heartbeat = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _touchPresence(),
    );
  }

  void _stopHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = null;
  }

  Future<void> _touchPresence() async {
    final id = _roomId;

    if (id == null) return;

    try {
      await _supabase.rpc(
        'touch_study_room_presence',
        params: {'p_room_id': id},
      );
    } catch (_) {
      // Presence is best-effort; ignore transient failures.
    }
  }

  // ============================================================
  // GROUP CHAT
  // ============================================================

  Future<void> _loadMessages() async {
    final id = _roomId;

    if (id == null) return;

    try {
      final rows = await _supabase
          .from('study_room_messages')
          .select(
            'id, user_id, message_text, message_type, '
            'file_url, file_name, created_at',
          )
          .eq('room_id', id)
          .order('created_at');

      final userIds =
          rows.map((r) => r['user_id']?.toString() ?? '').toSet();

      final currentUserId = _supabase.auth.currentUser?.id;

      final known = <String, Map<String, String>>{
        ?currentUserId: {
          'full_name':
              _supabase.auth.currentUser?.userMetadata?['full_name']
                      ?.toString() ??
                  'You',
          'profile_image': '',
        },
      };

      if (userIds.isNotEmpty) {
        final profiles = await _supabase
            .from('profiles')
            .select('id, full_name, profile_image')
            .inFilter('id', userIds.toList());

        for (final p in profiles) {
          final uid = p['id']?.toString() ?? '';
          if (uid.isEmpty) continue;
          known[uid] = {
            'full_name': p['full_name']?.toString() ?? 'SkillX user',
            'profile_image': p['profile_image']?.toString() ?? '',
          };
        }
      }

      final messages = rows.map<Map<String, dynamic>>((r) {
        final userId = r['user_id']?.toString() ?? '';

        return <String, dynamic>{
          ...r,
          'full_name':
              known[userId]?['full_name'] ?? 'SkillX user',
          'profile_image': known[userId]?['profile_image'],
        };
      }).toList();

      if (mounted) {
        setState(() {
          _knownProfiles = known;
          _messages = messages;
          _chatLoading = false;
        });
      }

      _chatScrollToBottom();
    } catch (e) {
      debugPrint('Room chat load error: $e');

      if (mounted) {
        setState(() => _chatLoading = false);
      }
    }
  }

  void _subscribeToChat() {
    final userId = _supabase.auth.currentUser?.id;
    final id = _roomId;

    if (userId == null || id == null) return;

    _chatChannel = _supabase
        .channel('study-room-chat-$id-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'study_room_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: id,
          ),
          callback: (payload) {
            final record = Map<String, dynamic>.from(payload.newRecord);

            if (!mounted) return;

            final messageId = record['id']?.toString() ?? '';

            final alreadyExists = _messages.any(
              (m) => m['id'].toString() == messageId,
            );

            if (alreadyExists) return;

            final senderId = record['user_id']?.toString() ?? '';

            setState(() {
              _messages.add({
                ...record,
                'full_name':
                    _knownProfiles[senderId]?['full_name'] ??
                    'SkillX user',
                'profile_image':
                    _knownProfiles[senderId]?['profile_image'],
              });
            });

            _chatScrollToBottom();

            // Resolve the sender's name/profile for display.
            _ensureProfile(senderId);
          },
        )
        .subscribe((status, error) {
          debugPrint('ROOM CHAT REALTIME STATUS: $status error: $error');
        });
  }

  Future<void> _ensureProfile(String userId) async {
    if (userId.isEmpty || _knownProfiles.containsKey(userId)) return;

    try {
      final row = await _supabase
          .from('profiles')
          .select('full_name, profile_image')
          .eq('id', userId)
          .maybeSingle();

      if (row == null || !mounted) return;

      setState(() {
        _knownProfiles[userId] = {
          'full_name': row['full_name']?.toString() ?? 'SkillX user',
          'profile_image': row['profile_image']?.toString() ?? '',
        };
      });
    } catch (e) {
      debugPrint('Room chat profile error: $e');
    }
  }

  void _addChatMessageIfNeeded(Map<String, dynamic> message) {
    final messageId = message['id']?.toString() ?? '';

    final alreadyExists = _messages.any(
      (m) => m['id'].toString() == messageId,
    );

    if (alreadyExists || !mounted) return;

    final senderId = message['user_id']?.toString() ?? '';

    setState(() {
      _messages.add({
        ...message,
        'full_name': _knownProfiles[senderId]?['full_name'] ?? 'SkillX user',
        'profile_image': _knownProfiles[senderId]?['profile_image'],
      });
    });

    _chatScrollToBottom();
  }

  Future<void> _sendChatMessage() async {
    final userId = _supabase.auth.currentUser?.id;
    final id = _roomId;

    if (userId == null || id == null) return;
    if (_chatSending || _chatUploading || _isEnded) return;

    final text = _chatController.text.trim();

    if (text.isEmpty) return;

    setState(() => _chatSending = true);

    try {
      final inserted = await _supabase
          .from('study_room_messages')
          .insert({
            'room_id': id,
            'user_id': userId,
            'message_text': text,
            'message_type': 'text',
          })
          .select(
            'id, user_id, message_text, message_type, '
            'file_url, file_name, created_at',
          )
          .single();

      _chatController.clear();

      _addChatMessageIfNeeded(Map<String, dynamic>.from(inserted));
    } catch (e) {
      debugPrint('Room chat send error: $e');
      _showSnack('Message could not be sent. Please try again.', error: true);
    } finally {
      if (mounted) {
        setState(() => _chatSending = false);
      }
    }
  }

  Future<void> _showChatAttachmentOptions() async {
    if (_chatUploading || _chatSending || _isEnded) return;

    FocusScope.of(context).unfocus();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SkillXColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: SkillXColors.borderStrong,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Share a resource',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: SkillXColors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Notes, PDFs and images are shared with everyone in this room.',
                  style: SkillXTypography.bodySmall.copyWith(
                    color: SkillXColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ChatShareOption(
                        icon: Icons.image_outlined,
                        label: 'Photo',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _pickChatImage();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ChatShareOption(
                        icon: Icons.insert_drive_file_outlined,
                        label: 'File',
                        onTap: () {
                          Navigator.pop(sheetContext);
                          _pickChatFile();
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

  Future<void> _pickChatImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      final size = await image.length();

      if (size > _maxFileSizeBytes) {
        _showSnack('Image is too large (max 10 MB).', error: true);
        return;
      }

      await _uploadChatAttachment(
        bytes: await image.readAsBytes(),
        fileName: image.name,
        messageType: 'image',
      );
    } catch (e) {
      debugPrint('Room chat pick image error: $e');
      _showSnack('Unable to select image.', error: true);
    }
  }

  Future<void> _pickChatFile() async {
    try {
      final files = await FilePicker.pickFiles();

      if (files.isEmpty) return;

      final file = files.single;

      final size = await file.length();

      if (size != null && size > _maxFileSizeBytes) {
        _showSnack('File is too large (max 10 MB).', error: true);
        return;
      }

      await _uploadChatAttachment(
        bytes: await file.readAsBytes(),
        fileName: file.name,
        messageType: 'file',
      );
    } on Exception catch (e) {
      debugPrint('Room chat pick file error: $e');
      _showSnack('Unable to select file.', error: true);
    }
  }

  Future<void> _uploadChatAttachment({
    required Uint8List bytes,
    required String fileName,
    required String messageType,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    final id = _roomId;

    if (userId == null || id == null) return;
    if (_chatUploading || _chatSending) return;

    setState(() => _chatUploading = true);

    try {
      final safeFileName = fileName.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );

      final path =
          '$userId/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

      await _supabase.storage
          .from('chat-files')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: false),
          );

      final inserted = await _supabase
          .from('study_room_messages')
          .insert({
            'room_id': id,
            'user_id': userId,
            'message_text': null,
            'message_type': messageType,
            'file_url': path,
            'file_name': fileName,
          })
          .select(
            'id, user_id, message_text, message_type, '
            'file_url, file_name, created_at',
          )
          .single();

      _addChatMessageIfNeeded(Map<String, dynamic>.from(inserted));

      _showSnack(messageType == 'image' ? 'Image sent.' : 'File sent.');
    } catch (e) {
      debugPrint('Room chat upload error: $e');
      _showSnack('File upload failed. Please try again.', error: true);
    } finally {
      if (mounted) {
        setState(() => _chatUploading = false);
      }
    }
  }

  Future<void> _openChatAttachment(Map<String, dynamic> message) async {
    final path = message['file_url']?.toString();

    if (path == null || path.isEmpty) {
      _showSnack('Attachment is unavailable.', error: true);
      return;
    }

    try {
      final signedUrl = await _supabase.storage
          .from('chat-files')
          .createSignedUrl(path, 60 * 10);

      final uri = Uri.parse(signedUrl);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.platformDefault,
      );

      if (!opened && mounted) {
        _showSnack('Could not open the attachment.', error: true);
      }
    } catch (e) {
      debugPrint('Room chat open attachment error: $e');
      _showSnack('The attachment is no longer available.', error: true);
    }
  }

  Future<String> _signChatUrl(String path) {
    return _signedUrlCache.putIfAbsent(
      path,
      () async {
        return _supabase.storage
            .from('chat-files')
            .createSignedUrl(path, 60 * 10);
      },
    );
  }

  void _chatScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScroll.hasClients) return;

      _chatScroll.animateTo(
        _chatScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatChatTime(String? value) {
    if (value == null || value.isEmpty) return '';

    try {
      final date = DateTime.parse(value).toLocal();

      final hour = date.hour == 0
          ? 12
          : date.hour > 12
              ? date.hour - 12
              : date.hour;

      final minute = date.minute.toString().padLeft(2, '0');

      final period = date.hour >= 12 ? 'PM' : 'AM';

      return '$hour:$minute $period';
    } catch (_) {
      return '';
    }
  }

  // ============================================================
  // ENDED HANDLING
  // ============================================================

  void _handleEndedIfNeeded() {
    if (_isEnded && !_endedNoticeShown) {
      _endedNoticeShown = true;
      _stopHeartbeat();

      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _popWithMessage('This room has ended.');
      });
    }
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _confirmEnd() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this room?'),
        content: const Text(
          'Everyone will be removed and the room will close. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: SkillXColors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('End Room'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _endRoom();
    }
  }

  Future<void> _confirmLeave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave this room?'),
        content: const Text(
          'You can rejoin any time while the room stays open.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _leaveRoom();
    }
  }

  Future<void> _openInviteSheet() async {
    final invitedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _InvitePeopleSheet(
        roomTopic: _topic ?? 'Untitled room',
        hostName: _room['host_name']?.toString() ?? 'A SkillX user',
        currentParticipantIds: _participants
            .map((p) => p['user_id']?.toString() ?? '')
            .toSet(),
      ),
    );

    if (invitedName != null && invitedName.isNotEmpty && mounted) {
      _showSnack('Invite sent to $invitedName');
    }
  }

  Future<void> _leaveRoom() async {
    final id = _roomId;

    if (id == null) return;

    setState(() => _actionLoading = true);

    try {
      await _supabase.rpc(
        'leave_study_room',
        params: {'p_room_id': id},
      );

      if (mounted) {
        setState(() => _actionLoading = false);
      }

      _popWithMessage('You left the room.');
    } catch (e) {
      debugPrint('Leave room error: $e');

      if (!mounted) return;

      setState(() => _actionLoading = false);
      _showSnack(_mapActionError(e), error: true);
    }
  }

  Future<void> _endRoom() async {
    final id = _roomId;

    if (id == null) return;

    setState(() => _actionLoading = true);

    try {
      await _supabase.rpc(
        'end_study_room',
        params: {'p_room_id': id},
      );

      if (mounted) {
        setState(() => _actionLoading = false);
      }

      _popWithMessage('Room ended.');
    } catch (e) {
      debugPrint('End room error: $e');

      if (!mounted) return;

      setState(() => _actionLoading = false);
      _showSnack(_mapActionError(e), error: true);
    }
  }

  String _mapActionError(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case 'SR001':
          return 'This room no longer exists.';
        case 'SR002':
          return 'This room has ended.';
        case 'SR007':
          return 'Only the host can end this room.';
        case 'SR008':
          return 'You are not in this room.';
        case 'SR098':
          return 'Please sign in again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }

  // ============================================================
  // HELPERS
  // ============================================================

  void _popWithMessage(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    Navigator.pop(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: error ? SkillXColors.red : SkillXColors.ink,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  DateTime? _parseTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool _isOnline(Map<String, dynamic> participant) {
    final lastSeen = _parseTime(participant['last_seen_at']);

    if (lastSeen == null) return false;

    return DateTime.now().difference(lastSeen).inSeconds < 90;
  }

  String? get _topic => _room['topic']?.toString();

  String? get _description => _room['description']?.toString();

  String? get _tag => _room['skill_tag']?.toString();

  bool get _isProtectedRoom => _room['privacy'] == 'protected';

  int get _participantCount => _participants.length;

  int get _maxParticipants =>
      skillxToInt(_room['max_participants']) ?? 6;

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return SkillXScaffold(
      appBar: AppBar(
        title: Text(
          _topic ?? 'Study room',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_isHost && !_isEnded)
            PressScale(
              scale: 0.9,
              child: IconButton(
                tooltip: 'Invite people',
                onPressed: _openInviteSheet,
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: SkillXColors.textSecondary,
                ),
              ),
            ),
          if (_isEnded)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: SkillXStatusBadge(status: 'ended'),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _workersLoading ? null : _buildBottomBar(),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                children: [
                  _buildRoomTab(),
                  _buildChatTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SkillXColors.border, width: 1),
      ),
      child: TabBar(
        labelColor: Colors.white,
        unselectedLabelColor: SkillXColors.textSecondary,
        indicator: BoxDecoration(
          gradient: SkillXColors.brandLinear(),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: SkillXTypography.labelMedium.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: SkillXTypography.labelMedium.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(
            icon: Icon(Icons.people_alt_rounded, size: 17),
            text: 'Room',
          ),
          Tab(
            icon: Icon(Icons.forum_outlined, size: 17),
            text: 'Chat',
          ),
        ],
      ),
    );
  }

  Widget _buildRoomTab() {
    return RefreshIndicator(
      color: SkillXColors.blue,
      backgroundColor: SkillXColors.surface,
      onRefresh: _reload,
      child: _workersLoading
          ? const SkillXLoadingList(count: 3)
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 32),
              children: [
                _buildRoomHeader(),
                const SizedBox(height: 26),

                // ------------------------------------------------
                // PARTICIPANTS
                // ------------------------------------------------

                _buildParticipantsHeader(),
                const SizedBox(height: 14),

                if (_participants.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: SkillXColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SkillXColors.border),
                    ),
                    child: Text(
                      'No one else is here yet. Share the room to invite people.',
                      textAlign: TextAlign.center,
                      style: SkillXTypography.bodySmall.copyWith(
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ..._participants.asMap().entries.map(
                        (entry) => StaggeredReveal(
                          index: entry.key,
                          child: _ParticipantTile(
                            participant: entry.value,
                            isCurrentUser:
                                entry.value['user_id']?.toString() ==
                                _supabase.auth.currentUser?.id,
                            online: _isOnline(entry.value),
                          ),
                        ),
                      ),

                const SizedBox(height: 18),

                if (_isEnded)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: SkillXColors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: SkillXColors.red.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flag_circle_rounded,
                          color: SkillXColors.red,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'This room has ended.',
                            style: SkillXTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w700,
                              color: SkillXColors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildChatTab() {
    return Column(
      children: [
        Expanded(
          child: _chatLoading
              ? const SkillXLoadingList(count: 3)
              : _messages.isEmpty
                  ? _buildChatEmpty()
                  : ListView.builder(
                      controller: _chatScroll,
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        return PopIn(
                          key: ValueKey(_messages[index]['id']),
                          child: _buildChatBubble(_messages[index]),
                        );
                      },
                    ),
        ),
        _buildChatInput(),
      ],
    );
  }

  Widget _buildChatEmpty() {
    return Center(
      child: SkillXEmptyState(
        icon: Icons.forum_outlined,
        iconGradient: SkillXColors.gradientBluePurple,
        title: 'Start the room chat',
        message:
            'Say hi, share notes, images and files with the members of this study room.',
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> message) {
    final currentUserId = _supabase.auth.currentUser?.id;

    final senderId = message['user_id']?.toString();

    final isMine = senderId != null && senderId == currentUserId;

    final type = message['message_type']?.toString() ?? 'text';

    final text = message['message_text']?.toString() ?? '';

    final fileName = message['file_name']?.toString() ?? '';

    final time = _formatChatTime(message['created_at']?.toString());

    final senderName =
        message['full_name']?.toString() ?? 'SkillX user';

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMine) ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text(
                  senderName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SkillXTypography.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: SkillXColors.textSecondary,
                  ),
                ),
              ),
            ],
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                gradient: isMine ? SkillXColors.brandLinear() : null,
                color: isMine ? null : SkillXColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMine ? 18 : 5),
                  bottomRight: Radius.circular(isMine ? 5 : 18),
                ),
                border: isMine
                    ? null
                    : Border.all(color: SkillXColors.border),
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
                    _buildChatImage(message, isMine)
                  else if (type == 'file')
                    _buildChatFile(message, isMine, fileName)
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: isMine ? Colors.white : SkillXColors.ink,
                        ),
                      ),
                    ),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 5),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatImage(Map<String, dynamic> message, bool isMine) {
    final path = message['file_url']?.toString() ?? '';
    final fileName = message['file_name']?.toString() ?? '';

    return GestureDetector(
      onTap: () => _openChatAttachment(message),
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
                    future: _signChatUrl(path),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Image.network(
                          snapshot.data!,
                          width: 200,
                          height: 130,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;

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

  Widget _buildChatFile(
    Map<String, dynamic> message,
    bool isMine,
    String fileName,
  ) {
    return InkWell(
      onTap: () => _openChatAttachment(message),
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

  Widget _buildChatInput() {
    if (_isEnded) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: const BoxDecoration(
          color: SkillXColors.surface,
          border: Border(top: BorderSide(color: SkillXColors.border)),
        ),
        child: Text(
          'This room has ended.',
          textAlign: TextAlign.center,
          style: SkillXTypography.bodyMedium.copyWith(
            color: SkillXColors.textSecondary,
          ),
        ),
      );
    }

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 9, 12, 10),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          border: const Border(top: BorderSide(color: SkillXColors.border)),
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
                onTap: _showChatAttachmentOptions,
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
                controller: _chatController,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Message the room...',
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
                onSubmitted: (_) => _sendChatMessage(),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: (_chatSending || _chatUploading)
                    ? null
                    : _sendChatMessage,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: SkillXColors.brandLinear(),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: (_chatSending || _chatUploading)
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

  Widget _buildRoomHeader() {
    final createdAt = _parseTime(_room['created_at']);

    return Reveal(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: SkillXColors.linear(SkillXColors.gradientPurplePink),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: SkillXColors.purple.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.radio_button_checked_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  _isEnded ? 'ENDED' : 'LIVE',
                  style: SkillXTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                if (createdAt != null)
                  Text(
                    'Opened ${skillxTimeAgo(createdAt)}',
                    style: SkillXTypography.labelSmall.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _topic ?? 'Untitled room',
              style: SkillXTypography.headlineLarge.copyWith(
                color: Colors.white,
                fontFamily: SkillXFonts.display,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_description != null && _description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _description!,
                style: SkillXTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                SkillXAvatar(
                  url: _room['host_avatar']?.toString(),
                  name: _room['host_name']?.toString() ?? 'SkillX user',
                  radius: 16,
                  showTextFallback: true,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hosted by ${_room['host_name']?.toString() ?? 'SkillX user'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SkillXTypography.labelMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if (_tag != null && _tag!.isNotEmpty)
                  _HeaderPill(
                    icon: Icons.tag_rounded,
                    label: _tag!,
                  ),
                _HeaderPill(
                  icon: _isProtectedRoom
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  label: _isProtectedRoom ? 'Protected' : 'Public',
                ),
                _HeaderPill(
                  icon: Icons.groups_rounded,
                  label: '$_participantCount/$_maxParticipants',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticipantsHeader() {
    return Row(
      children: [
        const Icon(
          Icons.people_alt_rounded,
          size: 18,
          color: SkillXColors.green,
        ),
        const SizedBox(width: 7),
        Text(
          'In the room',
          style: SkillXTypography.headlineSmall,
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: SkillXColors.green.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            '$_participantCount',
            style: SkillXTypography.labelMedium.copyWith(
              color: SkillXColors.green,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: _isHost
          ? SkillXButton(
              onPressed: (_actionLoading || _isEnded) ? null : _confirmEnd,
              type: SkillXButtonType.gradient,
              gradient: SkillXColors.gradientOrangePink,
              height: 52,
              loading: _actionLoading,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flag_rounded, color: Colors.white, size: 19),
                  SizedBox(width: 8),
                  Text('End Room'),
                ],
              ),
            )
          : SkillXButton(
              onPressed: (_actionLoading || _isEnded) ? null : _confirmLeave,
              type: SkillXButtonType.outline,
              height: 52,
              loading: _actionLoading,
              child: const Text('Leave Room'),
            ),
    );
  }
}

// ============================================================
// HEADER PILL
// ============================================================

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: SkillXTypography.labelSmall.copyWith(
              color: Colors.white,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PARTICIPANT TILE
// ============================================================

class _ParticipantTile extends StatelessWidget {
  final Map<String, dynamic> participant;
  final bool isCurrentUser;
  final bool online;

  const _ParticipantTile({
    required this.participant,
    required this.isCurrentUser,
    required this.online,
  });

  @override
  Widget build(BuildContext context) {
    final name = participant['full_name']?.toString() ?? 'SkillX user';
    final isHost = participant['role'] == 'host';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SkillXColors.border),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                SkillXAvatar(
                  url: participant['profile_image']?.toString(),
                  name: name,
                  radius: 20,
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: online ? SkillXColors.green : SkillXColors.surfaceMuted,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SkillXColors.surface,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SkillXTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isCurrentUser) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: SkillXColors.blue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            'YOU',
                            style: SkillXTypography.labelSmall.copyWith(
                              color: SkillXColors.blue,
                              fontSize: 9,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                      if (isHost) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: SkillXColors.pink.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            'HOST',
                            style: SkillXTypography.labelSmall.copyWith(
                              color: SkillXColors.pink,
                              fontSize: 9,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    online ? 'Active now' : 'Recently active',
                    style: SkillXTypography.bodySmall.copyWith(
                      fontSize: 12,
                      color: online
                          ? SkillXColors.green
                          : SkillXColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// INVITE PEOPLE SHEET (host only)
// ============================================================

class _InvitePeopleSheet extends StatefulWidget {
  final String roomTopic;
  final String hostName;
  final Set<String> currentParticipantIds;

  const _InvitePeopleSheet({
    required this.roomTopic,
    required this.hostName,
    required this.currentParticipantIds,
  });

  @override
  State<_InvitePeopleSheet> createState() => _InvitePeopleSheetState();
}

class _InvitePeopleSheetState extends State<_InvitePeopleSheet> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _people = [];
  bool _isLoading = true;
  String? _sendingUserId;

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  Future<void> _loadConnections() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final rows = await _supabase
          .from('connections')
          .select('id, user1_id, user2_id')
          .or(
            'user1_id.eq.${currentUser.id},user2_id.eq.${currentUser.id}',
          );

      final ids = <String>[];

      for (final row in rows) {
        final rowMap = Map<String, dynamic>.from(row);

        final user1 = rowMap['user1_id']?.toString() ?? '';
        final user2 = rowMap['user2_id']?.toString() ?? '';

        final partnerId = user1 == currentUser.id ? user2 : user1;

        if (partnerId.isEmpty) continue;
        if (widget.currentParticipantIds.contains(partnerId)) continue;

        ids.add(partnerId);
      }

      List<Map<String, dynamic>> profileRows = [];

      if (ids.isNotEmpty) {
        profileRows = await _supabase
            .from('profiles')
            .select('id, full_name, profile_image')
            .inFilter('id', ids);
      }

      final profilesById = <String, dynamic>{
        for (final p in profileRows) p['id']?.toString() ?? '': p,
      };

      final people = ids.map((id) {
        final profile = profilesById[id];

        return <String, dynamic>{
          'user_id': id,
          'full_name': profile?['full_name']?.toString() ?? 'SkillX user',
          'profile_image': profile?['profile_image']?.toString(),
        };
      }).toList();

      people.sort((a, b) => (a['full_name'] as String)
          .toLowerCase()
          .compareTo((b['full_name'] as String).toLowerCase()));

      if (!mounted) return;

      setState(() {
        _people = people;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Invite list error: $e');

      if (!mounted) return;

      setState(() => _isLoading = false);
    }
  }

  Future<void> _invite(Map<String, dynamic> person) async {
    final currentUser = _supabase.auth.currentUser;
    final personId = person['user_id']?.toString() ?? '';

    if (currentUser == null || personId.isEmpty) return;
    if (_sendingUserId != null) return;

    setState(() => _sendingUserId = personId);

    try {
      await _supabase.from('notifications').insert({
        'user_id': personId,
        'type': 'study_room_invite',
        'title': 'You are invited to join "${widget.roomTopic}"',
        'message': '${widget.hostName} invited you to a live study room.',
        'related_user_id': currentUser.id,
        'is_read': false,
      });

      if (!mounted) return;

      Navigator.pop(context, person['full_name']?.toString() ?? '');
    } catch (e) {
      debugPrint('Send invite error: $e');

      if (!mounted) return;

      setState(() => _sendingUserId = null);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SkillXColors.red,
          content: const Text(
            'Could not send the invite.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: SkillXColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Invite people',
              style: SkillXTypography.headlineMedium,
            ),
            const SizedBox(height: 5),
            Text(
              'Invite a connection to join "${widget.roomTopic}".',
              style: SkillXTypography.bodySmall.copyWith(
                color: SkillXColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              )
            else if (_people.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: SkillXColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.person_search_rounded,
                      size: 30,
                      color: SkillXColors.textTertiary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No one to invite yet',
                      style: SkillXTypography.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Either all of your connections are already here,\n'
                      'or you have no connections yet.',
                      textAlign: TextAlign.center,
                      style: SkillXTypography.bodySmall.copyWith(
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _people.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final person = _people[index];
                    final sending = _sendingUserId ==
                        person['user_id']?.toString();

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: sending ? null : () => _invite(person),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SkillXColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: SkillXColors.border),
                        ),
                        child: Row(
                          children: [
                            SkillXAvatar(
                              url: person['profile_image']?.toString(),
                              name: person['full_name']?.toString(),
                              radius: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                person['full_name']?.toString() ??
                                    'SkillX user',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SkillXTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (sending)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              )
                            else
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  gradient: SkillXColors.linear(
                                    SkillXColors.gradientPurplePink,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
),
                           ],
                         ),
                       ),
                     );
                   },
                 ),
               ),
           ],
         ),
       ),
     );
   }
 }

// ============================================================
// CHAT SHARE OPTION
// ============================================================

class _ChatShareOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ChatShareOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SkillXColors.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientPurplePink,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: SkillXTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}