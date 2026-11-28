
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class ClubDetailsScreen extends StatefulWidget {
  final int clubId;
  final int userId;
  final String userName;

  const ClubDetailsScreen({
    super.key,
    required this.clubId,
    required this.userId,
    required this.userName,
  });

  @override
  State<ClubDetailsScreen> createState() => _ClubDetailsScreenState();
}

class _ClubDetailsScreenState extends State<ClubDetailsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Map<String, dynamic>? _club;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _activities = [];
  List<Map<String, dynamic>> _requests = [];

  String? _requestStatus;
  bool _isMember = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClubDetails();
  }

  Future<void> _loadClubDetails() async {
    setState(() => _isLoading = true);

    try {
      final db = await _dbHelper.database;

      final clubResult = await db.rawQuery(
        '''
        SELECT
          c.*,
          u.name AS founder_name,
          (SELECT COUNT(*)
           FROM club_members m
           WHERE m.club_id = c.id) AS member_count
        FROM clubs c
        LEFT JOIN users u ON u.id = c.founder_id
        WHERE c.id = ?
        ''',
        [widget.clubId],
      );

      if (clubResult.isEmpty) {
        if (mounted) {
          setState(() {
            _club = null;
            _isLoading = false;
          });
        }
        return;
      }

      final club = clubResult.first;
      final founderId = int.tryParse(
        club['founder_id'].toString(),
      );

      final memberResult = await db.rawQuery(
        '''
        SELECT u.id, u.name, u.email, u.profile_image
        FROM club_members cm
        JOIN users u ON u.id = cm.user_id
        WHERE cm.club_id = ?
        ORDER BY u.name
        ''',
        [widget.clubId],
      );

      final activityResult = await db.rawQuery(
        '''
        SELECT a.*, u.name AS creator_name
        FROM activities a
        LEFT JOIN users u ON u.id = a.created_by
        WHERE a.club_id = ?
        ORDER BY a.activity_date ASC
        ''',
        [widget.clubId],
      );

      final membershipResult = await db.query(
        'club_members',
        where: 'club_id = ? AND user_id = ?',
        whereArgs: [widget.clubId, widget.userId],
        limit: 1,
      );

      final requestResult = await db.query(
        'join_requests',
        where: 'club_id = ? AND user_id = ?',
        whereArgs: [widget.clubId, widget.userId],
        orderBy: 'requested_at DESC',
        limit: 1,
      );

      List<Map<String, dynamic>> requests = [];

      if (founderId == widget.userId) {
        requests = await db.rawQuery(
          '''
          SELECT
            jr.id AS request_id,
            jr.status,
            jr.requested_at,
            u.id AS user_id,
            u.name AS user_name,
            u.email AS user_email
          FROM join_requests jr
          JOIN users u ON u.id = jr.user_id
          WHERE jr.club_id = ? AND jr.status = 'pending'
          ORDER BY jr.requested_at ASC
          ''',
          [widget.clubId],
        );
      }

      if (!mounted) return;

      setState(() {
        _club = club;
        _members = memberResult;
        _activities = activityResult;
        _isMember = membershipResult.isNotEmpty;
        _requestStatus = requestResult.isNotEmpty
            ? requestResult.first['status']?.toString()
            : null;
        _requests = requests;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load club details: $e')),
      );
    }
  }

  Future<void> _requestToJoin() async {
    try {
      final db = await _dbHelper.database;

      final existing = await db.query(
        'join_requests',
        where: 'club_id = ? AND user_id = ?',
        whereArgs: [widget.clubId, widget.userId],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        await db.update(
          'join_requests',
          {
            'status': 'pending',
            'requested_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      } else {
        await db.insert('join_requests', {
          'club_id': widget.clubId,
          'user_id': widget.userId,
          'status': 'pending',
          'requested_at': DateTime.now().toIso8601String(),
        });
      }

      await _loadClubDetails();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join request sent to the club founder.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send request: $e')),
      );
    }
  }

  Future<void> _handleRequest(
    Map<String, dynamic> request,
    bool accept,
  ) async {
    try {
      final db = await _dbHelper.database;

      await db.transaction((txn) async {
        final requestId = request['request_id'];
        final requestedUserId = request['user_id'];

        if (accept) {
          final existingMember = await txn.query(
            'club_members',
            where: 'club_id = ? AND user_id = ?',
            whereArgs: [widget.clubId, requestedUserId],
            limit: 1,
          );

          if (existingMember.isEmpty) {
            await txn.insert('club_members', {
              'club_id': widget.clubId,
              'user_id': requestedUserId,
              'joined_at': DateTime.now().toIso8601String(),
            });
          }
        }

        await txn.update(
          'join_requests',
          {'status': accept ? 'accepted' : 'rejected'},
          where: 'id = ?',
          whereArgs: [requestId],
        );
      });

      await _loadClubDetails();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept ? 'Member approved.' : 'Join request rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update request: $e')),
      );
    }
  }

  bool get _isFounder {
    if (_club == null) return false;

    return int.tryParse(_club!['founder_id'].toString()) ==
        widget.userId;
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    IconData? icon,
  }) {
    return Card(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: const Color(0xFF087F6A)),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF174A3A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildJoinButton() {
    if (_isFounder || _isMember) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified, color: Colors.green),
            const SizedBox(width: 8),
            Text(
              _isFounder ? 'You are the club founder' : 'You are a member',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    if (_requestStatus == 'pending') {
      return const SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: null,
          child: Text('Join Request Pending'),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _requestToJoin,
        icon: const Icon(Icons.group_add),
        label: Text(
          _requestStatus == 'rejected'
              ? 'Send Request Again'
              : 'Request to Join',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF087F6A),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildMembers() {
    if (_members.isEmpty) {
      return const Text('No members found.');
    }

    return Column(
      children: _members.map((member) {
        final name = member['name']?.toString() ?? 'Unknown member';
        final isFounder =
            member['id'].toString() == _club!['founder_id'].toString();

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFD9EFE5),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Color(0xFF174A3A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(name),
          subtitle: Text(isFounder ? 'Founder' : 'Club member'),
          trailing: isFounder
              ? const Icon(Icons.workspace_premium, color: Colors.amber)
              : null,
        );
      }).toList(),
    );
  }

  Widget _buildActivities() {
    if (_activities.isEmpty) {
      return const Text(
        'No activities have been added to this club yet.',
      );
    }

    return Column(
      children: _activities.map((activity) {
        final title =
            activity['title']?.toString() ?? 'Untitled activity';
        final description =
            activity['description']?.toString() ?? '';
        final date =
            activity['activity_date']?.toString() ?? 'Date not set';
        final location =
            activity['location_name']?.toString() ?? '';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F7F3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(description),
              ],
              const SizedBox(height: 8),
              Text(
                'Date: $date',
                style: const TextStyle(color: Colors.black54),
              ),
              if (location.isNotEmpty)
                Text(
                  'Location: $location',
                  style: const TextStyle(color: Colors.black54),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildJoinRequests() {
    if (_requests.isEmpty) {
      return const Text('There are no pending join requests.');
    }

    return Column(
      children: _requests.map((request) {
        final name =
            request['user_name']?.toString() ?? 'Unknown user';

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(
            child: Icon(Icons.person_outline),
          ),
          title: Text(name),
          subtitle: Text(
            request['user_email']?.toString() ?? '',
          ),
          trailing: Wrap(
            spacing: 4,
            children: [
              IconButton(
                tooltip: 'Accept',
                onPressed: () => _handleRequest(request, true),
                icon: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
              ),
              IconButton(
                tooltip: 'Reject',
                onPressed: () => _handleRequest(request, false),
                icon: const Icon(
                  Icons.cancel,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Club Details'),
        backgroundColor: Colors.black.withValues(alpha: 0.35),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'lib/assets/images/explore_community.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(color: const Color(0xFF174A3A));
            },
          ),
          Container(color: Colors.black.withValues(alpha: 0.58)),
          SafeArea(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  )
                : _club == null
                    ? const Center(
                        child: Text(
                          'Club not found.',
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadClubDetails,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            _sectionCard(
                              title: _club!['name']?.toString() ??
                                  'Club',
                              icon: Icons.eco,
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _club!['category']?.toString() ??
                                        'General',
                                    style: const TextStyle(
                                      color: Color(0xFF087F6A),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _club!['description']?.toString() ??
                                        'No description available.',
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.person,
                                        color: Color(0xFF087F6A),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Founder: ${_club!['founder_name'] ?? 'Unknown'}',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.groups,
                                        color: Color(0xFF087F6A),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_club!['member_count'] ?? 0} members',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  _buildJoinButton(),
                                ],
                              ),
                            ),
                            _sectionCard(
                              title: 'Club Members',
                              icon: Icons.groups_2,
                              child: _buildMembers(),
                            ),
                            _sectionCard(
                              title: 'Club Activities',
                              icon: Icons.event,
                              child: _buildActivities(),
                            ),
                            if (_isFounder)
                              _sectionCard(
                                title: 'Join Requests',
                                icon: Icons.person_add_alt_1,
                                child: _buildJoinRequests(),
                              ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

