import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../widgets/stored_image.dart';
import 'activities_screen.dart';
import 'discovery_screen.dart';
import 'module_screen.dart';
import 'profile_screen.dart';

class PeopleConnectionsScreen extends StatefulWidget {
  final int userId;
  final String userName;
  const PeopleConnectionsScreen({
    super.key,
    required this.userId,
    required this.userName,
  });
  @override
  State<PeopleConnectionsScreen> createState() =>
      _PeopleConnectionsScreenState();
}

class _PeopleConnectionsScreenState extends State<PeopleConnectionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  List<Map<String, dynamic>> discover = [];
  List<Map<String, dynamic>> incoming = [];
  List<Map<String, dynamic>> outgoing = [];
  List<Map<String, dynamic>> connected = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final people = await db.rawQuery(
      '''SELECT u.*, c.status AS connection_status FROM users u LEFT JOIN connections c ON ((c.sender_id = ? AND c.receiver_id = u.id) OR (c.receiver_id = ? AND c.sender_id = u.id)) WHERE u.id != ? ORDER BY u.name''',
      [widget.userId, widget.userId, widget.userId],
    );
    final received = await db.rawQuery(
      '''SELECT c.id AS connection_id, c.created_at, u.* FROM connections c INNER JOIN users u ON u.id = c.sender_id WHERE c.receiver_id = ? AND c.status = 'pending' ORDER BY c.created_at DESC''',
      [widget.userId],
    );
    final sent = await db.rawQuery(
      '''SELECT c.id AS connection_id, c.created_at, c.status, u.* FROM connections c INNER JOIN users u ON u.id = c.receiver_id WHERE c.sender_id = ? ORDER BY c.created_at DESC''',
      [widget.userId],
    );
    final friends = await db.rawQuery(
      '''SELECT u.*, c.id AS connection_id FROM connections c INNER JOIN users u ON u.id = CASE WHEN c.sender_id = ? THEN c.receiver_id ELSE c.sender_id END WHERE (c.sender_id = ? OR c.receiver_id = ?) AND c.status = 'accepted' ORDER BY u.name''',
      [widget.userId, widget.userId, widget.userId],
    );
    if (!mounted) return;
    setState(() {
      discover = people;
      incoming = received;
      outgoing = sent;
      connected = friends;
      loading = false;
    });
  }

  Future<void> _sendRequest(int otherId) async {
    final db = await DatabaseHelper.instance.database;
    final existing = await db.query(
      'connections',
      where: '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      whereArgs: [widget.userId, otherId, otherId, widget.userId],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('connections', {
        'sender_id': widget.userId,
        'receiver_id': otherId,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    } else if (existing.first['status'] != 'accepted') {
      await db.update(
        'connections',
        {
          'sender_id': widget.userId,
          'receiver_id': otherId,
          'status': 'pending',
          'created_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
    _load();
  }

  Future<void> _respond(int id, String status) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'connections',
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
    _load();
  }

  Future<void> _disconnect(Map<String, dynamic> person) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'connections',
      where: 'id = ?',
      whereArgs: [person['connection_id']],
    );
    _load();
  }

  void _navigate(int index) {
    if (index == 2) return;
    if (index == 0) {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActivitiesScreen(
            userId: widget.userId,
            userName: widget.userName,
          ),
        ),
      );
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
    selectedIndex: 2,
    onDestinationSelected: _navigate,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('People & Connections'),
        bottom: TabBar(
          controller: tabs,
          isScrollable: true,
          indicatorColor: const Color(0xFFB5F36A),
          tabs: const [
            Tab(text: 'Discover'),
            Tab(text: 'Requests'),
            Tab(text: 'Connected'),
          ],
        ),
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
          if (loading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFB5F36A)),
            )
          else
            TabBarView(
              controller: tabs,
              children: [
                _list(discover, _discoverCard),
                _requests(),
                _connections(),
              ],
            ),
        ],
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _list(
    List<Map<String, dynamic>> data,
    Widget Function(Map<String, dynamic>) builder,
  ) {
    final children = data.isEmpty
        ? <Widget>[
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(
                child: Text(
                  'No people found yet.',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ]
        : data.map(builder).toList();
    return RefreshIndicator(
      color: const Color(0xFFB5F36A),
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(18), children: children),
    );
  }

  Widget _discoverCard(Map<String, dynamic> person) {
    final status = person['connection_status']?.toString();
    return _personCard(
      person,
      trailing: status == 'accepted'
          ? const Chip(label: Text('Connected'))
          : status == 'pending'
          ? const Chip(label: Text('Request sent'))
          : FilledButton.icon(
              onPressed: () => _sendRequest(int.parse(person['id'].toString())),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: const Text('Connect'),
            ),
    );
  }

  Widget _requests() => _list(
    incoming,
    (person) => _personCard(
      person,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _respond(
              int.parse(person['connection_id'].toString()),
              'accepted',
            ),
            color: const Color(0xFFB5F36A),
            icon: const Icon(Icons.check_circle_rounded),
          ),
          IconButton(
            onPressed: () => _respond(
              int.parse(person['connection_id'].toString()),
              'rejected',
            ),
            color: Colors.redAccent,
            icon: const Icon(Icons.cancel_rounded),
          ),
        ],
      ),
    ),
  );
  Widget _connections() => _list(
    connected,
    (person) => _personCard(
      person,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  userId: widget.userId,
                  otherUserId: int.parse(person['id'].toString()),
                  otherUserName: person['name'].toString(),
                ),
              ),
            ),
            color: const Color(0xFFB5F36A),
            icon: const Icon(Icons.chat_bubble_rounded),
          ),
          IconButton(
            onPressed: () => _disconnect(person),
            color: Colors.orangeAccent,
            tooltip: 'Disconnect',
            icon: const Icon(Icons.person_remove_rounded),
          ),
        ],
      ),
    ),
  );

  Widget _personCard(Map<String, dynamic> person, {required Widget trailing}) =>
      Container(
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
                width: 58,
                height: 58,
                child: StoredImage(
                  value: person['profile_image']?.toString(),
                  fallback: const ColoredBox(
                    color: Color(0xFFB5F36A),
                    child: Icon(
                      Icons.person_rounded,
                      color: Color(0xFF062218),
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person['name']?.toString() ?? 'Community member',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    person['bio']?.toString().isNotEmpty == true
                        ? person['bio'].toString()
                        : 'Nature and community enthusiast',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      );
}

class GroupChatScreen extends StatefulWidget {
  final int userId;
  final int groupId;
  final String groupName;
  const GroupChatScreen({
    super.key,
    required this.userId,
    required this.groupId,
    required this.groupName,
  });
  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final controller = TextEditingController();
  List<Map<String, dynamic>> messages = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      'SELECT gm.*, u.name AS sender_name FROM group_messages gm INNER JOIN users u ON u.id = gm.sender_id WHERE gm.group_id = ? ORDER BY gm.sent_at',
      [widget.groupId],
    );
    if (mounted) setState(() => messages = rows);
  }

  Future<void> _send() async {
    if (controller.text.trim().isEmpty) return;
    final db = await DatabaseHelper.instance.database;
    await db.insert('group_messages', {
      'group_id': widget.groupId,
      'sender_id': widget.userId,
      'message': controller.text.trim(),
      'sent_at': DateTime.now().toIso8601String(),
    });
    controller.clear();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(widget.groupName),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: messages.map((message) {
                final mine = message['sender_id'] == widget.userId;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: mine ? const Color(0xFF1AAE7A) : Colors.white12,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${message['sender_name']}: ${message['message']}',
                    style: const TextStyle(color: Colors.white),
                  ),
                );
              }).toList(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Message group',
                        hintStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _send,
                    color: const Color(0xFFB5F36A),
                    icon: const Icon(Icons.send_rounded),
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
