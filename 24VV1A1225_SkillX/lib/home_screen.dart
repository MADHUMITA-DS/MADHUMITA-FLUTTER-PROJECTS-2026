import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'ai_assistant_screen.dart';
import 'explore_screen.dart';
import 'login_screen.dart';
import 'my_profile_screen.dart';
import 'notifications_screen.dart';
import 'requests_screen.dart';
import 'study_room_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    _HomeContent(),
    ExploreScreen(),
    RequestsScreen(),
    MyProfileScreen(),
    StudyRoomScreen(),
  ];

  void _onNavigationTap(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: _selectedIndex == 0
          ? AppBar(
              backgroundColor: SkillXColors.background,
              foregroundColor: SkillXColors.ink,
              elevation: 0,
              scrolledUnderElevation: 0,
              titleSpacing: 24,
              title: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: SkillXColors.brandLinear(),
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: [
                        BoxShadow(
                          color: SkillXColors.blue.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Text(
                    'SkillX',
                    style: SkillXTypography.displaySmall,
                  ),
                ],
              ),
              actions: [
                PressScale(
                  scale: 0.9,
                  child: IconButton(
                    tooltip: 'Logout',
                    onPressed: _logout,
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: SkillXColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
            )
          : null,
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onNavigationTap,
        backgroundColor: SkillXColors.surface,
        elevation: 0,
        height: 68,
        indicatorColor: SkillXColors.surfaceSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return SkillXTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: SkillXColors.blue,
              );
            }

            return SkillXTypography.labelMedium.copyWith(
              color: SkillXColors.textTertiary,
            );
          },
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(
              Icons.home_outlined,
              color: SkillXColors.textTertiary,
            ),
            selectedIcon: Icon(
              Icons.home_rounded,
              color: SkillXColors.blue,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.search_outlined,
              color: SkillXColors.textTertiary,
            ),
            selectedIcon: Icon(
              Icons.search_rounded,
              color: SkillXColors.blue,
            ),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.swap_horiz_outlined,
              color: SkillXColors.textTertiary,
            ),
            selectedIcon: Icon(
              Icons.swap_horiz_rounded,
              color: SkillXColors.blue,
            ),
            label: 'Requests',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.person_outline_rounded,
              color: SkillXColors.textTertiary,
            ),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: SkillXColors.blue,
            ),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.groups_outlined,
              color: SkillXColors.textTertiary,
            ),
            selectedIcon: Icon(
              Icons.groups_rounded,
              color: SkillXColors.blue,
            ),
            label: 'Rooms',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HOME CONTENT
// ============================================================

class _HomeContent extends StatefulWidget {
  const _HomeContent();

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;

  String _userName = 'there';

  List<Map<String, dynamic>> _teachingSkills = [];
  List<Map<String, dynamic>> _learningSkills = [];

  int _connectionsCount = 0;
  int _requestsCount = 0;
  int _notificationsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      // --------------------------------------------------------
      // Load profile
      // --------------------------------------------------------
      final profileResponse = await _supabase
          .from('profiles')
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();

      // --------------------------------------------------------
      // Load teaching skills
      // --------------------------------------------------------
      final teachingResponse = await _supabase
          .from('user_skills')
          .select('skill_id, skill_type, skills(name)')
          .eq('user_id', user.id)
          .eq('skill_type', 'teach');

      // --------------------------------------------------------
      // Load learning skills
      // --------------------------------------------------------
      final learningResponse = await _supabase
          .from('user_skills')
          .select('skill_id, skill_type, skills(name)')
          .eq('user_id', user.id)
          .eq('skill_type', 'learn');

      // --------------------------------------------------------
      // Count connections
      // --------------------------------------------------------
      final connectionsResponse = await _supabase
          .from('connections')
          .select('id')
          .or('user1_id.eq.${user.id},user2_id.eq.${user.id}');

      // --------------------------------------------------------
      // Count pending received requests
      // --------------------------------------------------------
      final requestsResponse = await _supabase
          .from('exchange_requests')
          .select('id')
          .eq('receiver_id', user.id)
          .eq('status', 'pending');

