import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'activities_screen.dart';
import 'clubs_screen.dart';
import 'discovery_screen.dart';
import 'profile_screen.dart';

enum EcoModule { people, clubs, challenges, issues, posts, messages, profile }

class ModuleScreen extends StatefulWidget {
  final EcoModule module;
  final int userId;
  final String userName;

  const ModuleScreen({
    super.key,
    required this.module,
    required this.userId,
    required this.userName,
  });

  @override
  State<ModuleScreen> createState() => _ModuleScreenState();
}

class _ModuleScreenState extends State<ModuleScreen> {
  static const images = <EcoModule, String>{
    EcoModule.people: 'lib/assets/images/connect_people.png',
    EcoModule.clubs: 'lib/assets/images/explore_community.png',
    EcoModule.challenges: 'lib/assets/images/protect_nature.png',
    EcoModule.issues: 'lib/assets/images/environmental_issue.png',
    EcoModule.posts: 'lib/assets/images/community_connect.png',
    EcoModule.messages: 'lib/assets/images/shared_impact.png',
    EcoModule.profile: 'lib/assets/images/explore_impact.png',
  };

  List<Map<String, dynamic>> items = [];
  bool loading = true;

  String get title => switch (widget.module) {
    EcoModule.people => 'People & Connections',
    EcoModule.clubs => 'Clubs & Communities',
    EcoModule.challenges => 'Eco Challenges',
    EcoModule.issues => 'Environmental Issues',
    EcoModule.posts => 'Community Feed',
    EcoModule.messages => 'Messages',
    EcoModule.profile => 'My Profile & Impact',
  };

  String get subtitle => switch (widget.module) {
    EcoModule.people =>
      'Meet local people turning care for nature into action.',
    EcoModule.clubs => 'Find your people, your place, and your next mission.',
    EcoModule.challenges =>
      'Small daily choices become visible community impact.',
    EcoModule.issues =>
      'See what needs attention and help move it toward resolution.',
    EcoModule.posts =>
      'Share field notes, wins, photos, and ideas with your community.',
    EcoModule.messages => 'Keep your environmental teams moving together.',
    EcoModule.profile =>
      'Your environmental journey, connections, and measurable impact.',
  };

  IconData get icon => switch (widget.module) {
    EcoModule.people => Icons.groups_rounded,
    EcoModule.clubs => Icons.forest_rounded,
    EcoModule.challenges => Icons.emoji_events_rounded,
    EcoModule.issues => Icons.report_problem_rounded,
    EcoModule.posts => Icons.dynamic_feed_rounded,
    EcoModule.messages => Icons.forum_rounded,
    EcoModule.profile => Icons.person_rounded,
  };

  bool get canCreate =>
      widget.module == EcoModule.issues || widget.module == EcoModule.posts;

  @override
  void initState() {
    super.initState();

    // The dedicated ClubsScreen loads its own club data.
    if (widget.module != EcoModule.clubs) {
      loadItems();
    }
  }

