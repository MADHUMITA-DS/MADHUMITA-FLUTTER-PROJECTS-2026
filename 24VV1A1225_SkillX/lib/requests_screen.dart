import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_screen.dart';
import 'public_profile_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen>
    with SingleTickerProviderStateMixin {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase = Supabase.instance.client;

  late TabController _tabController;

  RealtimeChannel? _requestChannel;

  List<Map<String, dynamic>> _receivedRequests = [];
  List<Map<String, dynamic>> _sentRequests = [];

  bool _isLoading = true;
  int? _processingRequestId;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      vsync: this,
    );

    _loadRequests();
    _subscribeToRequests();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    if (_requestChannel != null) {
      _supabase.removeChannel(_requestChannel!);
    }

    _tabController.dispose();

    super.dispose();
  }

  // ============================================================
  // REALTIME REQUEST LISTENER
  // ============================================================

  void _subscribeToRequests() {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      return;
    }

    _requestChannel = _supabase
        .channel('exchange-requests-${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'exchange_requests',
          callback: (payload) {
            final newRow = payload.newRecord;

            final receiverId =
                newRow['receiver_id']?.toString();

            final senderId =
                newRow['sender_id']?.toString();

            if (receiverId == user.id ||
                senderId == user.id) {
              _loadRequests();
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'exchange_requests',
          callback: (payload) {
            final newRow = payload.newRecord;

            final receiverId =
                newRow['receiver_id']?.toString();

            final senderId =
                newRow['sender_id']?.toString();

            if (receiverId == user.id ||
                senderId == user.id) {
              _loadRequests();
            }
          },
        )
        .subscribe();
  }

  // ============================================================
  // LOAD REQUESTS
  // ============================================================

  Future<void> _loadRequests() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _receivedRequests = [];
        _sentRequests = [];
      });

      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      // ========================================================
      // GET RECEIVED REQUESTS
      // ========================================================

      final receivedResponse = await _supabase
          .from('exchange_requests')
          .select(
            'id, sender_id, receiver_id, skill_id, '
            'skill_to_teach_id, message, status, created_at',
          )
          .eq('receiver_id', user.id)
          .order(
            'created_at',
            ascending: false,
          );

      // ========================================================
      // GET SENT REQUESTS
      // ========================================================

      final sentResponse = await _supabase
          .from('exchange_requests')
          .select(
            'id, sender_id, receiver_id, skill_id, '
            'skill_to_teach_id, message, status, created_at',
          )
          .eq('sender_id', user.id)
          .order(
            'created_at',
            ascending: false,
          );

      final receivedRows =
          List<Map<String, dynamic>>.from(
        receivedResponse,
      );

      final sentRows =
          List<Map<String, dynamic>>.from(
        sentResponse,
      );

      // ========================================================
      // BUILD RECEIVED REQUESTS
      // ========================================================

      final received =
          await _buildReceivedRequests(
        receivedRows,
      );

      // ========================================================
      // BUILD SENT REQUESTS
      // ========================================================

      final sent =
          await _buildSentRequests(
        sentRows,
      );

      if (!mounted) return;

      setState(() {
        _receivedRequests = received;
        _sentRequests = sent;
        _isLoading = false;
        _processingRequestId = null;
      });
    } catch (e) {
      debugPrint(
        'LOAD REQUESTS ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _processingRequestId = null;
      });

      _showMessage(
        'Failed to load requests.',
        isError: true,
      );
    }
  }

  // ============================================================
  // BUILD RECEIVED REQUEST DATA
  // ============================================================

  Future<List<Map<String, dynamic>>>
      _buildReceivedRequests(
    List<Map<String, dynamic>> rows,
  ) async {
    final result =
        <Map<String, dynamic>>[];

    for (final row in rows) {
      final senderId =
          row['sender_id']?.toString();

      final senderName =
          await _getProfileName(senderId);

      final skillToLearnName =
          await _getSkillName(
        row['skill_id'],
      );

      final skillToTeachName =
          await _getSkillName(
        row['skill_to_teach_id'],
      );

      result.add({
        'request_id': row['id'],
        'sender_id': row['sender_id'],
        'receiver_id': row['receiver_id'],
        'skill_id': row['skill_id'],
        'skill_to_teach_id':
            row['skill_to_teach_id'],
        'message': row['message'],
        'status': row['status'],
        'created_at': row['created_at'],
        'sender_name': senderName,
        'skill_to_learn_name':
            skillToLearnName,
        'skill_to_teach_name':
            skillToTeachName,
      });
    }

    return result;
  }

  // ============================================================
  // BUILD SENT REQUEST DATA
  // ============================================================

  Future<List<Map<String, dynamic>>>
      _buildSentRequests(
    List<Map<String, dynamic>> rows,
  ) async {
    final result =
        <Map<String, dynamic>>[];

    for (final row in rows) {
      final receiverId =
          row['receiver_id']?.toString();

      final receiverName =
          await _getProfileName(receiverId);

      final skillToLearnName =
          await _getSkillName(
        row['skill_id'],
      );

      final skillToTeachName =
          await _getSkillName(
        row['skill_to_teach_id'],
      );

      result.add({
        'request_id': row['id'],
        'sender_id': row['sender_id'],
        'receiver_id': row['receiver_id'],
        'skill_id': row['skill_id'],
        'skill_to_teach_id':
            row['skill_to_teach_id'],
        'message': row['message'],
        'status': row['status'],
        'created_at': row['created_at'],
        'receiver_name': receiverName,
        'skill_to_learn_name':
            skillToLearnName,
        'skill_to_teach_name':
            skillToTeachName,
      });
    }

    return result;
  }

  // ============================================================
  // GET PROFILE NAME
  // ============================================================

  Future<String> _getProfileName(
    String? userId,
  ) async {
    if (userId == null ||
        userId.trim().isEmpty) {
      return 'Student';
    }

    try {
      final response = await _supabase
          .from('profiles')
          .select('full_name')
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        return 'Student';
      }

      final name =
          response['full_name']?.toString().trim();

      if (name == null || name.isEmpty) {
        return 'Student';
      }

      return name;
    } catch (e) {
      debugPrint(
        'PROFILE NAME ERROR: $e',
      );

      return 'Student';
    }
  }

  // ============================================================
  // GET SKILL NAME
  // ============================================================

  Future<String> _getSkillName(
    dynamic skillId,
  ) async {
    if (skillId == null) {
      return 'Skill';
    }

    try {
      final response = await _supabase
          .from('skills')
          .select('name')
          .eq('id', skillId)
          .maybeSingle();

      if (response == null) {
        return 'Skill';
      }

      final name =
          response['name']?.toString().trim();

      if (name == null || name.isEmpty) {
        return 'Skill';
      }

      return name;
    } catch (e) {
      debugPrint(
        'SKILL NAME ERROR: $e',
      );

      return 'Skill';
    }
  }

  // ============================================================
  // ACCEPT REQUEST
  // ============================================================

  Future<void> _acceptRequest(
    Map<String, dynamic> request,
  ) async {
    final requestId =
        _toInt(request['request_id']);

    if (requestId == null) {
      _showMessage(
        'Invalid request.',
        isError: true,
      );
      return;
    }

    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      _showMessage(
        'Please log in again.',
        isError: true,
      );
      return;
    }

    final receiverId =
        request['receiver_id']?.toString();

    if (receiverId != currentUser.id) {
      _showMessage(
        'You cannot accept this request.',
        isError: true,
      );
      return;
    }

    if (_processingRequestId != null) {
      return;
    }

    setState(() {
      _processingRequestId = requestId;
    });

    try {
      await _supabase.rpc(
        'accept_exchange_request',
        params: {
          'p_request_id': requestId,
        },
      );

      if (!mounted) return;

      _showMessage(
        'Exchange request accepted!',
      );

      await _loadRequests();

      final senderId =
          request['sender_id']?.toString();

      final senderName =
          request['sender_name']?.toString() ??
          'Student';

      if (!mounted ||
          senderId == null ||
          senderId.isEmpty) {
        return;
      }

      final connectionId = await _findConnectionId(
        currentUserId: currentUser.id,
        partnerId: senderId,
      );

      if (connectionId == null || !mounted) {
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => ChatScreen(
            connectionId: connectionId,
            partnerId: senderId,
            partnerName: senderName,
          ),
        ),
      );

      if (!mounted) return;

      await _loadRequests();
    } catch (e) {
      debugPrint(
        'ACCEPT REQUEST ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _processingRequestId = null;
      });

      _showMessage(
        'Could not accept request.',
        isError: true,
      );
    }
  }

  // ============================================================
  // REJECT REQUEST
  // ============================================================

  Future<void> _rejectRequest(
    Map<String, dynamic> request,
  ) async {
    final requestId =
        _toInt(request['request_id']);

    if (requestId == null) {
      _showMessage(
        'Invalid request.',
        isError: true,
      );
      return;
    }

    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    final receiverId =
        request['receiver_id']?.toString();

    if (receiverId != currentUser.id) {
      _showMessage(
        'You cannot reject this request.',
        isError: true,
      );
      return;
    }

    if (_processingRequestId != null) {
      return;
    }

    setState(() {
      _processingRequestId = requestId;
    });

    try {
      await _supabase
          .from('exchange_requests')
          .update({
            'status': 'rejected',
            'updated_at':
                DateTime.now().toIso8601String(),
          })
          .eq('id', requestId)
          .eq(
            'receiver_id',
            currentUser.id,
          )
          .eq(
            'status',
            'pending',
          );

      if (!mounted) return;

      _showMessage(
        'Exchange request rejected.',
      );

      await _loadRequests();
    } catch (e) {
      debugPrint(
        'REJECT REQUEST ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _processingRequestId = null;
      });

      _showMessage(
        'Could not reject request.',
        isError: true,
      );
    }
  }

  // ============================================================
  // CANCEL REQUEST
  // ============================================================

  Future<void> _cancelRequest(
    Map<String, dynamic> request,
  ) async {
    final requestId =
        _toInt(request['request_id']);

    if (requestId == null) {
      _showMessage(
        'Invalid request.',
        isError: true,
      );
      return;
    }

    if (_processingRequestId != null) {
      return;
    }

    final shouldCancel =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor:
              SkillXColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          title: const Text(
            'Cancel Request?',
            style: TextStyle(
              color: SkillXColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: const Text(
            'Are you sure you want to cancel this exchange request?',
            style: TextStyle(
              color:
                  SkillXColors.textSecondary,
              height: 1.45,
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
                'Keep',
                style: TextStyle(
                  color: SkillXColors.blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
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
              child: const Text(
                'Cancel Request',
              ),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true) {
      return;
    }

    final currentUser =
        _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _processingRequestId = requestId;
    });

    try {
      await _supabase
          .from('exchange_requests')
          .update({
            'status': 'cancelled',
            'updated_at':
                DateTime.now().toIso8601String(),
          })
          .eq('id', requestId)
          .eq(
            'sender_id',
            currentUser.id,
          )
          .eq(
            'status',
            'pending',
          );

      if (!mounted) return;

      _showMessage(
        'Exchange request cancelled.',
      );

      await _loadRequests();
    } catch (e) {
      debugPrint(
        'CANCEL REQUEST ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _processingRequestId = null;
      });

      _showMessage(
        'Could not cancel request.',
        isError: true,
      );
    }
  }

  // ============================================================
  // OPEN PROFILE
  // ============================================================

  void _openProfile({
    required String userId,
    required String userName,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PublicProfileScreen(
          userId: userId,
          userName: userName,
          bio: '',
          college: '',
          department: '',
          yearOfStudy: '',
          teachingSkills: const [],
          learningSkills: const [],
        ),
      ),
    );
  }

  // ============================================================
  // FIND CONNECTION AFTER ACCEPT
  // ============================================================

  Future<int?> _findConnectionId({
    required String currentUserId,
    required String partnerId,
  }) async {
    try {
      final rows = await _supabase
          .from('connections')
          .select('id, user1_id, user2_id')
          .or(
            'user1_id.eq.$currentUserId,'
            'user2_id.eq.$currentUserId',
          );

      for (final row in rows) {
        final user1Id = row['user1_id']?.toString();
        final user2Id = row['user2_id']?.toString();

        if (user1Id == partnerId || user2Id == partnerId) {
          return _toInt(row['id']);
        }
      }

      return null;
    } catch (e) {
      debugPrint(
        'FIND CONNECTION ERROR: $e',
      );

      return null;
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value.toString(),
    );
  }

  String _getSkillToLearn(
    Map<String, dynamic> request,
  ) {
    final value =
        request['skill_to_learn_name'];

    if (value == null ||
        value.toString().trim().isEmpty) {
      return 'Skill';
    }

    return value.toString();
  }

  String _getSkillToTeach(
    Map<String, dynamic> request,
  ) {
    final value =
        request['skill_to_teach_name'];

    if (value == null ||
        value.toString().trim().isEmpty) {
      return 'Skill';
    }

    return value.toString();
  }

  String _formatDate(
    String? dateString,
  ) {
    if (dateString == null ||
        dateString.trim().isEmpty) {
      return '';
    }

    try {
      final date =
          DateTime.parse(dateString).toLocal();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return '';
    }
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
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor:
              isError
                  ? SkillXColors.red
                  : SkillXColors.green,
          behavior:
              SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _buildAvatar(String name) {
    return SkillXAvatar(
      name: name,
      radius: 26,
      gradient:
          SkillXColors.gradientBluePurple,
    );
  }

  // ============================================================
  // SKILL BOX
  // ============================================================

  Widget _buildSkillBox({
    required IconData icon,
    required String title,
    required String skill,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius:
            BorderRadius.circular(15),
        border: Border.all(
          color: SkillXColors.border,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientBluePurple,
              ),
              borderRadius:
                  BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: SkillXTypography.labelMedium
                .copyWith(
              fontSize: 10.5,
              color: SkillXColors.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            skill,
            maxLines: 2,
            overflow:
                TextOverflow.ellipsis,
            style:
                SkillXTypography.bodyMedium
                    .copyWith(
              fontWeight: FontWeight.w600,
              color: SkillXColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE BOX
  // ============================================================

  Widget _buildMessageBox(
    String message,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius:
            BorderRadius.circular(14),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientPurplePink,
              ),
              borderRadius:
                  BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.format_quote_rounded,
              size: 15,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style:
                  SkillXTypography.bodySmall
                      .copyWith(
                color:
                    SkillXColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS CHIP
  // ============================================================

  Widget _buildStatusChip(
    String status,
  ) {
    String label;
    IconData icon;
    Color color;
    Color background;

    switch (status) {
      case 'accepted':
        label = 'Accepted';
        icon = Icons.check_circle_outline;
        color = SkillXColors.green;
        background = SkillXColors.green
            .withValues(alpha: 0.12);
        break;

      case 'rejected':
        label = 'Rejected';
        icon = Icons.cancel_outlined;
        color = SkillXColors.red;
        background =
            SkillXColors.red.withValues(alpha: 0.10);
        break;

      case 'cancelled':
        label = 'Cancelled';
        icon = Icons.remove_circle_outline;
        color = SkillXColors.textTertiary;
        background = SkillXColors.surfaceMuted;
        break;

      default:
        label = 'Pending';
        icon = Icons.schedule_outlined;
        color = SkillXColors.orange;
        background =
            SkillXColors.orange.withValues(alpha: 0.12);
    }

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: SkillXTypography.labelMedium
                .copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REQUEST CARD
  // ============================================================

  Widget _buildRequestCard({
    required String name,
    required String? userId,
    required String message,
    required String status,
    required String date,
    required String wantsToLearn,
    required String canTeach,
    required bool isReceived,
    required bool isProcessing,
    required Map<String, dynamic> request,
  }) {
    return SkillXCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Reveal(
            delay: Duration.zero,
            child: Row(
              children: [
                PressScale(
                  onTap: userId == null
                      ? null
                      : () {
                          _openProfile(
                            userId: userId,
                            userName: name,
                          );
                        },
                  child: _buildAvatar(name),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style:
                            SkillXTypography.titleLarge
                                .copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: SkillXColors.ink,
                        ),
                      ),
                      if (date.isNotEmpty)
                        Text(
                          date,
                          style:
                              SkillXTypography.bodySmall
                                  .copyWith(
                            fontSize: 11.5,
                            color:
                                SkillXColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                _buildStatusChip(status),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _buildSkillBox(
                  icon: Icons.school_outlined,
                  title: isReceived
                      ? 'Wants to learn'
                      : 'You want to learn',
                  skill: wantsToLearn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSkillBox(
                  icon: Icons.auto_awesome_outlined,
                  title: isReceived
                      ? 'Can teach'
                      : 'You will teach',
                  skill: canTeach,
                ),
              ),
            ],
          ),

          if (message.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildMessageBox(message),
          ],

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: userId == null
                  ? null
                  : () {
                      _openProfile(
                        userId: userId,
                        userName: name,
                      );
                    },
              icon: const Icon(
                Icons.person_outline_rounded,
                size: 19,
              ),
              label:
                  const Text('View Profile'),
              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    SkillXColors.blue,
                side: BorderSide(
                  color: SkillXColors.blue
                      .withValues(alpha: 0.35),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          if (isReceived &&
              status == 'pending') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        isProcessing
                            ? null
                            : () {
                                _rejectRequest(
                                  request,
                                );
                              },
                    style: OutlinedButton
                        .styleFrom(
                      foregroundColor:
                          SkillXColors.red,
                      side: BorderSide(
                        color: SkillXColors.red
                            .withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(14),
                      ),
                    ),
                    child:
                        const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                        isProcessing
                            ? null
                            : () {
                                _acceptRequest(
                                  request,
                                );
                              },
                    style: ElevatedButton
                        .styleFrom(
                      backgroundColor:
                          SkillXColors.blue,
                      foregroundColor:
                          Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(14),
                      ),
                    ),
                    child: isProcessing
                        ? const SizedBox(
                            height: 19,
                            width: 19,
                            child:
                                CircularProgressIndicator(
                              strokeWidth: 2,
                              color:
                                  Colors.white,
                            ),
                          )
                        : const Text(
                            'Accept',
                            style: TextStyle(
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],

          if (!isReceived &&
              status == 'pending') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed:
                    isProcessing
                        ? null
                        : () {
                            _cancelRequest(
                              request,
                            );
                          },
                style:
                    OutlinedButton.styleFrom(
                  foregroundColor:
                      SkillXColors.red,
                  side: BorderSide(
                    color: SkillXColors.red
                        .withValues(alpha: 0.35),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                ),
                child: isProcessing
                    ? const SizedBox(
                        height: 19,
                        width: 19,
                        child:
                            CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              SkillXColors.red,
                        ),
                      )
                    : const Text(
                        'Cancel Request',
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 430,
          child: Center(
            child: SkillXEmptyState(
              icon: icon,
              iconGradient:
                  SkillXColors.gradientBluePurple,
              title: title,
              message: message,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // LOADING
  // ============================================================

  Widget _buildLoading() {
    return const SkillXLoadingList(count: 3);
  }

  // ============================================================
  // RECEIVED TAB
  // ============================================================

  Widget _buildReceivedTab() {
    if (_isLoading) {
      return _buildLoading();
    }

    if (_receivedRequests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.inbox_outlined,
        title: 'No incoming requests',
        message:
            'When another student wants to exchange skills with you, their request will appear here.',
      );
    }

    return RefreshIndicator(
      color: SkillXColors.blue,
      onRefresh: _loadRequests,
      child: ListView.builder(
        padding:
            const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          30,
        ),
        physics:
            const AlwaysScrollableScrollPhysics(),
        itemCount:
            _receivedRequests.length,
        itemBuilder:
            (context, index) {
          return StaggeredReveal(
            index: index,
            child: _buildRequestCard(
              name:
                  _receivedRequests[index]
                      ['sender_name']
                      .toString(),
              userId:
                  _receivedRequests[index]
                      ['sender_id']
                      ?.toString(),
              message:
                  _receivedRequests[index]
                          ['message']
                      ?.toString() ??
                      '',
              status:
                  _receivedRequests[index]
                          ['status']
                      ?.toString()
                      .toLowerCase() ??
                      'pending',
              date: _formatDate(
                _receivedRequests[index]
                        ['created_at']
                    ?.toString(),
              ),
              wantsToLearn:
                  _getSkillToLearn(
                _receivedRequests[index],
              ),
              canTeach:
                  _getSkillToTeach(
                _receivedRequests[index],
              ),
              isReceived: true,
              isProcessing:
                  _processingRequestId ==
                      _toInt(
                        _receivedRequests[index]
                            ['request_id'],
                      ),
              request:
                  _receivedRequests[index],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // SENT TAB
  // ============================================================

  Widget _buildSentTab() {
    if (_isLoading) {
      return _buildLoading();
    }

    if (_sentRequests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.send_outlined,
        title: 'No sent requests',
        message:
            'Find a student with a skill you want to learn and send them an exchange request.',
      );
    }

    return RefreshIndicator(
      color: SkillXColors.blue,
      onRefresh: _loadRequests,
      child: ListView.builder(
        padding:
            const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          30,
        ),
        physics:
            const AlwaysScrollableScrollPhysics(),
        itemCount:
            _sentRequests.length,
        itemBuilder:
            (context, index) {
          return StaggeredReveal(
            index: index,
            child: _buildRequestCard(
              name:
                  _sentRequests[index]
                      ['receiver_name']
                      .toString(),
              userId:
                  _sentRequests[index]
                      ['receiver_id']
                      ?.toString(),
              message:
                  _sentRequests[index]
                          ['message']
                      ?.toString() ??
                      '',
              status:
                  _sentRequests[index]
                          ['status']
                      ?.toString()
                      .toLowerCase() ??
                      'pending',
              date: _formatDate(
                _sentRequests[index]
                        ['created_at']
                    ?.toString(),
              ),
              wantsToLearn:
                  _getSkillToLearn(
                _sentRequests[index],
              ),
              canTeach:
                  _getSkillToTeach(
                _sentRequests[index],
              ),
              isReceived: false,
              isProcessing:
                  _processingRequestId ==
                      _toInt(
                        _sentRequests[index]
                            ['request_id'],
                      ),
              request:
                  _sentRequests[index],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          SkillXColors.background,
      appBar: AppBar(
        backgroundColor:
            SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        centerTitle: false,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: SkillXColors.brandLinear(),
                borderRadius:
                    BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Requests',
              style: SkillXTypography.headlineSmall
                  .copyWith(
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize:
              const Size.fromHeight(56),
          child: Container(
            margin:
                const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              10,
            ),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: SkillXColors.surface,
              borderRadius:
                  BorderRadius.circular(16),
              border: Border.all(
                color: SkillXColors.border,
                width: 1,
              ),
            ),
            child: TabBar(
              controller:
                  _tabController,
              labelColor: Colors.white,
              unselectedLabelColor:
                  SkillXColors.textSecondary,
              indicator:
                  BoxDecoration(
                gradient:
                    SkillXColors.brandLinear(),
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              indicatorSize:
                  TabBarIndicatorSize.tab,
              dividerColor:
                  Colors.transparent,
              labelStyle:
                  SkillXTypography.labelMedium
                      .copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle:
                  SkillXTypography.labelMedium
                      .copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(
                  icon: Icon(
                    Icons.inbox_outlined,
                    size: 18,
                  ),
                  text: 'Received',
                ),
                Tab(
                  icon: Icon(
                    Icons.send_outlined,
                    size: 18,
                  ),
                  text: 'Sent',
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller:
            _tabController,
        children: [
          _buildReceivedTab(),
          _buildSentTab(),
        ],
      ),
    );
  }
}