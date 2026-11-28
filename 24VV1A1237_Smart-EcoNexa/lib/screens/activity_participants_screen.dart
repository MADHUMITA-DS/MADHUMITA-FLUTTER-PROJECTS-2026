import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../widgets/stored_image.dart';

class ActivityParticipantsScreen extends StatefulWidget {
  final int activityId;
  final String activityTitle;

  const ActivityParticipantsScreen({
    super.key,
    required this.activityId,
    required this.activityTitle,
  });

  @override
  State<ActivityParticipantsScreen> createState() =>
      _ActivityParticipantsScreenState();
}

class _ActivityParticipantsScreenState
    extends State<ActivityParticipantsScreen> {
  List<Map<String, dynamic>> participants = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  Future<void> _loadParticipants() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery(
      '''
      SELECT u.id, u.name, u.bio, u.profile_image, ap.joined_at
      FROM activity_participants ap
      INNER JOIN users u ON u.id = ap.user_id
      WHERE ap.activity_id = ?
      ORDER BY ap.joined_at ASC
    ''',
      [widget.activityId],
    );
    if (!mounted) return;
    setState(() {
      participants = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('People Joined'),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'lib/assets/images/connect_people.png',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.68)),
          ),
          SafeArea(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFB5F36A)),
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _header(),
                      const SizedBox(height: 18),
                      if (participants.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 70),
                          child: Center(
                            child: Text(
                              'Be the first person to join this activity.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        )
                      else
                        ...participants.map(_participantCard),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        colors: [Color(0xDD07543C), Color(0xDD116E8A)],
      ),
    ),
    child: Row(
      children: [
        const Icon(Icons.groups_rounded, color: Color(0xFFB5F36A), size: 42),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            '${participants.length} people joined\n${widget.activityTitle}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _participantCard(Map<String, dynamic> participant) {
    final joinedAt = DateTime.tryParse(
      participant['joined_at']?.toString() ?? '',
    );
    final joinedText = joinedAt == null
        ? 'Joined recently'
        : '${joinedAt.day}/${joinedAt.month}/${joinedAt.year} ${joinedAt.hour.toString().padLeft(2, '0')}:${joinedAt.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 54,
              height: 54,
              child: StoredImage(
                value: participant['profile_image']?.toString(),
                fallback: const ColoredBox(
                  color: Color(0xFF20B486),
                  child: Icon(
                    Icons.person_rounded,
                    color: Color(0xFF062218),
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant['name']?.toString() ?? 'Community member',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  participant['bio']?.toString().isNotEmpty == true
                      ? participant['bio'].toString()
                      : 'Environmental community member',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 5),
                Text(
                  joinedText,
                  style: const TextStyle(
                    color: Color(0xFFB5F36A),
                    fontSize: 11,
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