  Future<void> loadItems() async {
    try {
      final db = await DatabaseHelper.instance.database;

      late final List<Map<String, dynamic>> result;

      switch (widget.module) {
        case EcoModule.people:
          result = await db.query(
            'users',
            where: 'id != ?',
            whereArgs: [widget.userId],
            orderBy: 'created_at DESC',
          );

        case EcoModule.clubs:
          result = await db.rawQuery('''
            SELECT
              c.*,
              u.name AS founder_name,
              (
                SELECT COUNT(*)
                FROM club_members m
                WHERE m.club_id = c.id
              ) AS member_count
            FROM clubs c
            LEFT JOIN users u ON u.id = c.founder_id
            ORDER BY c.created_at DESC
            ''');

        case EcoModule.challenges:
          result = await db.rawQuery('''
            SELECT
              c.*,
              (
                SELECT COUNT(*)
                FROM challenge_participants p
                WHERE p.challenge_id = c.id
              ) AS participant_count
            FROM challenges c
            ORDER BY c.end_date ASC
            ''');

        case EcoModule.issues:
          result = await db.rawQuery('''
            SELECT
              i.*,
              cat.name AS category_name,
              u.name AS reporter_name
            FROM issues i
            LEFT JOIN issue_categories cat
              ON cat.id = i.category_id
            LEFT JOIN users u
              ON u.id = i.user_id
            ORDER BY i.created_at DESC
            ''');

        case EcoModule.posts:
          result = await db.rawQuery('''
            SELECT
              p.*,
              u.name AS author_name,
              c.name AS club_name,
              (
                SELECT COUNT(*)
                FROM comments cm
                WHERE cm.post_id = p.id
              ) AS comment_count
            FROM posts p
            LEFT JOIN users u ON u.id = p.user_id
            LEFT JOIN clubs c ON c.id = p.club_id
            ORDER BY p.created_at DESC
            ''');

        case EcoModule.messages:
          result = await db.rawQuery(
            '''
            SELECT
              u.id,
              u.name,
              u.bio,
              (
                SELECT message
                FROM messages m
                WHERE
                  (m.sender_id = u.id AND m.receiver_id = ?)
                  OR
                  (m.sender_id = ? AND m.receiver_id = u.id)
                ORDER BY m.sent_at DESC
                LIMIT 1
              ) AS latest_message
            FROM users u
            WHERE u.id != ?
            ORDER BY u.name
            ''',
            [widget.userId, widget.userId, widget.userId],
          );

        case EcoModule.profile:
          result = [await profileSummary(db)];
      }

      if (!mounted) return;

      setState(() {
        items = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not load information: $e')));
    }
  }

  Future<Map<String, dynamic>> profileSummary(dynamic db) async {
    final user = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [widget.userId],
      limit: 1,
    );

    final activities = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM activity_participants
      WHERE user_id = ?
      ''',
      [widget.userId],
    );

    final clubs = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM club_members
      WHERE user_id = ?
      ''',
      [widget.userId],
    );

    final connections = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM connections
      WHERE status = ?
        AND (sender_id = ? OR receiver_id = ?)
      ''',
      ['accepted', widget.userId, widget.userId],
    );

    final result = user.isEmpty
        ? <String, dynamic>{'name': widget.userName}
        : Map<String, dynamic>.from(user.first);

    result['activity_total'] = activities.first['total'] ?? 0;
    result['club_total'] = clubs.first['total'] ?? 0;
    result['connection_total'] = connections.first['total'] ?? 0;

    return result;
  }

  Future<void> openItem(Map<String, dynamic> item) async {
    if (widget.module == EcoModule.messages) {
      final otherId = int.tryParse(item['id'].toString());

      if (otherId == null) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            userId: widget.userId,
            otherUserId: otherId,
            otherUserName: item['name'].toString(),
          ),
        ),
      );

      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ModuleDetailScreen(
          module: widget.module,
          item: item,
          userId: widget.userId,
        ),
      ),
    );

    loadItems();
  }

  Future<void> openForm() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ModuleFormScreen(module: widget.module, userId: widget.userId),
      ),
    );

    if (changed == true) {
      loadItems();
    }
  }

  int get navigationIndex => switch (widget.module) {
    EcoModule.people => 2,
    EcoModule.clubs => 3,
    EcoModule.challenges => 4,
    EcoModule.profile => 5,
    _ => 0,
  };

  void navigateFromBar(int index) {
    if (index == navigationIndex) return;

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

  Widget bottomNavigation() => NavigationBar(
    backgroundColor: const Color(0xFF062016),
    indicatorColor: const Color(0xFF2E7D32),
    selectedIndex: navigationIndex,
    onDestinationSelected: navigateFromBar,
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
    // Use the dedicated Clubs page and retain the existing navigation bar.
    if (widget.module == EcoModule.clubs) {
      return Scaffold(
        backgroundColor: const Color(0xFF071E17),
        body: ClubsScreen(userId: widget.userId, userName: widget.userName),
        bottomNavigationBar: bottomNavigation(),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(images[widget.module]!, fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withValues(alpha: 0.58)),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  pinned: true,
                  title: Text(title),
                  actions: [
                    if (canCreate)
                      IconButton(
                        onPressed: openForm,
                        tooltip: 'Create',
                        icon: const Icon(Icons.add_circle_outline_rounded),
                      ),
                  ],
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                    child: heroCard(),
                  ),
                ),
                if (loading)
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                else if (items.isEmpty)
                  SliverFillRemaining(child: emptyState())
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, index) => itemCard(items[index]),
                        childCount: items.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: openForm,
              backgroundColor: const Color(0xFF25D28A),
              foregroundColor: const Color(0xFF062218),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                widget.module == EcoModule.issues ? 'Report issue' : 'New post',
              ),
            )
          : null,
      bottomNavigationBar: bottomNavigation(),
    );
  }

  Widget heroCard() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        colors: [Color(0xCC074B35), Color(0xCC0E8172)],
      ),
      border: Border.all(color: Colors.white24),
    ),
    child: Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFFB5F36A), Color(0xFF20D2A0)],
            ),
          ),
          child: Icon(icon, color: const Color(0xFF073A2B), size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.45,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget itemCard(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => openItem(item),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF1DD6A0), Color(0xFF7FDE4B)],
                    ),
                  ),
                  child: Icon(icon, color: const Color(0xFF062218), size: 27),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemTitle(item),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        itemBody(item),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        itemMeta(item),
                        style: const TextStyle(
                          color: Color(0xFFB8F8C1),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String itemTitle(Map<String, dynamic> item) => switch (widget.module) {
    EcoModule.people ||
    EcoModule.messages => item['name']?.toString() ?? 'Community member',
    EcoModule.clubs => item['name']?.toString() ?? 'Eco club',
    EcoModule.challenges => item['title']?.toString() ?? 'Eco challenge',
    EcoModule.issues => item['title']?.toString() ?? 'Environmental issue',
    EcoModule.posts => item['author_name']?.toString() ?? 'Community post',
    EcoModule.profile => item['name']?.toString() ?? widget.userName,
  };

  String itemBody(Map<String, dynamic> item) => switch (widget.module) {
    EcoModule.people =>
      item['bio']?.toString().isNotEmpty == true
          ? item['bio'].toString()
          : 'Environmental community member',
    EcoModule.messages =>
      item['latest_message']?.toString() ?? 'Start a new conversation',
    EcoModule.clubs =>
      item['description']?.toString() ??
          'A community for local environmental action.',
    EcoModule.challenges =>
      item['description']?.toString() ??
          'A practical challenge for a healthier planet.',
    EcoModule.issues =>
      item['description']?.toString() ??
          'Community-reported environmental concern.',
    EcoModule.posts =>
      item['content']?.toString() ?? 'Shared from the EcoNexa community.',
    EcoModule.profile =>
      item['bio']?.toString().isNotEmpty == true
          ? item['bio'].toString()
          : 'Build your environmental identity.',
  };

  String itemMeta(Map<String, dynamic> item) => switch (widget.module) {
    EcoModule.people => 'Tap to connect',
    EcoModule.messages => 'Tap to open chat',
    EcoModule.clubs => '${item['member_count'] ?? 0} members',
    EcoModule.challenges => '${item['participant_count'] ?? 0} participants',
    EcoModule.issues =>
      '${item['category_name'] ?? 'Issue'} • '
          '${item['status'] ?? 'reported'}',
    EcoModule.posts => '${item['comment_count'] ?? 0} comments',
    EcoModule.profile =>
      '${item['activity_total'] ?? 0} activities • '
          '${item['club_total'] ?? 0} clubs',
  };

  Widget emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFFB5F36A), size: 64),
          const SizedBox(height: 14),
          const Text(
            'Nothing here yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            canCreate
                ? 'Use the create action to start this part of your community.'
                : 'New activity will appear here as your community grows.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.45),
          ),
        ],
      ),
    ),
  );
}

class ModuleDetailScreen extends StatelessWidget {
  final EcoModule module;
  final Map<String, dynamic> item;
  final int userId;

  const ModuleDetailScreen({
    super.key,
    required this.module,
    required this.item,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final title =
        item['title']?.toString() ??
        item['name']?.toString() ??
        'EcoNexa detail';

    final body =
        item['description']?.toString() ??
        item['content']?.toString() ??
        item['bio']?.toString() ??
        'A meaningful part of the Smart EcoNexa community.';

    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            body,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 24),
          if (module == EcoModule.people)
            FilledButton.icon(
              onPressed: () => connect(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Connect'),
            ),
          if (module == EcoModule.challenges)
            FilledButton.icon(
              onPressed: () => joinChallenge(context),
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Join challenge'),
            ),
        ],
      ),
    );
  }

  Future<void> connect(BuildContext context) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert('connections', {
      'sender_id': userId,
      'receiver_id': int.tryParse(item['id'].toString()),
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Connection request sent.')));
    }
  }

  Future<void> joinChallenge(BuildContext context) async {
    final db = await DatabaseHelper.instance.database;

    await db.insert('challenge_participants', {
      'challenge_id': int.tryParse(item['id'].toString()),
      'user_id': userId,
      'joined_at': DateTime.now().toIso8601String(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Challenge joined.')));
    }
  }
}

class ModuleFormScreen extends StatefulWidget {
  final EcoModule module;
  final int userId;

  const ModuleFormScreen({
    super.key,
    required this.module,
    required this.userId,
  });

  @override
  State<ModuleFormScreen> createState() => _ModuleFormScreenState();
}

class _ModuleFormScreenState extends State<ModuleFormScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final categoryController = TextEditingController(text: 'Community');

  bool saving = false;

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete the required fields.')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final db = await DatabaseHelper.instance.database;
      final now = DateTime.now().toIso8601String();

      if (widget.module == EcoModule.posts) {
        await db.insert('posts', {
          'user_id': widget.userId,
          'content': descriptionController.text.trim(),
          'created_at': now,
        });
      } else if (widget.module == EcoModule.issues) {
        final categories = await db.query(
          'issue_categories',
          where: 'name = ?',
          whereArgs: [categoryController.text.trim()],
          limit: 1,
        );

        final allCategories = await db.query('issue_categories', limit: 1);

        if (categories.isEmpty && allCategories.isEmpty) {
          throw Exception('No issue categories are available.');
        }

        final categoryId = categories.isNotEmpty
            ? categories.first['id']
            : allCategories.first['id'];

        await db.insert('issues', {
          'user_id': widget.userId,
          'category_id': categoryId,
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
          'latitude': 0.0,
          'longitude': 0.0,
          'location_name': 'Community report',
          'created_at': now,
        });
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => saving = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF071E17),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: Text(
        widget.module == EcoModule.issues
            ? 'Report environmental issue'
            : 'Create community post',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        field(
          titleController,
          widget.module == EcoModule.issues ? 'Issue title' : 'Title',
          Icons.title_rounded,
        ),
        const SizedBox(height: 14),
        if (widget.module == EcoModule.issues) ...[
          field(categoryController, 'Category', Icons.sell_rounded),
          const SizedBox(height: 14),
        ],
        field(
          descriptionController,
          'Description',
          Icons.notes_rounded,
          lines: 6,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: saving ? null : save,
            icon: const Icon(Icons.publish_rounded),
            label: Text(saving ? 'Saving...' : 'Publish'),
          ),
        ),
      ],
    ),
  );

  Widget field(
    TextEditingController controller,
    String label,
    IconData icon, {
    int lines = 1,
  }) => TextField(
    controller: controller,
    maxLines: lines,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      prefixIcon: Icon(icon, color: const Color(0xFFB5F36A)),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class ChatScreen extends StatefulWidget {
  final int userId;
  final int otherUserId;
  final String otherUserName;

  const ChatScreen({
    super.key,
    required this.userId,
    required this.otherUserId,
    required this.otherUserName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final controller = TextEditingController();
  List<Map<String, dynamic>> messages = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final db = await DatabaseHelper.instance.database;

    final rows = await db.rawQuery(
      '''
      SELECT *
      FROM messages
      WHERE
        (sender_id = ? AND receiver_id = ?)
        OR
        (sender_id = ? AND receiver_id = ?)
      ORDER BY sent_at
      ''',
      [widget.userId, widget.otherUserId, widget.otherUserId, widget.userId],
    );

    if (mounted) {
      setState(() => messages = rows);
    }
  }

  Future<void> send() async {
    if (controller.text.trim().isEmpty) return;

    final db = await DatabaseHelper.instance.database;

    await db.insert('messages', {
      'sender_id': widget.userId,
      'receiver_id': widget.otherUserId,
      'message': controller.text.trim(),
      'sent_at': DateTime.now().toIso8601String(),
    });

    controller.clear();
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071E17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(widget.otherUserName),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: messages.map((message) {
                final mine =
                    message['sender_id'].toString() == widget.userId.toString();

                return Align(
                  alignment: mine
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: mine ? const Color(0xFF1AAE7A) : Colors.white12,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message['message'].toString(),
                      style: const TextStyle(color: Colors.white),
                    ),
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
                        hintText: 'Write a message',
                        hintStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: send,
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
