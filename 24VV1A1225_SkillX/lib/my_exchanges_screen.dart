import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'exchange_details_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class MyExchangesScreen extends StatefulWidget {
  const MyExchangesScreen({super.key});

  @override
  State<MyExchangesScreen> createState() => _MyExchangesScreenState();
}

class _MyExchangesScreenState extends State<MyExchangesScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _supabase = Supabase.instance.client;

  late TabController _tabController;

  List<Map<String, dynamic>> _activeExchanges = [];
  List<Map<String, dynamic>> _completedExchanges = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      vsync: this,
    );

    _loadExchanges();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadExchanges() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userId = currentUser.id;

      final rows = await _supabase
          .from('connections')
          .select('''
            id,
            user1_id,
            user2_id,
            status,
            completed_at,
            created_at
          ''')
          .or('user1_id.eq.$userId,user2_id.eq.$userId')
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> active = [];
      final List<Map<String, dynamic>> completed = [];

      for (final rawRow in rows) {
        final row = Map<String, dynamic>.from(rawRow);

        final user1Id = row['user1_id']?.toString();
        final user2Id = row['user2_id']?.toString();

        if (user1Id == null || user2Id == null) {
          continue;
        }

        final partnerId =
            user1Id == userId ? user2Id : user1Id;

        final acceptedRequest = await _supabase
            .from('exchange_requests')
            .select('sender_id, receiver_id, skill_id, skill_to_teach_id')
            .eq('status', 'accepted')
            .or(
              'and(sender_id.eq.$user1Id,receiver_id.eq.$user2Id),'
              'and(sender_id.eq.$user2Id,receiver_id.eq.$user1Id)',
            )
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        String partnerName = 'Student';

        try {
          final profile = await _supabase
              .from('profiles')
              .select('full_name')
              .eq('id', partnerId)
              .maybeSingle();

          if (profile != null) {
            partnerName =
                profile['full_name']?.toString() ?? 'Student';
          }
        } catch (_) {
          // Keep default partner name.
        }

        String skillToLearn = 'Not specified';
        String skillToTeach = 'Not specified';

        if (acceptedRequest != null) {
          final requestSenderId =
              acceptedRequest['sender_id']?.toString();
          final skillIds = [
            acceptedRequest['skill_id'],
            acceptedRequest['skill_to_teach_id'],
          ];

          final skillRows = await _supabase
              .from('skills')
              .select('id, name')
              .inFilter('id', skillIds);

          final skillNames = <String, String>{};

          for (final skill in skillRows) {
            final skillId = skill['id']?.toString();
            final skillName = skill['name']?.toString();

            if (skillId != null && skillName != null) {
              skillNames[skillId] = skillName;
            }
          }

          final senderWantsToLearn =
              skillNames[acceptedRequest['skill_id']?.toString()];
          final senderCanTeach =
              skillNames[acceptedRequest['skill_to_teach_id']?.toString()];

          if (requestSenderId == userId) {
            skillToLearn = senderWantsToLearn ?? skillToLearn;
            skillToTeach = senderCanTeach ?? skillToTeach;
          } else {
            skillToLearn = senderCanTeach ?? skillToLearn;
            skillToTeach = senderWantsToLearn ?? skillToTeach;
          }
        }

        final status =
            row['status']?.toString().toLowerCase() ?? 'active';

        final exchange = <String, dynamic>{
          'connection_id': row['id'],
          'user1_id': user1Id,
          'user2_id': user2Id,
          'partner_id': partnerId,
          'partner_name': partnerName,
          'skill_to_learn': skillToLearn,
          'skill_to_teach': skillToTeach,
          'status': status,
          'started_at': row['created_at']?.toString(),
          'completed_at': row['completed_at']?.toString(),
        };

        if (status == 'completed') {
          completed.add(exchange);
        } else {
          active.add(exchange);
        }
      }

      if (!mounted) return;

      setState(() {
        _activeExchanges = active;
        _completedExchanges = completed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Failed to load exchanges: $e',
        isError: true,
      );
    }
  }

  Future<void> _openExchange(
    Map<String, dynamic> exchange,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      return;
    }

    final connectionId = _toInt(
      exchange['connection_id'],
    );

    final user1Id = exchange['user1_id']?.toString();
    final user2Id = exchange['user2_id']?.toString();

    if (connectionId == null ||
        user1Id == null ||
        user2Id == null) {
      if (!mounted) return;

      _showMessage(
        'Exchange information is unavailable.',
        isError: true,
      );

      return;
    }

    final currentUserId = currentUser.id;

    final partnerId =
        user1Id == currentUserId ? user2Id : user1Id;

    final partnerName =
        exchange['partner_name']?.toString() ?? 'Student';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExchangeDetailsScreen(
          userId: partnerId,
          connectionId: connectionId,
          partnerName: partnerName,
          skillToLearn:
              exchange['skill_to_learn']?.toString() ??
                  'Not specified',
          skillToTeach:
              exchange['skill_to_teach']?.toString() ??
                  'Not specified',
          status:
              exchange['status']?.toString() ?? 'active',
        ),
      ),
    ).then((_) {
      _loadExchanges();
    });
  }

  int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    return int.tryParse(value.toString());
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) {
      return '';
    }

    try {
      final date = DateTime.parse(value);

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
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? SkillXColors.red : SkillXColors.ink,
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

  Widget _buildExchangeCard(
    Map<String, dynamic> exchange,
  ) {
    final partnerName =
        exchange['partner_name']?.toString() ?? 'Student';

    final status =
        exchange['status']?.toString().toLowerCase() ?? 'active';

    final startedAt = _formatDate(
      exchange['started_at']?.toString(),
    );

    final completedAt = _formatDate(
      exchange['completed_at']?.toString(),
    );

    final isCompleted = status == 'completed';

    final List<Color> avatarGradient = isCompleted
        ? SkillXColors.gradientGreenCyan
        : SkillXColors.gradientBluePurple;

    final Color accent =
        isCompleted ? SkillXColors.green : SkillXColors.blue;

    return PressScale(
      onTap: () => _openExchange(exchange),
      child: SkillXCard(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SkillXAvatar(
              name: partnerName,
              radius: 28,
              gradient: avatarGradient,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SkillXTypography.titleLarge.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: SkillXColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        isCompleted
                            ? Icons.check_circle_outline_rounded
                            : Icons.sync_rounded,
                        size: 16,
                        color: accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isCompleted
                            ? 'Completed'
                            : 'Active exchange',
                        style: SkillXTypography.labelMedium.copyWith(
                          fontSize: 13,
                          color: isCompleted
                              ? accent
                              : SkillXColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (isCompleted &&
                      completedAt.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Completed $completedAt',
                      style: SkillXTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  ] else if (startedAt.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Started $startedAt',
                      style: SkillXTypography.bodySmall.copyWith(
                        fontSize: 12,
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: SkillXColors.brandLinear(),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required bool completed,
  }) {
    return Center(
      child: SkillXEmptyState(
        icon: completed
            ? Icons.check_circle_outline_rounded
            : Icons.people_outline_rounded,
        iconColor: completed
            ? SkillXColors.green
            : SkillXColors.blue,
        iconGradient: completed
            ? SkillXColors.gradientGreenCyan
            : SkillXColors.gradientBluePurple,
        title: completed
            ? 'No completed exchanges'
            : 'No active exchanges',
        message: completed
            ? 'Your completed skill exchanges will appear here.'
            : 'Accept an exchange request to start learning and teaching with another student.',
      ),
    );
  }

  Widget _buildTabContent({
    required List<Map<String, dynamic>> exchanges,
    required bool completed,
  }) {
    if (_isLoading) {
      return const SkillXLoadingList(count: 3);
    }

    if (exchanges.isEmpty) {
      return RefreshIndicator(
        color: SkillXColors.blue,
        backgroundColor: SkillXColors.surface,
        onRefresh: _loadExchanges,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              child: _buildEmptyState(
                completed: completed,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: SkillXColors.blue,
      backgroundColor: SkillXColors.surface,
      onRefresh: _loadExchanges,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          16,
          18,
          16,
          30,
        ),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: exchanges.length,
        itemBuilder: (context, index) {
          return StaggeredReveal(
            index: index,
            child: _buildExchangeCard(
              exchanges[index],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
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
                Icons.swap_horiz_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'My Exchanges',
              style: SkillXTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: SkillXColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: SkillXColors.border,
                width: 1,
              ),
            ),
            child: TabBar(
              controller: _tabController,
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
                  icon: Icon(Icons.sync_rounded, size: 18),
                  text: 'Active',
                ),
                Tab(
                  icon: Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  text: 'Completed',
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabContent(
            exchanges: _activeExchanges,
            completed: false,
          ),
          _buildTabContent(
            exchanges: _completedExchanges,
            completed: true,
          ),
        ],
      ),
    );
  }
}