import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'study_room_session_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

/// Live study room directory: browse rooms, create one, and join
/// public or password-protected rooms.
class StudyRoomScreen extends StatefulWidget {
  const StudyRoomScreen({super.key});

  @override
  State<StudyRoomScreen> createState() => _StudyRoomScreenState();
}

class _StudyRoomScreenState extends State<StudyRoomScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  RealtimeChannel? _channel;
  Timer? _reloadDebounce;

  List<Map<String, dynamic>> _rooms = [];
  bool _isLoading = true;
  Object? _error;
  String? _joiningRoomId;

  bool get _isAuthed => _supabase.auth.currentUser != null;

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _subscribe();
  }

  @override
  void dispose() {
    _reloadDebounce?.cancel();
    if (_channel != null) {
      _supabase.removeChannel(_channel!);
    }
    super.dispose();
  }

  // ============================================================
  // LOAD
  // ============================================================

  Future<void> _loadRooms() async {
    if (!_isAuthed) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }

    try {
      final data = await _supabase.rpc('get_active_study_rooms');

      final rooms = (data as List?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [];

      if (!mounted) return;

      setState(() {
        _rooms = rooms;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('Study rooms load error: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e;
      });
    }
  }

  // ============================================================
  // REALTIME
  // ============================================================

  void _subscribe() {
    if (!_isAuthed) return;

    final userId = _supabase.auth.currentUser!.id;

    _channel = _supabase
        .channel('study-rooms-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'study_rooms',
          callback: (_) => _scheduleReload(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'study_rooms',
          callback: (_) => _scheduleReload(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'study_room_participants',
          callback: (_) => _scheduleReload(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'study_room_participants',
          callback: (_) => _scheduleReload(),
        )
        .subscribe();
  }

  void _scheduleReload() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(const Duration(milliseconds: 500), _loadRooms);
  }

  // ============================================================
  // JOIN
  // ============================================================

  Future<void> _joinRoom(Map<String, dynamic> room) async {
    final roomId = room['id']?.toString();

    if (roomId == null) return;

    final isProtected = room['privacy'] == 'protected';

    if (isProtected) {
      final password = await _requestPassword(room);

      if (password == null || password.isEmpty) return;

      await _attemptJoin(room, password);
    } else {
      await _attemptJoin(room, null);
    }
  }

  Future<void> _attemptJoin(
    Map<String, dynamic> room,
    String? password,
  ) async {
    final roomId = room['id']?.toString();

    if (roomId == null) return;

    if (mounted) {
      setState(() => _joiningRoomId = roomId);
    }

    try {
      final params = <String, dynamic>{'p_room_id': roomId};

      if (room['privacy'] == 'protected') {
        params['p_password'] = password;
      }

      final result = await _supabase.rpc(
        'verify_and_join_study_room',
        params: params,
      );

      final joined = _normalizeRoom(result);

      if (mounted) {
        setState(() => _joiningRoomId = null);
      }

      await _openRoom(joined.isNotEmpty ? joined : room);
    } catch (e) {
      if (mounted) {
        setState(() => _joiningRoomId = null);
      }

      // Already inside: open the room directly.
      if (_errorCode(e) == 'SR003') {
        await _openRoom(room);
        return;
      }

      // Wrong password: ask again with the failed room.
      if (room['privacy'] == 'protected' && _errorCode(e) == 'SR005') {
        if (!mounted) return;

        final retry = await _requestPassword(
          room,
          errorText: 'That password is not correct.',
        );

        if (retry != null && retry.isNotEmpty) {
          await _attemptJoin(room, retry);
        }
        return;
      }

      final endedOrGone = _errorCode(e) == 'SR001' || _errorCode(e) == 'SR002';

      _showSnack(_mapJoinError(e), error: true);

      if (endedOrGone) {
        _loadRooms();
      }
    }
  }

  Future<String?> _requestPassword(
    Map<String, dynamic> room, {
    String? errorText,
  }) async {
    final controller = TextEditingController();

    final result = showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(room['topic']?.toString() ?? 'Join room'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This room is protected. Enter its password to join.',
            ),
            const SizedBox(height: 14),
            SkillXTextField(
              controller: controller,
              label: 'Room password',
              icon: Icons.lock_outline_rounded,
              obscure: true,
              autofocus: true,
              errorText: errorText,
              onSubmitted: (_) =>
                  Navigator.pop(dialogContext, controller.text),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Join'),
          ),
        ],
      ),
    );

    controller.dispose();

    return result;
  }

  Future<void> _openRoom(Map<String, dynamic> room) async {
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyRoomSessionScreen(room: room),
      ),
    );

    if (mounted) _loadRooms();
  }

  // ============================================================
  // CREATE ROOM
  // ============================================================

  Future<void> _openCreateRoom() async {
    final created = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CreateRoomSheet(),
    );

    if (created != null && created.isNotEmpty && mounted) {
      await _openRoom(created);
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  Map<String, dynamic> _normalizeRoom(Object? result) {
    if (result is Map) return Map<String, dynamic>.from(result);
    if (result is List && result.isNotEmpty && result.first is Map) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    return <String, dynamic>{};
  }

  String? _errorCode(Object? error) {
    if (error is PostgrestException) return error.code;
    return null;
  }

  String _mapJoinError(Object error) {
    switch (_errorCode(error)) {
      case 'SR001':
        return 'This room is no longer available.';
      case 'SR002':
        return 'This room has ended.';
      case 'SR004':
        return 'This room is full — try another one.';
      case 'SR005':
        return 'That password is not correct.';
      case 'SR006':
        return 'This room is protected.';
      case 'SR098':
        return 'Please sign in to join a room.';
      default:
        return 'Something went wrong. Please try again.';
    }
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

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return SkillXScaffold(
      appBar: AppBar(
        title: const Text('Study Rooms'),
        actions: [
          PressScale(
            scale: 0.9,
            child: IconButton(
              tooltip: 'Refresh',
              onPressed: _loadRooms,
              icon: const Icon(
                Icons.refresh_rounded,
                color: SkillXColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        color: SkillXColors.blue,
        backgroundColor: SkillXColors.surface,
        onRefresh: _loadRooms,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            _buildHero(),
            const SizedBox(height: 22),

            // ----------------------------------------------------
            // LIVE NOW HEADER
            // ----------------------------------------------------

            _buildLiveHeader(),

            const SizedBox(height: 14),

            if (_isLoading)
              ...List.generate(3, (_) => const SkillXSkeletonCard())
            else if (_error != null && _rooms.isEmpty)
              _buildError()
            else if (_rooms.isEmpty)
              _buildEmpty()
            else
              ..._rooms.asMap().entries.map(
                    (entry) => StaggeredReveal(
                      index: entry.key,
                      child: _RoomCard(
                        room: entry.value,
                        joining: _joiningRoomId ==
                            entry.value['id']?.toString(),
                        onJoin: () => _joinRoom(entry.value),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return SkillXHeroBanner(
      title: 'Focus together,\nlearn faster',
      subtitle: 'Join a live study room, or open your own.',
      gradient: SkillXColors.gradientPurplePink,
      icon: Icons.groups_rounded,
      height: 168,
      trailing: PressScale(
        scale: 0.94,
        onTap: _openCreateRoom,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.add_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildLiveHeader() {
    return Row(
      children: [
        const Icon(
          Icons.radio_button_checked_rounded,
          size: 18,
          color: SkillXColors.green,
        ),
        const SizedBox(width: 7),
        Text(
          'Live now',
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
            _rooms.isEmpty && !_isLoading
                ? 'No rooms'
                : '${_rooms.length} room${_rooms.length == 1 ? '' : 's'}',
            style: SkillXTypography.labelMedium.copyWith(
              color: SkillXColors.green,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return _InlineState(
      icon: Icons.cloud_off_rounded,
      iconGradient: SkillXColors.gradientOrangePink,
      title: 'Could not load rooms',
      message: 'Check your connection and try again.',
      actionLabel: 'Retry',
      onAction: () {
        setState(() => _isLoading = true);
        _loadRooms();
      },
    );
  }

  Widget _buildEmpty() {
    return SkillXEmptyState(
      icon: Icons.groups_rounded,
      iconGradient: SkillXColors.gradientPurplePink,
      title: 'No rooms are live yet',
      message:
          'Start a focus session for a subject, project or exam\n'
          'and invite the community to study alongside you.',
      actionLabel: 'Create the first room',
      onAction: _openCreateRoom,
    );
  }
}

// ============================================================
// INLINE STATE (non-centered helper)
// ============================================================

class _InlineState extends StatelessWidget {
  final IconData icon;
  final List<Color> iconGradient;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _InlineState({
    required this.icon,
    required this.iconGradient,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SkillXColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(iconGradient),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 32, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(title, style: SkillXTypography.headlineMedium),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: SkillXTypography.bodyMedium.copyWith(
              color: SkillXColors.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            SkillXButton(
              onPressed: onAction,
              type: SkillXButtonType.gradient,
              height: 46,
              minWidth: 140,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// ROOM CARD
// ============================================================

class _RoomCard extends StatelessWidget {
  final Map<String, dynamic> room;
  final bool joining;
  final VoidCallback onJoin;

  const _RoomCard({
    required this.room,
    required this.joining,
    required this.onJoin,
  });

  DateTime? get _createdAt {
    final value = room['created_at'];
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final topic = room['topic']?.toString() ?? 'Untitled room';
    final hostName = room['host_name']?.toString() ?? 'SkillX user';
    final tag = room['skill_tag']?.toString();
    final isProtected = room['privacy'] == 'protected';
    final count = skillxToInt(room['participant_count']) ?? 0;
    final max = skillxToInt(room['max_participants']) ?? 6;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SkillXCard(
        padding: const EdgeInsets.all(16),
        onTap: onJoin,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkillXAvatar(
                  url: room['host_avatar']?.toString(),
                  name: hostName,
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SkillXTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$hostName${_createdAt != null ? ' · ${skillxTimeAgo(_createdAt!)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SkillXTypography.bodySmall.copyWith(
                          color: SkillXColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: SkillXColors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 7,
                        color: SkillXColors.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'LIVE',
                        style: SkillXTypography.labelSmall.copyWith(
                          color: SkillXColors.green,
                          fontSize: 9.5,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if (tag != null && tag.isNotEmpty)
                  SkillChip(
                    label: tag,
                    color: SkillXColors.blue,
                    icon: Icons.tag_rounded,
                    compact: true,
                  ),
                SkillChip(
                  label: isProtected ? 'Protected' : 'Public',
                  color: isProtected
                      ? SkillXColors.purple
                      : SkillXColors.cyan,
                  icon: isProtected
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  compact: true,
                ),
                SkillChip(
                  label: '$count/$max',
                  color: SkillXColors.green,
                  icon: Icons.groups_rounded,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (description != null && description!.isNotEmpty) ...[
                  Expanded(
                    child: Text(
                      description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SkillXTypography.bodySmall.copyWith(
                        color: SkillXColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                SkillXButton(
                  onPressed: joining ? null : onJoin,
                  type: SkillXButtonType.gradient,
                  gradient: SkillXColors.gradientPurplePink,
                  height: 40,
                  minWidth: 104,
                  loading: joining,
                  child: const Text('Join'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? get description => room['description']?.toString();
}

// ============================================================
// CREATE ROOM SHEET
// ============================================================

class _CreateRoomSheet extends StatefulWidget {
  const _CreateRoomSheet();

  @override
  State<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<_CreateRoomSheet> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isProtected = false;
  bool _obscure = true;
  bool _creating = false;

  int _maxParticipants = 6;

  String? _topicError;
  String? _passwordError;

  static const List<int> _maxOptions = [
    2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 30, 40, 50,
  ];

  @override
  void dispose() {
    _topicController.dispose();
    _descriptionController.dispose();
    _tagController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final topic = _topicController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _topicError = null;
      _passwordError = null;
    });

    var valid = true;

    if (topic.isEmpty) {
      _topicError = 'Give your room a topic.';
      valid = false;
    }

    if (topic.length > 120) {
      _topicError = 'Keep it under 120 characters.';
      valid = false;
    }

    if (_isProtected && password.length < 4) {
      _passwordError = 'Use at least 4 characters.';
      valid = false;
    }

    if (!valid) {
      setState(() {});
      return;
    }

    setState(() => _creating = true);

    try {
      final user = _supabase.auth.currentUser;

      if (user == null) {
        if (!mounted) return;
        setState(() => _creating = false);
        _showError('Please sign in to create a study room.');
        return;
      }

      // Build params dynamically so `p_password` is only sent for
      // protected rooms — an explicit null can trip PostgREST function
      // resolution and make public room creation fail.
      final params = <String, dynamic>{
        'p_topic': topic,
        'p_description': _descriptionController.text.trim(),
        'p_skill_tag': _tagController.text.trim(),
        'p_privacy': _isProtected ? 'protected' : 'public',
        'p_max_participants': _maxParticipants,
      };

      if (_isProtected) {
        params['p_password'] = password.isNotEmpty ? password : null;
      }

      final result = await _supabase.rpc('create_study_room', params: params);

      final Map<String, dynamic> created;
      if (result is Map) {
        created = Map<String, dynamic>.from(result);
      } else if (result is List && result.isNotEmpty && result.first is Map) {
        created = Map<String, dynamic>.from(result.first as Map);
      } else {
        created = <String, dynamic>{};
      }

      if (!mounted) return;

      Navigator.pop(context, created);
    } catch (e) {
      debugPrint('Create study room error: $e');

      if (!mounted) return;

      setState(() => _creating = false);

      _showError(_mapCreateError(e));
    }
  }

  String _mapCreateError(Object error) {
    if (error is PostgrestException) {
      switch (error.code) {
        case 'SR098':
          return 'Please sign in to create a study room.';
        case 'SR099':
          return 'Please give your room a topic.';
        case 'SR100':
          return 'Protected rooms need a password of at least 4 characters.';
      }

      final detail = error.message.trim();
      if (detail.isNotEmpty) {
        return detail;
      }
    }

    return 'Could not create the room. Please try again.';
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: SkillXColors.red,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: SkillXAnim.micro,
      curve: SkillXAnim.soft,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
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
              'Create a Study Room',
              style: SkillXTypography.headlineMedium,
            ),
            const SizedBox(height: 5),
            Text(
              'A live focus room others can join while you study.',
              style: SkillXTypography.bodySmall.copyWith(
                color: SkillXColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),

            SkillXTextField(
              controller: _topicController,
              label: 'Topic',
              hint: 'e.g. Prep for the Calculus midterm',
              icon: Icons.coffee_rounded,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 120,
              errorText: _topicError,
            ),
            const SizedBox(height: 14),

            SkillXTextField(
              controller: _descriptionController,
              label: 'Description (optional)',
              hint: 'What will you focus on?',
              icon: Icons.notes_rounded,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 3,
              maxLength: 500,
            ),
            const SizedBox(height: 14),

            SkillXTextField(
              controller: _tagController,
              label: 'Tag (optional)',
              hint: 'e.g. Math, Flutter, IELTS',
              icon: Icons.tag_rounded,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 20),

            Text(
              'Privacy',
              style: SkillXTypography.labelLarge,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SkillChip(
                  label: 'Public',
                  icon: Icons.lock_open_rounded,
                  color: SkillXColors.cyan,
                  selected: !_isProtected,
                  onTap: () => setState(() => _isProtected = false),
                ),
                const SizedBox(width: 10),
                SkillChip(
                  label: 'Protected',
                  icon: Icons.lock_rounded,
                  color: SkillXColors.purple,
                  selected: _isProtected,
                  onTap: () => setState(() => _isProtected = true),
                ),
              ],
            ),
            const SizedBox(height: 14),

            AnimatedSize(
              duration: SkillXAnim.quick,
              curve: SkillXAnim.soft,
              alignment: Alignment.topCenter,
              child: _isProtected
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkillXTextField(
                          controller: _passwordController,
                          label: 'Room password',
                          hint: 'At least 4 characters',
                          icon: Icons.key_rounded,
                          obscure: true,
                          obscured: _obscure,
                          suffixIcon: _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          onToggleObscure: () =>
                              setState(() => _obscure = !_obscure),
                          errorText: _passwordError,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Members need this password to join. '
                          'Keep it private.',
                          style: SkillXTypography.bodySmall.copyWith(
                            color: SkillXColors.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),

            const SizedBox(height: 20),

            Text(
              'Max participants',
              style: SkillXTypography.labelLarge,
            ),
            const SizedBox(height: 10),
            SkillXDropdown<int>(
              items: _maxOptions,
              hint: 'Max participants',
              value: _maxParticipants,
              icon: Icons.groups_rounded,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _maxParticipants = value);
                }
              },
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SkillXButton(
                    onPressed: _creating
                        ? null
                        : () => Navigator.pop(context),
                    type: SkillXButtonType.outline,
                    height: 50,
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SkillXButton(
                    onPressed: _creating ? null : _submit,
                    type: SkillXButtonType.gradient,
                    gradient: SkillXColors.gradientPurplePink,
                    height: 50,
                    loading: _creating,
                    child: const Text('Create Room'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}