import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../widgets/stored_image.dart';
import 'activity_participants_screen.dart';

class ActivityDetailsScreen extends StatefulWidget {
  final int activityId;
  final int userId;
  final String userName;

  const ActivityDetailsScreen({
    super.key,
    required this.activityId,
    required this.userId,
    required this.userName,
  });

  @override
  State<ActivityDetailsScreen> createState() => _ActivityDetailsScreenState();
}

class _ActivityDetailsScreenState extends State<ActivityDetailsScreen> {
  Map<String, dynamic>? _activity;
  int _participantCount = 0;
  bool _joined = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final db = await DatabaseHelper.instance.database;
    final activity = await db.rawQuery(
      '''
      SELECT a.*, c.name AS club_name, u.name AS creator_name
      FROM activities a
      LEFT JOIN clubs c ON c.id = a.club_id
      LEFT JOIN users u ON u.id = a.created_by
      WHERE a.id = ?
      LIMIT 1
    ''',
      [widget.activityId],
    );
    if (activity.isEmpty || !mounted) return;
    final participants = await db.query(
      'activity_participants',
      where: 'activity_id = ?',
      whereArgs: [widget.activityId],
    );
    final joined = await db.query(
      'activity_participants',
      where: 'activity_id = ? AND user_id = ?',
      whereArgs: [widget.activityId, widget.userId],
      limit: 1,
    );
    setState(() {
      _activity = activity.first;
      _participantCount = participants.length;
      _joined = joined.isNotEmpty;
      _loading = false;
    });
  }

  Future<void> _toggleParticipation() async {
    setState(() => _saving = true);
    final db = await DatabaseHelper.instance.database;
    if (_joined) {
      await db.delete(
        'activity_participants',
        where: 'activity_id = ? AND user_id = ?',
        whereArgs: [widget.activityId, widget.userId],
      );
    } else {
      await db.insert('activity_participants', {
        'activity_id': widget.activityId,
        'user_id': widget.userId,
        'joined_at': DateTime.now().toIso8601String(),
      });
    }
    if (!mounted) return;
    setState(() {
      _joined = !_joined;
      _participantCount += _joined ? 1 : -1;
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _joined ? 'You joined this activity.' : 'You left this activity.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final activity = _activity;
    if (activity == null) {
      return const Scaffold(body: Center(child: Text('Activity not found')));
    }
    final title = activity['title']?.toString() ?? 'Environmental Activity';
    final description =
        activity['description']?.toString() ??
        'Join the community and make a meaningful difference.';
    final location =
        activity['location_name']?.toString() ?? 'Location to be confirmed';
    final activityDate = DateTime.tryParse(
      activity['activity_date']?.toString() ?? '',
    );
    final date = activityDate == null
        ? 'Date to be confirmed'
        : '${activityDate.day} ${_month(activityDate.month)} ${activityDate.year}';
    final time = activityDate == null
        ? 'Time to be confirmed'
        : '${activityDate.hour.toString().padLeft(2, '0')}:${activityDate.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFF103C2A),
        foregroundColor: Colors.white,
        title: const Text('Activity details'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          SizedBox(
            height: 280,
            width: double.infinity,
            child: StoredImage(
              value: activity['image_path']?.toString(),
              fit: BoxFit.cover,
              fallback: Image.network(
                'https://images.unsplash.com/photo-1469474968028-56623f02e42e?auto=format&fit=crop&w=1400&q=90',
                fit: BoxFit.cover,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF17352A),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  style: const TextStyle(
                    color: Color(0xFF50645A),
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 24),
                _detailRow(Icons.calendar_month_rounded, date),
                _detailRow(Icons.schedule_rounded, time),
                _detailRow(Icons.location_on_rounded, location),
                _detailRow(
                  Icons.groups_rounded,
                  '$_participantCount people joined',
                ),
                if (activity['club_name'] != null)
                  _detailRow(
                    Icons.forest_rounded,
                    activity['club_name'].toString(),
                  ),
                if (activity['creator_name'] != null)
                  _detailRow(
                    Icons.person_rounded,
                    'Organized by ${activity['creator_name']}',
                  ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActivityParticipantsScreen(
                        activityId: widget.activityId,
                        activityTitle: title,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.groups_rounded),
                  label: const Text('People Joined'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _toggleParticipation,
                    icon: Icon(
                      _joined
                          ? Icons.check_rounded
                          : Icons.volunteer_activism_rounded,
                    ),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : (_joined ? 'Leave activity' : 'Join activity'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _month(int month) => const [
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
  ][month - 1];

  Widget _detailRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF00897B)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
