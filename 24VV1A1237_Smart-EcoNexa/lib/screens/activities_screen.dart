import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../widgets/stored_image.dart';
import 'activity_details_screen.dart';
import 'activity_form_screen.dart';
import 'activity_participants_screen.dart';
import 'discovery_screen.dart';
import 'profile_screen.dart';

class ActivitiesScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const ActivitiesScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  // ============================================================
  // BACKGROUND / VISUAL IMAGES
  // ============================================================

  static const String backgroundImage =
      'https://images.unsplash.com/photo-1441974231531-c6227db76b6e'
      '?auto=format&fit=crop&w=2200&q=90';

  static const String defaultActivityImage =
      'https://images.unsplash.com/photo-1469474968028-56623f02e42e'
      '?auto=format&fit=crop&w=1400&q=90';

  // ============================================================
  // DATA
  // ============================================================

  List<Map<String, dynamic>> _activities = [];

  bool _isLoading = true;

  String _selectedFilter = 'All';

  final TextEditingController _searchController = TextEditingController();

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _searchController.addListener(_applySearch);

    _loadActivities();
  }

  @override
  void dispose() {
    _searchController.removeListener(_applySearch);
    _searchController.dispose();

    super.dispose();
  }

  // ============================================================
  // LOAD ACTIVITIES
  // ============================================================

  Future<void> _loadActivities() async {
    try {
      final db = await DatabaseHelper.instance.database;

      final result = await db.rawQuery('''
        SELECT
          a.id,
          a.club_id,
          a.issue_id,
          a.created_by,
          a.title,
          a.description,
          a.activity_date,
          a.location_name,
          a.latitude,
          a.longitude,
          a.image_path,
          a.status,
          a.created_at,

          c.name AS club_name,

          (
            SELECT COUNT(*)
            FROM activity_participants ap
            WHERE ap.activity_id = a.id
          ) AS participant_count

        FROM activities a

        LEFT JOIN clubs c
          ON c.id = a.club_id

        ORDER BY
          CASE
            WHEN a.activity_date IS NULL THEN 1
            ELSE 0
          END,
          a.activity_date ASC,
          a.created_at DESC
      ''');

      if (!mounted) return;

      setState(() {
        _activities = result;
        _isLoading = false;
      });

      await _loadJoinedStatuses();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _activities = [];
        _isLoading = false;
      });

      _showMessage('Unable to load activities.', isError: true);
    }
  }

  // ============================================================
  // SEARCH
  // ============================================================

  void _applySearch() {
    setState(() {});
  }

  List<Map<String, dynamic>> get _filteredActivities {
    String searchText = _searchController.text.trim().toLowerCase();

    DateTime now = DateTime.now();

    return _activities.where((activity) {
      // --------------------------------------------------------
      // SEARCH BY TITLE OR LOCATION
      // --------------------------------------------------------

      final title = activity['title']?.toString().toLowerCase() ?? '';

      final location =
          activity['location_name']?.toString().toLowerCase() ?? '';

      final club = activity['club_name']?.toString().toLowerCase() ?? '';

      final matchesSearch =
          searchText.isEmpty ||
          title.contains(searchText) ||
          location.contains(searchText) ||
          club.contains(searchText);

      if (!matchesSearch) {
        return false;
      }

      // --------------------------------------------------------
      // FILTER
      // --------------------------------------------------------

      final activityDateString = activity['activity_date']?.toString();

      DateTime? activityDate;

      if (activityDateString != null && activityDateString.isNotEmpty) {
        activityDate = DateTime.tryParse(activityDateString);
      }

      if (_selectedFilter == 'All') {
        return true;
      }

      if (_selectedFilter == 'Upcoming') {
        if (activityDate == null) {
          return false;
        }

        return activityDate.isAfter(now);
      }

      if (_selectedFilter == 'Joined') {
        return _isUserJoined(activity);
      }

      if (_selectedFilter == 'Completed') {
        if (!_isUserJoined(activity) || activityDate == null) return false;
        return activityDate.isBefore(now);
      }

      return true;
    }).toList();
  }

  // ============================================================
  // CHECK WHETHER USER JOINED
  // ============================================================

  bool _isUserJoined(Map<String, dynamic> activity) {
    final joined = activity['_joined']?.toString() == 'true';

    return joined;
  }

  // ============================================================
  // LOAD JOINED STATUS
  // ============================================================

  Future<void> _loadJoinedStatuses() async {
    try {
      final db = await DatabaseHelper.instance.database;

      for (final activity in _activities) {
        final activityId = int.tryParse(activity['id'].toString());

        if (activityId == null) {
          continue;
        }

        final result = await db.query(
          'activity_participants',
          where: 'activity_id = ? AND user_id = ?',
          whereArgs: [activityId, widget.userId],
          limit: 1,
        );

        activity['_joined'] = result.isNotEmpty ? 'true' : 'false';
      }

      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Keep page usable even if joined status fails.
    }
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(dynamic value) {
    if (value == null) {
      return 'Date not specified';
    }

    final dateString = value.toString();

    if (dateString.isEmpty) {
      return 'Date not specified';
    }

    final date = DateTime.tryParse(dateString);

    if (date == null) {
      return dateString;
    }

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

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final time = date.hour == 0 && date.minute == 0 ? '' : ' at $hour:$minute';
    return '${date.day} ${months[date.month - 1]} ${date.year}$time';
  }

  // ============================================================
  // STATUS
  // ============================================================

  String _getActivityStatus(Map<String, dynamic> activity) {
    final status = activity['status']?.toString().toLowerCase();

    if (status == 'completed') {
      return 'Completed';
    }

    if (status == 'cancelled') {
      return 'Cancelled';
    }

    final dateString = activity['activity_date']?.toString();

    if (dateString != null && dateString.isNotEmpty) {
      final date = DateTime.tryParse(dateString);

      if (date != null && date.isBefore(DateTime.now())) {
        return 'Completed';
      }
    }

    return 'Upcoming';
  }

  // ============================================================
  // OPEN DETAILS
  // ============================================================

  void _openActivityDetails(Map<String, dynamic> activity) {
    final activityId = int.tryParse(activity['id'].toString());

    if (activityId == null) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ActivityDetailsScreen(
          activityId: activityId,
          userId: widget.userId,
          userName: widget.userName,
        ),
      ),
    ).then((_) {
      _loadActivities();
      _loadJoinedStatuses();
    });
  }

  void _openParticipants(Map<String, dynamic> activity) {
    final activityId = int.tryParse(activity['id'].toString());
    if (activityId == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityParticipantsScreen(
          activityId: activityId,
          activityTitle: activity['title']?.toString() ?? 'Activity',
        ),
      ),
    );
  }

  // ============================================================
  // FILTER BUTTON
  // ============================================================

  Widget _filterButton(String title) {
    final selected = _selectedFilter == title;

    return GestureDetector(
      onTap: () {
        if (title == 'Create') {
          Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => CreateActivityScreen(
                userId: widget.userId,
                userName: widget.userName,
              ),
            ),
          ).then((created) {
            if (created == true) _loadActivities();
          });
          return;
        }
        setState(() {
          _selectedFilter = title;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF00C853), Color(0xFF64DD17)],
                )
              : LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.08),
                  ],
                ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00C853).withValues(alpha: 0.28),
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ICON BADGE
  // ============================================================

  Widget _iconBadge({
    required IconData icon,
    required List<Color> colors,
    double size = 42,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.48),
    );
  }

  // ============================================================
  // ACTIVITY CARD
  // ============================================================

  Widget _activityCard(Map<String, dynamic> activity) {
    final title = activity['title']?.toString() ?? 'Environmental Activity';

    final description = activity['description']?.toString() ?? '';

    final location =
        activity['location_name']?.toString() ?? 'Location not specified';

    final club = activity['club_name']?.toString() ?? 'Community Activity';

    final participants =
        int.tryParse(activity['participant_count']?.toString() ?? '0') ?? 0;

    final status = _getActivityStatus(activity);

    final joined = _isUserJoined(activity);

    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------------------------------------------------------
          // IMAGE
          // ------------------------------------------------------

          SizedBox(
            height: 210,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                StoredImage(
                  value: activity['image_path']?.toString(),
                  fit: BoxFit.cover,
                  fallback: Image.network(
                    defaultActivityImage,
                    fit: BoxFit.cover,
                  ),
                ),

                // Dark image overlay
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.05),
                        Colors.black.withValues(alpha: 0.70),
                      ],
                    ),
                  ),
                ),

                // Status
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: status == 'Completed'
                          ? Colors.black.withValues(alpha: 0.50)
                          : const Color(0xFF00C853).withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      status,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // Bottom title
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 18,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ------------------------------------------------------
          // DETAILS
          // ------------------------------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Club
                Row(
                  children: [
                    _iconBadge(
                      icon: Icons.groups_rounded,
                      colors: const [Color(0xFF00BFA5), Color(0xFF1DE9B6)],
                      size: 36,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        club,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Date + Location
                Row(
                  children: [
                    Expanded(
                      child: _infoItem(
                        icon: Icons.calendar_month_rounded,
                        text: _formatDate(activity['activity_date']),
                        colors: const [Color(0xFF7C4DFF), Color(0xFFB388FF)],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _infoItem(
                        icon: Icons.location_on_rounded,
                        text: location,
                        colors: const [Color(0xFFFF7043), Color(0xFFFFAB91)],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Participants
                _infoItem(
                  icon: Icons.diversity_3_rounded,
                  text: '$participants people joined',
                  colors: const [Color(0xFF00C853), Color(0xFF69F0AE)],
                ),

                if (description.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // View details
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openParticipants(activity),
                        icon: const Icon(Icons.groups_rounded, size: 17),
                        label: const Text('People Joined'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00C853), Color(0xFF64DD17)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00C853)
                                  .withValues(alpha: 0.25),
                              blurRadius: 15,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              _openActivityDetails(activity);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'View Details',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.20,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      joined
                                          ? Icons.check_rounded
                                          : Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFO ITEM
  // ============================================================

  Widget _infoItem({
    required IconData icon,
    required String text,
    required List<Color> colors,
  }) {
    return Row(
      children: [
        _iconBadge(icon: icon, colors: colors, size: 34),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _emptyState() {
    final searchText = _searchController.text.trim();

    String title;

    String message;

    if (searchText.isNotEmpty) {
      title = 'No activities found';
      message =
          'Try searching with another activity name, village, '
          'town or location.';
    } else if (_selectedFilter == 'Joined') {
      title = 'No joined activities';
      message = 'Activities you join will appear here.';
    } else if (_selectedFilter == 'Completed') {
      title = 'No completed activities';
      message = 'Your completed activities will appear here.';
    } else {
      title = 'No activities yet';
      message = 'Activities created by clubs will appear here.';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 25),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          _iconBadge(
            icon: Icons.nature_people_rounded,
            colors: const [Color(0xFF00C853), Color(0xFF69F0AE)],
            size: 68,
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              _iconBadge(
                icon: isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                colors: isError
                    ? const [Color(0xFFD50000), Color(0xFFFF5252)]
                    : const [Color(0xFF00C853), Color(0xFF69F0AE)],
                size: 34,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF10261D),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  void _navigateFromBar(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.pop(context);
      return;
    }
    if (index == 5) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ProfileScreen(userId: widget.userId, userName: widget.userName),
        ),
      );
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

  Widget _bottomNavigation() => NavigationBar(
    backgroundColor: const Color(0xFF062016),
    indicatorColor: const Color(0xFF2E7D32),
    selectedIndex: 1,
    onDestinationSelected: _navigateFromBar,
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined, color: Color(0xFF9FB5A7)),
        selectedIcon: Icon(Icons.home_rounded, color: Colors.white),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.volunteer_activism_outlined, color: Color(0xFF9FB5A7)),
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
        selectedIcon: Icon(Icons.emoji_events_rounded, color: Colors.white),
        label: 'Challenges',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded, color: Color(0xFF9FB5A7)),
        selectedIcon: Icon(Icons.person_rounded, color: Colors.white),
        label: 'Profile',
      ),
    ],
  );

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF03140D),
      bottomNavigationBar: _bottomNavigation(),
      body: Stack(
        children: [
          // ======================================================
          // FULL BACKGROUND IMAGE
          // ======================================================

          Positioned.fill(
            child: Image.network(
              backgroundImage,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF0B3D2E), Color(0xFF03140D)],
                    ),
                  ),
                );
              },
            ),
          ),

          // ======================================================
          // DARK OVERLAY
          // ======================================================
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.48),
                    const Color(0xFF03140D).withValues(alpha: 0.93),
                  ],
                  stops: const [0.0, 0.75],
                ),
              ),
            ),
          ),

          // ======================================================
          // CONTENT
          // ======================================================
          SafeArea(
            child: RefreshIndicator(
              color: const Color(0xFF00C853),
              backgroundColor: const Color(0xFF10261D),
              onRefresh: () async {
                await _loadActivities();
                await _loadJoinedStatuses();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 35),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ==================================================
                        // TOP BAR
                        // ==================================================

                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                Navigator.pop(context);
                              },
                              child: _iconBadge(
                                icon: Icons.arrow_back_rounded,
                                colors: const [
                                  Color(0xFF263238),
                                  Color(0xFF546E7A),
                                ],
                                size: 44,
                              ),
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Environmental Activities',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Discover. Participate. Create impact.',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.68,
                                      ),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ActivityHistoryScreen(
                                        userId: widget.userId,
                                        userName: widget.userName,
                                      ),
                                    ),
                                  ),
                                  child: _iconBadge(
                                    icon: Icons.history_rounded,
                                    colors: const [
                                      Color(0xFF7E57C2),
                                      Color(0xFFB39DDB),
                                    ],
                                    size: 44,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () async {
                                    await _loadActivities();
                                    await _loadJoinedStatuses();
                                  },
                                  child: _iconBadge(
                                    icon: Icons.refresh_rounded,
                                    colors: const [
                                      Color(0xFF00897B),
                                      Color(0xFF26A69A),
                                    ],
                                    size: 44,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // ==================================================
                        // HERO
                        // ==================================================
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xCC0A3D2E), Color(0x991B5E20)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _iconBadge(
                                icon: Icons.volunteer_activism_rounded,
                                colors: const [
                                  Color(0xFF00C853),
                                  Color(0xFF76FF03),
                                ],
                                size: 62,
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Make a difference together',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Find environmental activities '
                                      'near your village, town or favourite place '
                                      'and join the community.',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        // ==================================================
                        // SEARCH
                        // ==================================================
                        Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xDDFFFFFF), Color(0xCCF1FFF6)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.20),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(
                              color: Color(0xFF10261D),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search activity or location...',
                              hintStyle: TextStyle(
                                color: const Color(0xFF345248)
                                    .withValues(alpha: 0.70),
                                fontSize: 13,
                              ),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.all(9),
                                child: _iconBadge(
                                  icon: Icons.search_rounded,
                                  colors: const [
                                    Color(0xFF00C853),
                                    Color(0xFF64DD17),
                                  ],
                                  size: 38,
                                ),
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                      },
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: Color(0xFF345248),
                                      ),
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 17,
                                horizontal: 8,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // FILTERS
                        // ==================================================
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _filterButton('All'),
                              const SizedBox(width: 9),
                              _filterButton('Upcoming'),
                              const SizedBox(width: 9),
                              _filterButton('Joined'),
                              const SizedBox(width: 9),
                              _filterButton('Completed'),
                              const SizedBox(width: 9),
                              _filterButton('Create'),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ==================================================
                        // RESULT COUNT
                        // ==================================================
                        Row(
                          children: [
                            _iconBadge(
                              icon: Icons.explore_rounded,
                              colors: const [
                                Color(0xFF00897B),
                                Color(0xFF26A69A),
                              ],
                              size: 40,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${_filteredActivities.length} activities',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // ACTIVITIES
                        // ==================================================
                        if (_isLoading)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 70),
                              child: Column(
                                children: [
                                  _iconBadge(
                                    icon: Icons.nature_rounded,
                                    colors: const [
                                      Color(0xFF00C853),
                                      Color(0xFF69F0AE),
                                    ],
                                    size: 64,
                                  ),
                                  const SizedBox(height: 18),
                                  const Text(
                                    'Loading activities...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (_filteredActivities.isEmpty)
                          _emptyState()
                        else
                          ..._filteredActivities.map(_activityCard),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