      // --------------------------------------------------------
      // Count unread notifications
      // --------------------------------------------------------
      final notificationsResponse = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false);

      final teaching = _convertSkills(teachingResponse);
      final learning = _convertSkills(learningResponse);

      if (!mounted) return;

      setState(() {
        _userName =
            profileResponse?['full_name']?.toString() ??
            user.userMetadata?['full_name']?.toString() ??
            'there';

        _teachingSkills = teaching;
        _learningSkills = learning;

        _connectionsCount = connectionsResponse.length;
        _requestsCount = requestsResponse.length;
        _notificationsCount = notificationsResponse.length;

        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Home dashboard error: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SkillXColors.ink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: const Text(
            'Unable to load your dashboard.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }

  List<Map<String, dynamic>> _convertSkills(dynamic response) {
    final List<Map<String, dynamic>> result = [];

    for (final item in response) {
      final skillData = item['skills'];

      String skillName = '';

      if (skillData is Map) {
        skillName = skillData['name']?.toString() ?? '';
      } else if (skillData is List && skillData.isNotEmpty) {
        final first = skillData.first;

        if (first is Map) {
          skillName = first['name']?.toString() ?? '';
        }
      }

      if (skillName.isNotEmpty) {
        result.add({
          'skill_name': skillName,
          'skill_id': item['skill_id'],
        });
      }
    }

    return result;
  }

  Future<void> _openNotifications() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );

    if (!mounted) return;

    if (result == 'rooms') {
      final homeState =
          context.findAncestorStateOfType<_HomeScreenState>();

      if (homeState != null) {
        homeState.setState(() {
          homeState._selectedIndex = 4;
        });
      }
    }

    await _loadDashboard();
  }

  void _openExplore() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ExploreScreen(),
      ),
    );
  }

  void _openAiAssistant() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AiAssistantScreen(),
      ),
    );
  }

  void _openRequests() {
    final homeState =
        context.findAncestorStateOfType<_HomeScreenState>();

    if (homeState != null) {
      homeState.setState(() {
        homeState._selectedIndex = 2;
      });
    }
  }

  void _openProfile() {
    final homeState =
        context.findAncestorStateOfType<_HomeScreenState>();

    if (homeState != null) {
      homeState.setState(() {
        homeState._selectedIndex = 3;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _HomeLoadingView();
    }

    return SafeArea(
      child: RefreshIndicator(
        color: SkillXColors.blue,
        backgroundColor: SkillXColors.surface,
        onRefresh: _loadDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            24,
            12,
            24,
            32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ------------------------------------------------
              // GREETING HEADER
              // ------------------------------------------------

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello 👋',
                            style: SkillXTypography.labelLarge
                                .copyWith(
                              color: SkillXColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SkillXTypography.displaySmall,
                          ),
                        ],
                      ),
                    ),
                    PressScale(
                      scale: 0.92,
                      child: GestureDetector(
                        onTap: _openNotifications,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: SkillXColors.surface,
                                borderRadius:
                                    BorderRadius.circular(15),
                                border: Border.all(
                                  color: SkillXColors.border,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: SkillXColors.ink
                                        .withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset:
                                        const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: SkillXColors.blue,
                              ),
                            ),
                            if (_notificationsCount > 0)
                              Positioned(
                                right: -3,
                                top: -3,
                                child: Container(
                                  padding:
                                      const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    gradient: SkillXColors
                                        .brandLinear(),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: SkillXColors
                                            .pink
                                            .withValues(alpha: 0.4),
                                        blurRadius: 6,
                                        offset:
                                            const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  constraints:
                                      const BoxConstraints(
                                    minWidth: 19,
                                    minHeight: 19,
                                  ),
                                  child: Text(
                                    _notificationsCount > 9
                                        ? '9+'
                                        : '$_notificationsCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ------------------------------------------------
              // HERO SEARCH CARD
              // ------------------------------------------------

              Reveal(
                delay: const Duration(milliseconds: 60),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    18,
                    18,
                    18,
                    20,
                  ),
                  decoration: BoxDecoration(
                    gradient: SkillXColors.linear(
                        SkillXColors.gradientBluePurple),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: SkillXColors.blue
                            .withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Discover new skills today',
                        style: SkillXTypography.titleLarge
                            .copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Find people who can teach you something new.',
                        style: SkillXTypography.bodySmall
                            .copyWith(
                          color:
                              Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _openExplore,
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: SkillXColors.textSecondary,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Search for skills or people...',
                                style: TextStyle(
                                  color:
                                      SkillXColors.textTertiary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ------------------------------------------------
              // STAT ROW
              // ------------------------------------------------

              StaggeredReveal(
                index: 0,
                child: Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.school_rounded,
                        value: '${_teachingSkills.length}',
                        label: 'Teaching',
                        gradient:
                            SkillXColors.gradientBluePurple,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.menu_book_rounded,
                        value: '${_learningSkills.length}',
                        label: 'Learning',
                        gradient:
                            SkillXColors.gradientGreenCyan,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.people_alt_rounded,
                        value: '$_connectionsCount',
                        label: 'Connections',
                        gradient:
                            SkillXColors.gradientOrangePink,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ------------------------------------------------
              // PENDING REQUESTS BANNER
              // ------------------------------------------------

              if (_requestsCount > 0)
                PressScale(
                  scale: 0.98,
                  child: GestureDetector(
                    onTap: _openRequests,
                    child: Container(
                      width: double.infinity,
                      padding:
                          const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: SkillXColors.linear(
                            SkillXColors
                                .gradientPurplePink),
                        borderRadius:
                            BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: SkillXColors.purple
                                .withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white
                                  .withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.swap_horiz_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'You have $_requestsCount pending exchange request${_requestsCount == 1 ? '' : 's'}.',
                              style: SkillXTypography.bodyMedium
                                  .copyWith(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (_requestsCount > 0)
                const SizedBox(height: 25),

              // ------------------------------------------------
              // ACTIONS
              // ------------------------------------------------

              Text(
                'What would you like to do?',
                style: SkillXTypography.headlineSmall,
              ),

              const SizedBox(height: 15),

              _ActionCard(
                icon: Icons.auto_awesome_rounded,
                title: 'Ask SkillX AI',
                description:
                    'Describe a learning goal and get matched with real mentors.',
                buttonText: 'Talk to SkillX AI',
                onPressed: _openAiAssistant,
                gradient: SkillXColors.gradientPurplePink,
              ),

              const SizedBox(height: 14),

              _ActionCard(
                icon: Icons.search_rounded,
                title: 'Find a Skill',
                description:
                    'Discover people who can teach you something new.',
                buttonText: 'Explore Skills',
                onPressed: _openExplore,
                gradient: SkillXColors.gradientCyanBlue,
              ),

              const SizedBox(height: 14),

              _ActionCard(
                icon: Icons.school_outlined,
                title: 'Share Your Skills',
                description: _teachingSkills.isEmpty
                    ? 'Add skills you can teach to help others.'
                    : '${_teachingSkills.length} skill${_teachingSkills.length == 1 ? '' : 's'} available to teach.',
                buttonText: 'View My Skills',
                onPressed: _openProfile,
                gradient: SkillXColors.gradientBluePurple,
              ),

              const SizedBox(height: 30),

              // ------------------------------------------------
              // LEARNING GOALS
              // ------------------------------------------------

              Text(
                'My Learning Goals',
                style: SkillXTypography.headlineSmall,
              ),

              const SizedBox(height: 15),

              if (_learningSkills.isEmpty)
                const _EmptySkillsCard(
                  message:
                      'You have not selected any learning skills yet.',
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _learningSkills.map((skill) {
                    return SkillChip(
                      label:
                          skill['skill_name']?.toString() ?? '',
                      color: SkillXColors.cyan,
                      selected: true,
                      icon: Icons.check_rounded,
                      onTap: _openProfile,
                    );
                  }).toList(),
                ),

              const SizedBox(height: 30),

              // ------------------------------------------------
              // HOW SKILLX WORKS
              // ------------------------------------------------

              Text(
                'How SkillX works',
                style: SkillXTypography.headlineSmall,
              ),

              const SizedBox(height: 15),

              const _StepCard(
                number: '1',
                icon: Icons.search_rounded,
                title: 'Find someone',
                description:
                    'Search for a skill you want to learn.',
                gradient: SkillXColors.gradientCyanBlue,
              ),

              const _StepCard(
                number: '2',
                icon: Icons.swap_horiz_rounded,
                title: 'Send a request',
                description:
                    'Propose a skill exchange with another person.',
                gradient: SkillXColors.gradientBluePurple,
              ),

              const _StepCard(
                number: '3',
                icon: Icons.people_alt_rounded,
                title: 'Learn together',
                description:
                    'Connect and exchange knowledge.',
                gradient: SkillXColors.gradientGreenCyan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOME LOADING VIEW
// ============================================================

class _HomeLoadingView extends StatelessWidget {
  const _HomeLoadingView();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        children: const [
          _HomeSkeletonRow(),
          SizedBox(height: 24),
          SkillXSkeletonCard(height: 156),
          SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: SkillXSkeletonCard(height: 110),
              ),
              SizedBox(width: 10),
              Expanded(
                child: SkillXSkeletonCard(height: 110),
              ),
              SizedBox(width: 10),
              Expanded(
                child: SkillXSkeletonCard(height: 110),
              ),
            ],
          ),
          SizedBox(height: 28),
          SkillXSkeletonCard(height: 150),
          SizedBox(height: 20),
          SkillXSkeletonCard(height: 150),
        ],
      ),
    );
  }
}

class _HomeSkeletonRow extends StatelessWidget {
  const _HomeSkeletonRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkillXShimmer(
                child: Container(
                  height: 14,
                  width: 80,
                  decoration: BoxDecoration(
                    color: SkillXColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SkillXShimmer(
                child: Container(
                  height: 26,
                  width: 160,
                  decoration: BoxDecoration(
                    color: SkillXColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        SkillXShimmer(
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: SkillXColors.border,
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// STAT CARD
// ============================================================

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final List<Color> gradient;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: SkillXColors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: SkillXColors.ink.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(gradient),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            value,
            style: SkillXTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: SkillXTypography.labelMedium.copyWith(
              color: SkillXColors.textSecondary,
              fontFamily: SkillXFonts.body,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ACTION CARD
// ============================================================

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onPressed;
  final List<Color> gradient;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onPressed,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.98,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: SkillXColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: SkillXColors.ink.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(gradient),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: gradient.first
                        .withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: SkillXTypography.titleMedium
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: SkillXTypography.bodySmall.copyWith(
                      fontSize: 12,
                      height: 1.4,
                      color: SkillXColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 9),
                  GestureDetector(
                    onTap: onPressed,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          buttonText,
                          style: SkillXTypography.labelLarge
                              .copyWith(
                            fontWeight: FontWeight.w800,
                            color: gradient.first,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: gradient.first,
                        ),
                      ],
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
// EMPTY SKILLS
// ============================================================

class _EmptySkillsCard extends StatelessWidget {
  final String message;

  const _EmptySkillsCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient:
                  SkillXColors.linear(SkillXColors.gradientGreenCyan),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              color: Colors.white,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: SkillXTypography.bodySmall.copyWith(
                color: SkillXColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HOW IT WORKS
// ============================================================

class _StepCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final String title;
  final String description;
  final List<Color> gradient;

  const _StepCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SkillXColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: SkillXColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(gradient),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: Text(
                  number,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 17,
                        color: gradient.first,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        title,
                        style: SkillXTypography.titleMedium
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: SkillXTypography.bodySmall.copyWith(
                      fontSize: 12,
                      color: SkillXColors.textSecondary,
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