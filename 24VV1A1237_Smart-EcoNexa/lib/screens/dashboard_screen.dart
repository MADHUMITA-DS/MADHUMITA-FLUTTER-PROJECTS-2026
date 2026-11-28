import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'activities_screen.dart';
import 'discovery_screen.dart';
import 'module_screen.dart';
import 'profile_screen.dart';
import 'welcome_screen.dart';

class DashboardScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const DashboardScreen({
    super.key,
    required this.userId,
    this.userName = 'Explorer',
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ============================================================
  // HIGH-RESOLUTION IMAGE URLS
  // ============================================================

  static const String backgroundImage =
      'https://images.unsplash.com/photo-1470770841072-f978cf4d019e'
      '?auto=format&fit=crop&w=2200&q=90';

  static const String heroImage =
      'https://images.unsplash.com/photo-1441974231531-c6227db76b6e'
      '?auto=format&fit=crop&w=1800&q=90';

  // Environmental group doing cleanup work in nature.
  static const String joinActivitiesImage =
      'https://images.unsplash.com/photo-1758599668547-2b1192c10abb'
      '?auto=format&fit=crop&w=1400&q=90';

  // People enjoying / exploring nature together.
  static const String communityImage =
      'https://images.unsplash.com/photo-1758599669009-5a9002c09487'
      '?auto=format&fit=crop&w=1400&q=90';

  // Nature-related group / forest experience.
  static const String clubImage =
      'https://images.unsplash.com/photo-1730109597411-5f5651e97d11'
      '?auto=format&fit=crop&w=1400&q=90';

  // People peacefully enjoying a lush forest.
  static const String challengeImage =
      'https://images.unsplash.com/photo-1745979105799-c19711b50d73'
      '?auto=format&fit=crop&w=1400&q=90';

  // Nature action / community environmental activity.
  static const String activityImage =
      'https://images.unsplash.com/photo-1758599668547-2b1192c10abb'
      '?auto=format&fit=crop&w=1600&q=90';

  static const String impactImage =
      'https://images.unsplash.com/photo-1469474968028-56623f02e42e'
      '?auto=format&fit=crop&w=1600&q=90';

  static const String wildlifeImage =
      'https://images.unsplash.com/photo-1473448912268-2022ce9509d8'
      '?auto=format&fit=crop&w=1800&q=90';

  // ============================================================
  // DATABASE STATISTICS
  // ============================================================

  int activitiesJoined = 0;
  int peopleConnected = 0;
  int clubsJoined = 0;

  bool isLoadingStats = true;

  // ============================================================
  // SCROLL CONTROLLER + NAVIGATION KEYS
  // ============================================================

  final ScrollController _scrollController = ScrollController();

  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _activitiesKey = GlobalKey();
  final GlobalKey _peopleKey = GlobalKey();
  final GlobalKey _clubsKey = GlobalKey();
  final GlobalKey _challengesKey = GlobalKey();

  int selectedNavIndex = 0;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // DATABASE STATISTICS
  // ============================================================

  Future<void> _loadDashboardStats() async {
    try {
      final db = await DatabaseHelper.instance.database;

      // ----------------------------------------------------------
      // CLUBS JOINED
      // ----------------------------------------------------------

      final clubResult = await db.rawQuery(
        '''
        SELECT COUNT(*) AS total
        FROM club_members
        WHERE user_id = ?
        ''',
        [widget.userId],
      );

      // ----------------------------------------------------------
      // PEOPLE CONNECTED
      // ----------------------------------------------------------

      final connectionResult = await db.rawQuery(
        '''
        SELECT COUNT(*) AS total
        FROM connections
        WHERE status = ?
        AND (sender_id = ? OR receiver_id = ?)
        ''',
        ['accepted', widget.userId, widget.userId],
      );

      // ----------------------------------------------------------
      // ACTIVITIES JOINED
      // ----------------------------------------------------------

      final activityResult = await db.rawQuery(
        '''
        SELECT COUNT(DISTINCT at.activity_id) AS total
        FROM action_teams at
        INNER JOIN team_members tm
          ON tm.team_id = at.id
        WHERE tm.user_id = ?
        ''',
        [widget.userId],
      );

      if (!mounted) return;

      setState(() {
        clubsJoined = (clubResult.first['total'] as num?)?.toInt() ?? 0;

        peopleConnected =
            (connectionResult.first['total'] as num?)?.toInt() ?? 0;

        activitiesJoined =
            (activityResult.first['total'] as num?)?.toInt() ?? 0;

        isLoadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        activitiesJoined = 0;
        peopleConnected = 0;
        clubsJoined = 0;
        isLoadingStats = false;
      });
    }
  }

  // ============================================================
  // BOTTOM NAVIGATION
  // ============================================================

  void _navigateToSection(int index) {
    setState(() {
      selectedNavIndex = index;
    });

    if (index > 0) {
      _openDestination(index);
      return;
    }

    GlobalKey targetKey;

    switch (index) {
      case 1:
        targetKey = _activitiesKey;
        break;

      case 2:
        targetKey = _peopleKey;
        break;

      case 3:
        targetKey = _clubsKey;
        break;

      case 4:
        targetKey = _challengesKey;
        break;

      case 0:
      default:
        targetKey = _homeKey;
        break;
    }

    final targetContext = targetKey.currentContext;

    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
        alignment: 0.05,
      );
    }
  }

  void _openDestination(int index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActivitiesScreen(
            userId: widget.userId,
            userName: widget.userName,
          ),
        ),
      ).then((_) => _loadDashboardStats());
      return;
    }

    if (index == 5) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ProfileScreen(userId: widget.userId, userName: widget.userName),
        ),
      ).then((_) => _loadDashboardStats());
      return;
    }

    final destination = switch (index) {
      2 => DiscoveryDestination.people,
      3 => DiscoveryDestination.clubs,
      _ => DiscoveryDestination.challenges,
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DiscoveryScreen(
          destination: destination,
          userId: widget.userId,
          userName: widget.userName,
        ),
      ),
    );
  }

  void _openModule(EcoModule module) {
    if (module == EcoModule.profile) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ProfileScreen(userId: widget.userId, userName: widget.userName),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ModuleScreen(
          module: module,
          userId: widget.userId,
          userName: widget.userName,
        ),
      ),
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10251B),

      body: Stack(
        children: [
          // ------------------------------------------------------
          // FULL NATURE BACKGROUND
          // ------------------------------------------------------

          Positioned.fill(
            child: Image.network(
              backgroundImage,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: const Color(0xFF10251B));
              },
            ),
          ),

          // Dark transparent layer
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.28)),
          ),

          // ------------------------------------------------------
          // DASHBOARD CONTENT
          // ------------------------------------------------------
          SafeArea(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 30),
              child: Column(
                children: [
                  KeyedSubtree(key: _homeKey, child: _buildTopBar()),

                  _buildHero(),

                  _buildQuickActions(),

                  KeyedSubtree(
                    key: _activitiesKey,
                    child: _buildActivitiesSection(),
                  ),

                  KeyedSubtree(
                    key: _peopleKey,
                    child: _buildCommunitySection(),
                  ),

                  KeyedSubtree(key: _clubsKey, child: _buildClubsSection()),

                  KeyedSubtree(
                    key: _challengesKey,
                    child: _buildChallengeSection(),
                  ),

                  _buildImpactSection(),

                  _buildWildlifeSection(),

                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),

      // ==========================================================
      // BOTTOM NAVIGATION
      // ==========================================================
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // ============================================================
  // BOTTOM NAVIGATION BAR
  // ============================================================

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF062016),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          backgroundColor: const Color(0xFF062016),
          elevation: 0,
          selectedIndex: selectedNavIndex,

          indicatorColor: const Color(0xFF2E7D32),

          onDestinationSelected: _navigateToSection,

          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              );
            }

            return const TextStyle(
              color: Color(0xFF9FB5A7),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            );
          }),

          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: Color(0xFF9FB5A7)),
              selectedIcon: Icon(Icons.home_rounded, color: Colors.white),
              label: 'Home',
            ),

            NavigationDestination(
              icon: Icon(
                Icons.volunteer_activism_outlined,
                color: Color(0xFF9FB5A7),
              ),
              selectedIcon: Icon(
                Icons.volunteer_activism_rounded,
                color: Colors.white,
              ),
              label: 'Activities',
            ),

            NavigationDestination(
              icon: Icon(Icons.groups_outlined, color: Color(0xFF9FB5A7)),
              selectedIcon: Icon(Icons.groups_rounded, color: Colors.white),
              label: 'People',
            ),

            NavigationDestination(
              icon: Icon(Icons.forest_outlined, color: Color(0xFF9FB5A7)),
              selectedIcon: Icon(Icons.forest_rounded, color: Colors.white),
              label: 'Clubs',
            ),

            NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined, color: Color(0xFF9FB5A7)),
              selectedIcon: Icon(
                Icons.emoji_events_rounded,
                color: Colors.white,
              ),
              label: 'Challenges',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
                color: Color(0xFF9FB5A7),
              ),
              selectedIcon: Icon(Icons.person_rounded, color: Colors.white),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TOP BAR
  // ============================================================

  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF09251A).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool mobile = constraints.maxWidth < 700;

          return Row(
            children: [
              // LOGO ICON
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF43A047), Color(0xFF00897B)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF43A047).withValues(alpha: 0.30),
                      blurRadius: 15,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),

              const SizedBox(width: 12),

              // BRAND
              if (!mobile)
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Smart EcoNexa',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Connecting Communities, Conserving Nature.',
                        style: TextStyle(
                          color: Color(0xFFB7D5C3),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                )
              else
                const Spacer(),

              // USER
              if (!mobile)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.person_rounded,
                        color: Color(0xFFA5D6A7),
                        size: 19,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        widget.userName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(width: 10),

              // LOGOUT
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _logout,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          color: Color(0xFF17452E),
                          size: 19,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Logout',
                          style: TextStyle(
                            color: Color(0xFF17452E),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================================
  // HERO
  // ============================================================

  Widget _buildHero() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      height: 440,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            heroImage,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(color: const Color(0xFF17452E));
            },
          ),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF03150C).withValues(alpha: 0.90),
                  const Color(0xFF0A2F1D).withValues(alpha: 0.58),
                  Colors.transparent,
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(34),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.public_rounded,
                            color: Color(0xFFA5D6A7),
                            size: 16,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'COMMUNITY • NATURE • IMPACT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    Text(
                      'Welcome back,\n${widget.userName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 46,
                        height: 1.06,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Connect with people, join meaningful activities, '
                      'discover environmental communities, and create '
                      'a positive impact together.',
                      style: TextStyle(
                        color: Color(0xFFE5F2E9),
                        fontSize: 16,
                        height: 1.65,
                      ),
                    ),

                    const SizedBox(height: 26),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF43A047), Color(0xFF00897B)],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF43A047)
                                .withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.nature_people_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'MAKE AN IMPACT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // QUICK ACTIONS
  // ============================================================

  Widget _buildQuickActions() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.explore_rounded,
            iconColor: const Color(0xFF00897B),
            title: 'Explore Smart EcoNexa',
            subtitle: 'Discover people, activities, clubs and environmental challenges.',
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 700;

              final cards = [
                // ------------------------------------------------
                // JOIN ACTIVITIES
                // Environmental group doing actual nature work
                // ------------------------------------------------

                _quickCard(
                  title: 'Join Activities',
                  subtitle: 'Take action with your community.',
                  image: joinActivitiesImage,
                  icon: Icons.volunteer_activism_rounded,
                  colors: const [Color(0xFF00695C), Color(0xFF26A69A)],
                  onTap: () => _openDestination(1),
                ),

                // ------------------------------------------------
                // MEET PEOPLE
                // ------------------------------------------------
                _quickCard(
                  title: 'Meet People',
                  subtitle: 'Connect with people who care.',
                  image: communityImage,
                  icon: Icons.groups_rounded,
                  colors: const [Color(0xFF1565C0), Color(0xFF42A5F5)],
                  onTap: () => _openDestination(2),
                ),

                // ------------------------------------------------
                // EXPLORE CLUBS
                // Nature / forest group
                // ------------------------------------------------
                _quickCard(
                  title: 'Explore Clubs',
                  subtitle: 'Find communities around nature.',
                  image: clubImage,
                  icon: Icons.forest_rounded,
                  colors: const [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                  onTap: () => _openDestination(3),
                ),

                // ------------------------------------------------
                // ECO CHALLENGES
                // People peacefully enjoying nature
                // ------------------------------------------------
                _quickCard(
                  title: 'Eco Challenges',
                  subtitle: 'Turn small actions into habits.',
                  image: challengeImage,
                  icon: Icons.emoji_events_rounded,
                  colors: const [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                  onTap: () => _openDestination(4),
                ),
              ];

              if (mobile) {
                return Column(
                  children: cards
                      .map(
                        (card) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: card,
                        ),
                      )
                      .toList(),
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: cards
                    .map(
                      (card) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: card,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMUNITY ACTIVITIES
  // ============================================================

  Widget _buildActivitiesSection() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.volunteer_activism_rounded,
            iconColor: const Color(0xFF00897B),
            title: 'Community Activities',
            subtitle: 'Work together through meaningful environmental action.',
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 750;

              final image = _largeImage(
                activityImage,
                height: mobile ? 280 : 390,
              );

              final panel = Container(
                height: mobile ? null : 390,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF004D40),
                      Color(0xFF00897B),
                      Color(0xFF26A69A),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _miniBadge(Icons.nature_people_rounded, 'COMMUNITY ACTION'),

                    const SizedBox(height: 18),

                    const Text(
                      'Make your time\nmeaningful.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        height: 1.10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Join environmental activities, '
                      'work with other members and contribute '
                      'to real community action.',
                      style: TextStyle(
                        color: Color(0xFFE0F2F1),
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    _outlineAction(
                      Icons.arrow_forward_rounded,
                      'EXPLORE ACTIVITIES',
                      () => _openDestination(1),
                    ),
                  ],
                ),
              );

              if (mobile) {
                return Column(
                  children: [image, const SizedBox(height: 16), panel],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 5, child: image),
                  const SizedBox(width: 22),
                  Expanded(flex: 4, child: panel),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PEOPLE & COMMUNITY
  // ============================================================

  Widget _buildCommunitySection() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.groups_rounded,
            iconColor: const Color(0xFF1976D2),
            title: 'People & Community',
            subtitle: 'Build connections with people who share your passion for nature.',
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 750;

              final panel = Container(
                height: mobile ? null : 370,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0D47A1),
                      Color(0xFF1976D2),
                      Color(0xFF42A5F5),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _miniBadge(
                      Icons.connect_without_contact_rounded,
                      'CONNECT',
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Find your\nEco Community.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        height: 1.10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Discover students, volunteers, activists '
                      'and nature lovers who want to make a difference.',
                      style: TextStyle(
                        color: Color(0xFFE3F2FD),
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    _outlineAction(
                      Icons.person_search_rounded,
                      'DISCOVER PEOPLE',
                      () => _openDestination(2),
                    ),
                  ],
                ),
              );

              final image = _largeImage(
                communityImage,
                height: mobile ? 280 : 370,
              );

              if (mobile) {
                return Column(
                  children: [image, const SizedBox(height: 16), panel],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 4, child: panel),
                  const SizedBox(width: 22),
                  Expanded(flex: 5, child: image),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CLUBS
  // ============================================================

  Widget _buildClubsSection() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.forest_rounded,
            iconColor: const Color(0xFF43A047),
            title: 'Clubs & Communities',
            subtitle: 'Join environmental communities and grow together.',
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 750;

              final image = _largeImage(clubImage, height: mobile ? 280 : 370);

              final content = Container(
                height: mobile ? null : 370,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFF43A047).withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  children: [
                    _clubInfoCard(
                      icon: Icons.park_rounded,
                      title: 'Nature & Forest',
                      subtitle: 'Protect forests and green spaces.',
                      color: const Color(0xFF2E7D32),
                    ),

                    const SizedBox(height: 12),

                    _clubInfoCard(
                      icon: Icons.water_drop_rounded,
                      title: 'Water Guardians',
                      subtitle: 'Promote clean and healthy water.',
                      color: const Color(0xFF0277BD),
                    ),

                    const SizedBox(height: 12),

                    _clubInfoCard(
                      icon: Icons.recycling_rounded,
                      title: 'Zero Waste',
                      subtitle: 'Build a cleaner, low-waste community.',
                      color: const Color(0xFFEF6C00),
                    ),
                  ],
                ),
              );

              if (mobile) {
                return Column(
                  children: [image, const SizedBox(height: 16), content],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 5, child: image),
                  const SizedBox(width: 22),
                  Expanded(flex: 4, child: content),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHALLENGES
  // ============================================================

  Widget _buildChallengeSection() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.emoji_events_rounded,
            iconColor: const Color(0xFF8E24AA),
            title: 'Eco Challenges',
            subtitle:
                'Turn everyday environmental actions into achievable goals.',
          ),

          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 750;

              final image = _largeImage(
                challengeImage,
                height: mobile ? 280 : 360,
              );

              final panel = Container(
                height: mobile ? null : 360,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF4A148C),
                      Color(0xFF7B1FA2),
                      Color(0xFFAB47BC),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _miniBadge(Icons.flag_rounded, 'ENVIRONMENTAL CHALLENGE'),

                    const SizedBox(height: 18),

                    const Text(
                      'Small actions.\nBig change.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        height: 1.10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Take part in sustainability challenges '
                      'and turn positive actions into lasting habits.',
                      style: TextStyle(
                        color: Color(0xFFF3E5F5),
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    _outlineAction(
                      Icons.arrow_forward_rounded,
                      'EXPLORE CHALLENGES',
                      () => _openDestination(4),
                    ),
                  ],
                ),
              );

              if (mobile) {
                return Column(
                  children: [image, const SizedBox(height: 16), panel],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 4, child: panel),
                  const SizedBox(width: 22),
                  Expanded(flex: 5, child: image),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // Kept as a reusable module layout for future secondary dashboard sections.
  // ignore: unused_element
  Widget _buildMoreModules() {
    final modules = [
      (
        'Report an Issue',
        'Turn a local problem into community action.',
        'lib/assets/images/environmental_issue.png',
        EcoModule.issues,
        Icons.report_problem_rounded,
      ),
      (
        'Community Feed',
        'Share progress, ideas, and field notes.',
        'lib/assets/images/community_connect.png',
        EcoModule.posts,
        Icons.dynamic_feed_rounded,
      ),
      (
        'Messages',
        'Keep your activity teams connected.',
        'lib/assets/images/shared_impact.png',
        EcoModule.messages,
        Icons.forum_rounded,
      ),
      (
        'My Impact',
        'See your journey and environmental footprint.',
        'lib/assets/images/explore_impact.png',
        EcoModule.profile,
        Icons.insights_rounded,
      ),
    ];

    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.explore_rounded,
            iconColor: const Color(0xFF00A896),
            title: 'More EcoNexa',
            subtitle:
                'Follow an issue, share a story, or keep building your impact.',
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 650 ? 1 : 2;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: columns == 1 ? 2.8 : 2.15,
                children: modules.map((module) {
                  return _moduleCard(
                    title: module.$1,
                    subtitle: module.$2,
                    image: module.$3,
                    module: module.$4,
                    icon: module.$5,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _moduleCard({
    required String title,
    required String subtitle,
    required String image,
    required EcoModule module,
    required IconData icon,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () => _openModule(module),
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: DecorationImage(
              image: AssetImage(image),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.44),
                BlendMode.darken,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFB5F36A), Color(0xFF20D2A0)],
                    ),
                  ),
                  child: Icon(icon, color: const Color(0xFF062218)),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // IMPACT
  // ============================================================

  Widget _buildImpactSection() {
    return _dashboardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            icon: Icons.insights_rounded,
            iconColor: const Color(0xFF00897B),
            title: 'Your Eco Journey',
            subtitle:
                'Your dashboard reflects your actual Smart EcoNexa activity.',
          ),

          const SizedBox(height: 22),

          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 300,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    impactImage,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(color: const Color(0xFF17452E));
                    },
                  ),

                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          const Color(0xFF052016).withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),

                  const Positioned(
                    left: 25,
                    right: 25,
                    bottom: 25,
                    child: Text(
                      'Every connection and every action contributes to a healthier planet.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool mobile = constraints.maxWidth < 650;

              final stats = [
                _statCard(
                  number: activitiesJoined,
                  title: 'Activities Joined',
                  icon: Icons.volunteer_activism_rounded,
                  colors: const [Color(0xFF00695C), Color(0xFF26A69A)],
                ),

                _statCard(
                  number: peopleConnected,
                  title: 'People Connected',
                  icon: Icons.groups_rounded,
                  colors: const [Color(0xFF1565C0), Color(0xFF42A5F5)],
                ),

                _statCard(
                  number: clubsJoined,
                  title: 'Clubs Joined',
                  icon: Icons.forest_rounded,
                  colors: const [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                ),
              ];

              if (mobile) {
                return Column(
                  children: stats
                      .map(
                        (card) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: card,
                        ),
                      )
                      .toList(),
                );
              }

              return Row(
                children: stats
                    .map(
                      (card) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: card,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // WILDLIFE
  // ============================================================

  Widget _buildWildlifeSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      height: 420,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            wildlifeImage,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(color: const Color(0xFF102A1E));
            },
          ),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF03140C).withValues(alpha: 0.94),
                  const Color(0xFF071E13).withValues(alpha: 0.55),
                  Colors.transparent,
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(34),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PROTECT WHAT MATTERS',
                      style: TextStyle(
                        color: Color(0xFFA5D6A7),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Nature is our\nshared home.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        height: 1.08,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Forests, rivers, wildlife and communities '
                      'are all connected. Smart EcoNexa brings '
                      'people together to care for that connection.',
                      style: TextStyle(
                        color: Color(0xFFE0EEE5),
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // FOOTER
  // ============================================================

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 38),
      decoration: BoxDecoration(
        color: const Color(0xFF06180F).withValues(alpha: 0.96),
      ),
      child: const Column(
        children: [
          Icon(Icons.eco_rounded, color: Color(0xFF81C784), size: 32),

          SizedBox(height: 10),

          Text(
            'Smart EcoNexa',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),

          SizedBox(height: 7),

          Text(
            'Connecting Communities, Conserving Nature.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFB9D4C5), fontSize: 13),
          ),

          SizedBox(height: 18),

          Text(
            'CONNECT  •  ACT  •  CONSERVE  •  CREATE IMPACT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF81C784),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),

          SizedBox(height: 18),

          Text(
            '© 2026 Smart EcoNexa',
            style: TextStyle(color: Color(0xFF718E7D), fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REUSABLE DASHBOARD CONTAINER
  // ============================================================

  Widget _dashboardContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.91),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: child,
        ),
      ),
    );
  }

  // ============================================================
  // SECTION HEADING
  // ============================================================

  Widget _sectionHeading({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [iconColor, iconColor.withValues(alpha: 0.65)],
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: iconColor.withValues(alpha: 0.20),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 25),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF17352A),
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF68766E),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // QUICK ACTION CARD
  // ============================================================

  Widget _quickCard({
    required String title,
    required String subtitle,
    required String image,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          height: 270,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: colors),
                    ),
                  );
                },
              ),

              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      colors.first.withValues(alpha: 0.94),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Icon(icon, color: Colors.white, size: 25),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFFEAF5ED),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LARGE IMAGE
  // ============================================================

  Widget _largeImage(String imageUrl, {required double height}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: const Color(0xFF214D37),
              child: const Center(
                child: Icon(
                  Icons.nature_rounded,
                  color: Colors.white,
                  size: 50,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // MINI BADGE
  // ============================================================

  Widget _miniBadge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),

          const SizedBox(width: 6),

          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // OUTLINE ACTION
  // ============================================================

  Widget _outlineAction(IconData icon, String text, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),

              const SizedBox(width: 8),

              Icon(icon, color: Colors.white, size: 17),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CLUB INFORMATION CARD
  // ============================================================

  Widget _clubInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.65)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF24362C),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF718078),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          Icon(Icons.arrow_forward_ios_rounded, color: color, size: 15),
        ],
      ),
    );
  }

  // ============================================================
  // REAL DATABASE STAT CARD
  // ============================================================

  Widget _statCard({
    required int number,
    required String title,
    required IconData icon,
    required List<Color> colors,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
            ),
            child: Icon(icon, color: Colors.white, size: 25),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLoadingStats)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  Text(
                    number.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                const SizedBox(height: 3),

                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFFE8F5E9),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
