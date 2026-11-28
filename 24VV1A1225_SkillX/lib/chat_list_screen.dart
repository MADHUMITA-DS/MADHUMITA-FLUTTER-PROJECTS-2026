import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _connections = [];

  bool _isLoading = true;

  RealtimeChannel? _messageChannel;

  @override
  void initState() {
    super.initState();

    _loadChats();
    _subscribeToMessages();
  }

  @override
  void dispose() {
    if (_messageChannel != null) {
      _supabase.removeChannel(_messageChannel!);
      _messageChannel = null;
    }

    super.dispose();
  }

  Future<void> _loadChats() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _connections = [];
        _isLoading = false;
      });

      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final rows = await _supabase
          .from('connections')
          .select('''
            id,
            user1_id,
            user2_id,
            created_at
          ''')
          .or(
            'user1_id.eq.${currentUser.id},user2_id.eq.${currentUser.id}',
          )
          .order(
            'created_at',
            ascending: false,
          );

      final connections = <Map<String, dynamic>>[];

      for (final row in rows) {
        final connection = Map<String, dynamic>.from(row);

        final user1Id = connection['user1_id']?.toString();
        final user2Id = connection['user2_id']?.toString();

        if (user1Id == null || user2Id == null) {
          continue;
        }

        final partnerId = user1Id == currentUser.id ? user2Id : user1Id;

        final profile = await _supabase
            .from('profiles')
            .select('full_name, profile_image')
            .eq('id', partnerId)
            .maybeSingle();

        final latestMessage = await _supabase
            .from('messages')
            .select('''
              message_text,
              message_type,
              created_at,
              sender_id
            ''')
            .eq(
              'connection_id',
              connection['id'],
            )
            .order(
              'created_at',
              ascending: false,
            )
            .limit(1)
            .maybeSingle();

        final unreadRows = await _supabase
            .from('messages')
            .select('id')
            .eq(
              'connection_id',
              connection['id'],
            )
            .eq('is_read', false)
            .neq('sender_id', currentUser.id);

        connection['partner_id'] = partnerId;

        connection['partner_name'] =
            profile?['full_name']?.toString() ?? 'Student';

        connection['profile_image'] =
            profile?['profile_image']?.toString();

        connection['latest_message'] =
            latestMessage?['message_text']?.toString();

        connection['latest_message_type'] =
            latestMessage?['message_type']?.toString();

        connection['latest_message_time'] =
            latestMessage?['created_at']?.toString();

        connection['unread_count'] = (unreadRows as List).length;

        connections.add(connection);
      }

      connections.sort(
        (a, b) {
          final aTime = a['latest_message_time']?.toString();
          final bTime = b['latest_message_time']?.toString();

          if (aTime == null && bTime == null) {
            return 0;
          }

          if (aTime == null) {
            return 1;
          }

          if (bTime == null) {
            return -1;
          }

          return DateTime.parse(bTime)
              .compareTo(DateTime.parse(aTime));
        },
      );

      if (!mounted) return;

      setState(() {
        _connections = connections;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('CHAT LIST LOAD ERROR: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Failed to load chats. Please try again.',
      );
    }
  }

  void _subscribeToMessages() {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    _messageChannel = _supabase
        .channel('chat-list-${currentUser.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            _loadChats();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            _loadChats();
          },
        )
        .subscribe((status, error) {
          debugPrint(
            'CHAT LIST REALTIME STATUS: $status error: $error',
          );

          if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) {
            _showMessage(
              'Realtime connection unavailable. Refresh the chat.',
            );
          }
        });
  }

  Widget _buildEmptyChats() {
    return Center(
      child: SkillXEmptyState(
        icon: Icons.forum_outlined,
        iconColor: SkillXColors.blue,
        iconGradient: SkillXColors.gradientBluePurple,
        title: 'No chats yet',
        message:
            'When a connection is accepted, you can start messaging here.',
      ),
    );
  }

  Widget _buildChatTile(
    Map<String, dynamic> connection,
  ) {
    final partnerName =
        connection['partner_name']?.toString() ?? 'Student';

    final profileImage =
        connection['profile_image']?.toString();

    final latestMessage =
        connection['latest_message']?.toString();

    final latestMessageType =
        connection['latest_message_type']?.toString();

    final latestTime = _formatTime(
      connection['latest_message_time']?.toString(),
    );

    final unreadCount =
        (connection['unread_count'] as int?) ?? 0;

    final isImage = latestMessageType == 'image';

    final isFile = latestMessageType == 'file';

    return PressScale(
      onTap: () {
        final connectionId =
            int.tryParse(connection['id']?.toString() ?? '');

        final partnerId =
            connection['partner_id']?.toString() ?? '';

        if (connectionId == null || partnerId.isEmpty) {
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (context) => ChatScreen(
              connectionId: connectionId,
              partnerId: partnerId,
              partnerName: partnerName,
            ),
          ),
        );
      },
      child: SkillXCard(
        margin: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            _buildAvatar(
              partnerName,
              profileImage,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SkillXTypography.titleLarge.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: SkillXColors.ink,
                          ),
                        ),
                      ),
                      if (latestTime.isNotEmpty)
                        Text(
                          latestTime,
                          style: SkillXTypography.bodySmall.copyWith(
                            fontSize: 11,
                            color: SkillXColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isImage
                              ? 'Photo'
                              : isFile
                                  ? 'File'
                                  : latestMessage ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SkillXTypography.bodyMedium.copyWith(
                            fontSize: 14,
                            color: SkillXColors.textSecondary,
                          ),
                        ),
                      ),
                      if (unreadCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: SkillXColors.brandLinear(),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            unreadCount > 9
                                ? '9+'
                                : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(
    String name,
    String? profileImage,
  ) {
    return SkillXAvatar(
      url: profileImage,
      name: name,
      radius: 26,
      gradient: SkillXColors.gradientBluePurple,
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

  String _formatTime(String? value) {
    if (value == null || value.isEmpty) {
      return '';
    }

    try {
      final date = DateTime.parse(value).toLocal();
      final now = DateTime.now();

      final diff = now.difference(date);

      if (diff.inDays >= 7) {
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];

        return '${months[date.month - 1]} ${date.day}';
      }

      if (diff.inDays >= 1) {
        const days = [
          'Mon',
          'Tue',
          'Wed',
          'Thu',
          'Fri',
          'Sat',
          'Sun',
        ];

        return days[date.weekday - 1];
      }

      final hour =
          date.hour == 0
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientCyanBlue,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Chats',
              style: SkillXTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const SkillXLoadingList(count: 5)
          : _connections.isEmpty
              ? _buildEmptyChats()
              : RefreshIndicator(
                  color: SkillXColors.blue,
                  backgroundColor: SkillXColors.surface,
                  onRefresh: _loadChats,
                  child: ListView.builder(
                    padding: const EdgeInsets.only(
                      top: 8,
                      bottom: 24,
                    ),
                    itemCount: _connections.length,
                    itemBuilder: (context, index) {
                      return StaggeredReveal(
                        index: index,
                        child: _buildChatTile(
                          _connections[index],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}