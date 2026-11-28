import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'edit_profile_screen.dart';
import 'welcome_screen.dart';
import '../widgets/stored_image.dart';

class ProfileScreen extends StatefulWidget {
  final int userId;
  final String userName;
  const ProfileScreen({
    super.key,
    required this.userId,
    required this.userName,
  });
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? user;
  Map<String, int> stats = {};
  double impactTotal = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final users = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [widget.userId],
      limit: 1,
    );
    final clubs = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM club_members WHERE user_id = ?',
      [widget.userId],
    );
    final createdClubs = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM clubs WHERE founder_id = ?',
      [widget.userId],
    );
    final activities = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM activity_participants WHERE user_id = ?',
      [widget.userId],
    );
    final upcoming = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM activities a INNER JOIN activity_participants p ON p.activity_id = a.id WHERE p.user_id = ? AND a.activity_date > ?',
      [widget.userId, DateTime.now().toIso8601String()],
    );
    final completed = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM activities a INNER JOIN activity_participants p ON p.activity_id = a.id WHERE p.user_id = ? AND a.activity_date < ?',
      [widget.userId, DateTime.now().toIso8601String()],
    );
    final connections = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM connections WHERE status = ? AND (sender_id = ? OR receiver_id = ?)',
      ['accepted', widget.userId, widget.userId],
    );
    final impact = await db.rawQuery(
      'SELECT COALESCE(SUM(metric_value), 0) AS total FROM impact_records ir INNER JOIN activity_participants ap ON ap.activity_id = ir.activity_id WHERE ap.user_id = ?',
      [widget.userId],
    );
    if (!mounted) return;
    setState(() {
      user = users.isEmpty ? {'name': widget.userName} : users.first;
      stats = {
        'clubs': _count(clubs),
        'createdClubs': _count(createdClubs),
        'activities': _count(activities),
        'upcoming': _count(upcoming),
        'completed': _count(completed),
        'connections': _count(connections),
      };
      impactTotal = (impact.first['total'] as num?)?.toDouble() ?? 0;
      loading = false;
    });
  }

  int _count(List<Map<String, dynamic>> rows) =>
      (rows.first['total'] as num?)?.toInt() ?? 0;

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(userId: widget.userId),
      ),
    );
    if (changed == true) {
      _load();
    }
  }

  void _logout() => Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    (_) => false,
  );

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final current = user!;
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'lib/assets/images/explore_impact.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.7)),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: const Color(0xFFB5F36A),
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
                children: [
                  Row(
                    children: [
                      const BackButton(color: Colors.white),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'My Profile & Impact',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _edit,
                        color: const Color(0xFFB5F36A),
                        icon: const Icon(Icons.edit_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _header(current),
                  const SizedBox(height: 18),
                  _section(
                    'YOUR ECO STATS',
                    Icons.insights_rounded,
                    _statsGrid(),
                  ),
                  _section(
                    'MY ACTIVITIES',
                    Icons.volunteer_activism_rounded,
                    _statsGrid(
                      values: {
                        'Joined': stats['activities']!,
                        'Upcoming': stats['upcoming']!,
                        'Completed': stats['completed']!,
                      },
                    ),
                  ),
                  _section(
                    'MY CLUBS & CONNECTIONS',
                    Icons.groups_rounded,
                    _statsGrid(
                      values: {
                        'Clubs joined': stats['clubs']!,
                        'Clubs created': stats['createdClubs']!,
                        'Connections': stats['connections']!,
                      },
                    ),
                  ),
                  _section(
                    'MY IMPACT',
                    Icons.eco_rounded,
                    Text(
                      '${impactTotal.toStringAsFixed(1)} recorded impact units',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit profile'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Logout'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(Map<String, dynamic> current) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        colors: [Color(0xDD07543C), Color(0xDD116E8A)],
      ),
    ),
    child: Row(
      children: [
        ClipOval(
          child: SizedBox(
            width: 82,
            height: 82,
            child: StoredImage(
              value: current['profile_image']?.toString(),
              fallback: const ColoredBox(
                color: Color(0xFFB5F36A),
                child: Icon(
                  Icons.person_rounded,
                  color: Color(0xFF062218),
                  size: 42,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                current['name']?.toString() ?? widget.userName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                current['email']?.toString() ?? '',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                current['bio']?.toString().isNotEmpty == true
                    ? current['bio'].toString()
                    : 'Building a healthier community.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _section(String title, IconData icon, Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFFB5F36A)),
            const SizedBox(width: 9),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
  Widget _statsGrid({Map<String, int>? values}) {
    final data =
        values ??
        {
          'Clubs joined': stats['clubs']!,
          'Activities': stats['activities']!,
          'Connections': stats['connections']!,
        };
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: data.entries
          .map(
            (entry) => Container(
              width: 108,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xAA0E8172), Color(0xAA146C9C)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      color: Color(0xFFB5F36A),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    entry.key,
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
