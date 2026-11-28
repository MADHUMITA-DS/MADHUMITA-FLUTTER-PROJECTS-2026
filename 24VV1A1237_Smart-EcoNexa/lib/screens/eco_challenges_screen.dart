import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class EcoChallengesScreen extends StatefulWidget {
  final int userId;
  final String userName;
  const EcoChallengesScreen({
    super.key,
    required this.userId,
    required this.userName,
  });
  @override
  State<EcoChallengesScreen> createState() => _EcoChallengesScreenState();
}

class _EcoChallengesScreenState extends State<EcoChallengesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  List<Map<String, dynamic>> active = [];
  List<Map<String, dynamic>> completed = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    await _ensureStarterChallenges(db);
    final rows = await db.rawQuery(
      '''SELECT c.*, cp.joined_at, cc.completed_at,
      (SELECT COUNT(*) FROM challenge_participants p WHERE p.challenge_id = c.id) AS participant_count
      FROM challenges c LEFT JOIN challenge_participants cp ON cp.challenge_id = c.id AND cp.user_id = ?
      LEFT JOIN challenge_completions cc ON cc.challenge_id = c.id AND cc.user_id = ?
      ORDER BY CASE WHEN c.cadence = 'daily' THEN 0 ELSE 1 END, c.end_date ASC''',
      [widget.userId, widget.userId],
    );
    if (!mounted) return;
    setState(() {
      active = rows.where((row) => row['completed_at'] == null).toList();
      completed = rows.where((row) => row['completed_at'] != null).toList();
      loading = false;
    });
  }

  Future<void> _ensureStarterChallenges(dynamic db) async {
    final count = _countRows(
      await db.rawQuery(
        "SELECT COUNT(*) AS total FROM challenges WHERE cadence IN ('daily', 'weekly')",
      ),
    );
    if (count > 0) return;
    final now = DateTime.now();
    await db.insert('challenges', {
      'title': 'Daily Nature Check-in',
      'description': 'Spend ten mindful minutes outdoors and record one natural detail you noticed.',
      'start_date': now.toIso8601String(),
      'end_date': now.add(const Duration(days: 1)).toIso8601String(),
      'cadence': 'daily',
      'created_at': now.toIso8601String(),
    });
    await db.insert('challenges', {
      'title': 'Weekly Waste-Less Mission',
      'description': 'Collect and correctly sort recyclable waste from your home or neighborhood this week.',
      'start_date': now.toIso8601String(),
      'end_date': now.add(const Duration(days: 7)).toIso8601String(),
      'cadence': 'weekly',
      'created_at': now.toIso8601String(),
    });
  }

  int _countRows(List<Map<String, dynamic>> rows) =>
      (rows.first['total'] as num?)?.toInt() ?? 0;

  Future<void> _toggleJoin(Map<String, dynamic> challenge) async {
    final db = await DatabaseHelper.instance.database;
    final id = int.parse(challenge['id'].toString());
    final joined = challenge['joined_at'] != null;
    if (joined) {
      await db.delete(
        'challenge_participants',
        where: 'challenge_id = ? AND user_id = ?',
        whereArgs: [id, widget.userId],
      );
    } else {
      await db.insert('challenge_participants', {
        'challenge_id': id,
        'user_id': widget.userId,
        'joined_at': DateTime.now().toIso8601String(),
      });
    }
    _load();
  }

  Future<void> _complete(Map<String, dynamic> challenge) async {
    final db = await DatabaseHelper.instance.database;
    final id = int.parse(challenge['id'].toString());
    if (challenge['joined_at'] == null) {
      await db.insert('challenge_participants', {
        'challenge_id': id,
        'user_id': widget.userId,
        'joined_at': DateTime.now().toIso8601String(),
      });
    }
    await db.insert('challenge_completions', {
      'challenge_id': id,
      'user_id': widget.userId,
      'completed_at': DateTime.now().toIso8601String(),
    });
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF071E17),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: const Text('Eco Challenges'),
      bottom: TabBar(
        controller: tabs,
        indicatorColor: const Color(0xFFB5F36A),
        tabs: const [
          Tab(text: 'Daily & Weekly'),
          Tab(text: 'Completed'),
        ],
      ),
    ),
    body: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'lib/assets/images/protect_nature.png',
            fit: BoxFit.cover,
          ),
        ),
        Positioned.fill(
          child: Container(color: Colors.black.withValues(alpha: 0.68)),
        ),
        if (loading)
          const Center(
            child: CircularProgressIndicator(color: Color(0xFFB5F36A)),
          )
        else
          TabBarView(
            controller: tabs,
            children: [
              _challengeList(active, false),
              _challengeList(completed, true),
            ],
          ),
      ],
    ),
  );

  Widget _challengeList(List<Map<String, dynamic>> data, bool isCompleted) =>
      RefreshIndicator(
        color: const Color(0xFFB5F36A),
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: data.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.only(top: 80),
                    child: Center(
                      child: Text(
                        'No challenges here yet.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                ]
              : data.map((challenge) => _card(challenge, isCompleted)).toList(),
        ),
      );

  Widget _card(Map<String, dynamic> challenge, bool isCompleted) {
    final daily = challenge['cadence']?.toString() == 'daily';
    final joined = challenge['joined_at'] != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFD166), Color(0xFFB5F36A)],
                  ),
                ),
                child: Icon(
                  daily ? Icons.today_rounded : Icons.date_range_rounded,
                  color: const Color(0xFF173B20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge['title'].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      daily ? 'DAILY CHALLENGE' : 'WEEKLY CHALLENGE',
                      style: const TextStyle(
                        color: Color(0xFFB5F36A),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            challenge['description'].toString(),
            style: const TextStyle(color: Colors.white70, height: 1.45),
          ),
          const SizedBox(height: 10),
          Text(
            '${challenge['participant_count'] ?? 0} participants',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 15),
          if (isCompleted)
            const Chip(
              avatar: Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF062218),
              ),
              label: Text('Completed'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _toggleJoin(challenge),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    child: Text(joined ? 'Leave challenge' : 'Join challenge'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: joined
                        ? () => _complete(challenge)
                        : () => _complete(challenge),
                    icon: const Icon(Icons.task_alt_rounded, size: 17),
                    label: const Text('Complete'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
