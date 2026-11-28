import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _notifications = [];

  bool _isLoading = true;

  RealtimeChannel? _notificationChannel;

  @override
  void initState() {
    super.initState();

    _loadNotifications();
    _subscribeToNotifications();
  }

  @override
  void dispose() {
    if (_notificationChannel != null) {
      _supabase.removeChannel(_notificationChannel!);
    }

    super.dispose();
  }

  Future<void> _loadNotifications() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _notifications = [];
        _isLoading = false;
      });

      return;
    }

    try {
      final rows = await _supabase
          .from('notifications')
          .select('''
            id,
            user_id,
            type,
            title,
            message,
            related_user_id,
            related_request_id,
            is_read,
            created_at
          ''')
          .eq('user_id', currentUser.id)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        _notifications =
            List<Map<String, dynamic>>.from(rows);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Failed to load notifications: $e',
        isError: true,
      );
    }
  }

  void _subscribeToNotifications() {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    _notificationChannel = _supabase
        .channel(
          'notifications-${currentUser.id}',
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: currentUser.id,
          ),
          callback: (payload) {
            final notification =
                Map<String, dynamic>.from(
              payload.newRecord,
            );

            final alreadyExists =
                _notifications.any(
              (item) =>
                  item['id'].toString() ==
                  notification['id'].toString(),
            );

            if (alreadyExists || !mounted) {
              return;
            }

            setState(() {
              _notifications.insert(
                0,
                notification,
              );
            });
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: currentUser.id,
          ),
          callback: (payload) {
            final updatedNotification =
                Map<String, dynamic>.from(
              payload.newRecord,
            );

            final index =
                _notifications.indexWhere(
              (item) =>
                  item['id'].toString() ==
                  updatedNotification['id'].toString(),
            );

            if (index == -1 || !mounted) {
              return;
            }

            setState(() {
              _notifications[index] =
                  updatedNotification;
            });
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'notifications',
          callback: (payload) {
            final deletedId =
                payload.oldRecord['id']?.toString();

            if (deletedId == null || !mounted) {
              return;
            }

            setState(() {
              _notifications.removeWhere(
                (item) =>
                    item['id'].toString() ==
                    deletedId,
              );
            });
          },
        )
        .subscribe();
  }

  Future<void> _markAsRead(
    int notificationId,
  ) async {
    try {
      await _supabase
          .from('notifications')
          .update({
            'is_read': true,
          })
          .eq('id', notificationId)
          .eq(
            'user_id',
            _supabase.auth.currentUser!.id,
          );

      if (!mounted) return;

      final index =
          _notifications.indexWhere(
        (notification) =>
            _toInt(notification['id']) ==
            notificationId,
      );

      if (index != -1) {
        setState(() {
          _notifications[index]['is_read'] = true;
        });
      }
    } catch (e) {
      debugPrint(
        'Failed to mark notification as read: $e',
      );
    }
  }

  Future<void> _markAllAsRead() async {
    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    try {
      await _supabase
          .from('notifications')
          .update({
            'is_read': true,
          })
          .eq(
            'user_id',
            currentUser.id,
          )
          .eq(
            'is_read',
            false,
          );

      if (!mounted) return;

      setState(() {
        for (final notification
            in _notifications) {
          notification['is_read'] = true;
        }
      });

      _showMessage(
        'All notifications marked as read.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Failed to update notifications: $e',
        isError: true,
      );
    }
  }

  Future<void> _deleteNotification(
    int notificationId,
  ) async {
    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    try {
      await _supabase
          .from('notifications')
          .delete()
          .eq('id', notificationId)
          .eq(
            'user_id',
            currentUser.id,
          );

      if (!mounted) return;

      setState(() {
        _notifications.removeWhere(
          (notification) =>
              _toInt(notification['id']) ==
              notificationId,
        );
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Failed to delete notification: $e',
        isError: true,
      );
    }
  }

  Future<void> _openNotification(
    Map<String, dynamic> notification,
  ) async {
    final notificationId =
        _toInt(notification['id']);

    final isRead =
        notification['is_read'] == true;

    if (notificationId > 0 && !isRead) {
      await _markAsRead(notificationId);
    }

    if (!mounted) return;

    final type =
        notification['type']
                ?.toString()
                .toLowerCase() ??
            'general';

    /*
     * Request/exchange notifications currently
     * return to the previous screen.
     *
     * Later we can connect these directly to
     * RequestsScreen when we finish the complete
     * navigation flow.
     */
    if (type == 'exchange_request' ||
        type == 'request' ||
        type == 'exchange') {
      Navigator.pop(context);
    }

    if (type == 'study_room_invite') {
      Navigator.pop(context, 'rooms');
    }
  }

  Future<void> _confirmDelete(
    int notificationId,
  ) async {
    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          title: const Text(
            'Delete Notification?',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: SkillXColors.ink,
            ),
          ),
          content: const Text(
            'This notification will be permanently removed.',
            style: TextStyle(
              color: SkillXColors.textSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    SkillXColors.red,
                foregroundColor:
                    Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child:
                  const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteNotification(
        notificationId,
      );
    }
  }

  bool get _hasNotifications =>
      _notifications.isNotEmpty;

  bool get _hasUnreadNotifications {
    return _notifications.any(
      (notification) =>
          notification['is_read'] != true,
    );
  }

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  String _formatNotificationTime(
    dynamic value,
  ) {
    if (value == null) {
      return '';
    }

    final raw = value.toString().trim();

    if (raw.isEmpty) {
      return '';
    }

    final dateTime =
        DateTime.tryParse(raw);

    if (dateTime == null) {
      return raw;
    }

    final localDate =
        dateTime.toLocal();

    final now = DateTime.now();

    final difference =
        now.difference(localDate);

    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year}';
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError
              ? SkillXColors.red
              : SkillXColors.green,
          behavior:
              SnackBarBehavior.floating,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          SkillXColors.background,
      appBar: AppBar(
        backgroundColor:
            SkillXColors.background,
        foregroundColor:
            SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientPurplePink,
                ),
                borderRadius:
                    BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Notifications',
              style: SkillXTypography.headlineSmall.copyWith(
                fontSize: 24,
                fontWeight:
                    FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
        actions: [
          if (_hasUnreadNotifications)
            Container(
              margin:
                  const EdgeInsets.only(
                right: 10,
              ),
              decoration:
                  BoxDecoration(
                color: SkillXColors.surface,
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
                border: Border.all(
                  color: SkillXColors.border,
                ),
              ),
              child: IconButton(
                onPressed:
                    _markAllAsRead,
                tooltip:
                    'Mark all as read',
                icon: const Icon(
                  Icons.done_all_rounded,
                  color:
                      SkillXColors.blue,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const SkillXLoadingList(count: 4)
            : RefreshIndicator(
                color:
                    SkillXColors.blue,
                backgroundColor:
                    SkillXColors.surface,
                onRefresh:
                    _loadNotifications,
                child: _hasNotifications
                    ? _buildNotificationsList()
                    : _buildEmptyState(),
              ),
      ),
    );
  }

  Widget _buildNotificationsList() {
    return ListView.builder(
      physics:
          const AlwaysScrollableScrollPhysics(),
      padding:
          const EdgeInsets.fromLTRB(
        18,
        10,
        18,
        30,
      ),
      itemCount:
          _notifications.length,
      itemBuilder:
          (context, index) {
        return StaggeredReveal(
          index: index,
          child: _buildNotificationCard(
            _notifications[index],
          ),
        );
      },
    );
  }

  Widget _buildNotificationCard(
    Map<String, dynamic>
        notification,
  ) {
    final notificationId =
        _toInt(notification['id']);

    final title =
        notification['title']
                ?.toString() ??
            '';

    final message =
        notification['message']
                ?.toString() ??
            '';

    final type =
        notification['type']
                ?.toString() ??
            'general';

    final isRead =
        notification['is_read'] == true;

    final time =
        _formatNotificationTime(
      notification['created_at'],
    );

    return Dismissible(
      key: ValueKey(
        notificationId,
      ),
      direction:
          DismissDirection.endToStart,
      background: Container(
        margin:
            const EdgeInsets.only(
          bottom: 12,
        ),
        alignment:
            Alignment.centerRight,
        padding:
            const EdgeInsets.only(
          right: 22,
        ),
        decoration:
            BoxDecoration(
          gradient: SkillXColors.linear(
            SkillXColors.gradientOrangePink,
          ),
          borderRadius:
              BorderRadius.circular(
            20,
          ),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 26,
        ),
      ),
      confirmDismiss: (_) async {
        await _deleteNotification(
          notificationId,
        );

        return true;
      },
      child: InkWell(
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        onTap: () {
          _openNotification(
            notification,
          );
        },
        child: Container(
          margin:
              const EdgeInsets.only(
            bottom: 12,
          ),
          padding:
              const EdgeInsets.all(15),
          decoration:
              BoxDecoration(
            color: isRead
                ? SkillXColors.surface
                : SkillXColors.blue
                    .withValues(alpha: 0.06),
            borderRadius:
                BorderRadius.circular(
              20,
            ),
            border: Border.all(
              color: isRead
                  ? SkillXColors.border
                  : SkillXColors.blue
                      .withValues(alpha: 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: SkillXColors.ink
                    .withValues(
                  alpha: 0.04,
                ),
                blurRadius: 10,
                offset:
                    const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildNotificationIcon(
                type,
              ),
              const SizedBox(
                width: 13,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style:
                                SkillXTypography
                                    .bodyMedium
                                    .copyWith(
                              fontSize: 15,
                              fontWeight:
                                  isRead
                                      ? FontWeight
                                          .w600
                                      : FontWeight
                                          .w700,
                              color:
                                  SkillXColors.ink,
                              height:
                                  1.25,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin:
                                const EdgeInsets
                                    .only(
                              top: 5,
                              left: 8,
                            ),
                            decoration:
                                const BoxDecoration(
                              color:
                                  SkillXColors
                                      .blue,
                              shape:
                                  BoxShape
                                      .circle,
                            ),
                          ),
                      ],
                    ),
                    if (message.isNotEmpty) ...[
                      const SizedBox(
                        height: 6,
                      ),
                      Text(
                        message,
                        style:
                            SkillXTypography
                                .bodySmall
                                .copyWith(
                          fontSize: 13,
                          height: 1.45,
                          color:
                              SkillXColors
                                  .textSecondary,
                        ),
                      ),
                    ],
                    if (time.isNotEmpty) ...[
                      const SizedBox(
                        height: 8,
                      ),
                      Text(
                        time,
                        style:
                            SkillXTypography
                                .labelMedium
                                .copyWith(
                          fontSize: 11,
                          color:
                              SkillXColors
                                  .textTertiary,
                          fontWeight:
                              FontWeight
                                  .w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color:
                      SkillXColors.textTertiary,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                onSelected:
                    (value) {
                  if (value ==
                      'read') {
                    _markAsRead(
                      notificationId,
                    );
                  } else if (value ==
                      'delete') {
                    _confirmDelete(
                      notificationId,
                    );
                  }
                },
                itemBuilder:
                    (context) => [
                  if (!isRead)
                    const PopupMenuItem<
                        String>(
                      value: 'read',
                      child: Row(
                        children: [
                          Icon(
                            Icons
                                .done_rounded,
                            size: 20,
                            color:
                                SkillXColors.blue,
                          ),
                          SizedBox(
                            width: 10,
                          ),
                          Text(
                            'Mark as read',
                          ),
                        ],
                      ),
                    ),
                  const PopupMenuItem<
                      String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons
                              .delete_outline_rounded,
                          size: 20,
                          color:
                              SkillXColors.red,
                        ),
                        SizedBox(
                          width: 10,
                        ),
                        Text(
                          'Delete',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(
    String type,
  ) {
    IconData icon;
    List<Color> gradient;

    switch (type.toLowerCase()) {
      case 'exchange_request':
      case 'request':
        icon =
            Icons.person_add_alt_1_rounded;
        gradient =
            SkillXColors.gradientBluePurple;
        break;

      case 'request_accepted':
      case 'accepted':
        icon =
            Icons.check_circle_outline_rounded;
        gradient =
            SkillXColors.gradientGreenCyan;
        break;

      case 'request_rejected':
      case 'rejected':
        icon =
            Icons.cancel_outlined;
        gradient =
            SkillXColors.gradientOrangePink;
        break;

      case 'message':
        icon =
            Icons.chat_bubble_outline_rounded;
        gradient =
            SkillXColors.gradientCyanBlue;
        break;

      case 'exchange':
        icon =
            Icons.swap_horiz_rounded;
        gradient =
            SkillXColors.gradientPurplePink;
        break;

      case 'rating':
        icon =
            Icons.star_border_rounded;
        gradient =
            SkillXColors.gradientOrangePink;
        break;

      default:
        icon =
            Icons.notifications_none_rounded;
        gradient =
            SkillXColors.gradientBluePurple;
    }

    return Container(
      width: 48,
      height: 48,
      decoration:
          BoxDecoration(
        gradient:
            SkillXColors.linear(gradient),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: Colors.white,
        size: 24,
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height:
              MediaQuery.of(context)
                      .size
                      .height *
                  0.7,
          child: Center(
            child: SkillXEmptyState(
              icon:
                  Icons.notifications_none_rounded,
              iconColor:
                  SkillXColors.blue,
              iconGradient:
                  SkillXColors.gradientBluePurple,
              title:
                  'No notifications yet',
              message:
                  'Exchange requests, messages and other updates will appear here.',
            ),
          ),
        ),
      ],
    );
  }
}