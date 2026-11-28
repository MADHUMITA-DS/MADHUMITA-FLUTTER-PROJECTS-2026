import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'club_details_screen.dart';

class ClubsScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const ClubsScreen({super.key, required this.userId, required this.userName});

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  List<Map<String, dynamic>> clubs = [];
  bool loading = true;
  String searchText = '';

  final searchController = TextEditingController();

  static const Color darkGreen = Color(0xFF073A2B);
  static const Color brightGreen = Color(0xFF36D399);

  @override
  void initState() {
    super.initState();
    loadClubs();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadClubs() async {
    try {
      final db = await DatabaseHelper.instance.database;

      final result = await db.rawQuery('''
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

      if (!mounted) return;

      setState(() {
        clubs = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not load clubs: $e')));
    }
  }

  List<Map<String, dynamic>> get filteredClubs {
    final query = searchText.trim().toLowerCase();

    if (query.isEmpty) return clubs;

    return clubs.where((club) {
      final name = (club['name'] ?? '').toString().toLowerCase();
      final category = (club['category'] ?? '').toString().toLowerCase();
      final description = (club['description'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          category.contains(query) ||
          description.contains(query);
    }).toList();
  }

  // Open the full details page for the selected club.
  Future<void> openClubDetails(Map<String, dynamic> club) async {
    final clubId = int.tryParse(club['id'].toString());

    if (clubId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open this club. Invalid club ID.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ClubDetailsScreen(
          clubId: clubId,
          userId: widget.userId,
          userName: widget.userName,
        ),
      ),
    );

    // Refresh member counts when the user returns from club details.
    if (mounted) {
      await loadClubs();
    }
  }

  Future<void> createClub() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final categoryController = TextEditingController(
      text: 'Nature Conservation',
    );

    final formKey = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create an eco club'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Club name',
                      prefixIcon: Icon(Icons.groups_rounded),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a club name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.eco_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'About the club',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a description'
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Create club'),
          ),
        ],
      ),
    );

    if (created == true) {
      try {
        final db = await DatabaseHelper.instance.database;
        final now = DateTime.now().toIso8601String();

        await db.transaction((txn) async {
          final clubId = await txn.insert('clubs', {
            'name': nameController.text.trim(),
            'description': descriptionController.text.trim(),
            'category': categoryController.text.trim(),
            'founder_id': widget.userId,
            'created_at': now,
          });

          // The creator automatically becomes the first member.
          await txn.insert('club_members', {
            'club_id': clubId,
            'user_id': widget.userId,
            'joined_at': now,
          });
        });

        await loadClubs();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Club created successfully!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Could not create club: $e')));
        }
      }
    }

    nameController.dispose();
    descriptionController.dispose();
    categoryController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleClubs = filteredClubs;

    return Scaffold(
      backgroundColor: darkGreen,
      appBar: AppBar(
        title: const Text('Clubs & Communities'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'lib/assets/images/explore_community.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(color: darkGreen),
          ),
          Container(color: const Color(0xD9072119)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Find your eco community',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Discover people working together to protect nature.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(() => searchText = value);
                        },
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search clubs or categories...',
                          hintStyle: const TextStyle(color: Colors.white70),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: brightGreen,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: loading
                      ? const Center(
                          child: CircularProgressIndicator(color: brightGreen),
                        )
                      : visibleClubs.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              clubs.isEmpty
                                  ? 'No clubs yet. Create the first eco club!'
                                  : 'No clubs match your search.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadClubs,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
                            itemCount: visibleClubs.length,
                            itemBuilder: (context, index) {
                              final club = visibleClubs[index];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xE6103025),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 48,
                                            height: 48,
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(
                                                colors: [
                                                  brightGreen,
                                                  Color(0xFF80CBC4),
                                                ],
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.forest_rounded,
                                              color: darkGreen,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              (club['name'] ?? 'Eco club')
                                                  .toString(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        (club['description'] ?? '').toString(),
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 14,
                                        runSpacing: 8,
                                        children: [
                                          _detail(
                                            Icons.category_rounded,
                                            (club['category'] ?? 'Community')
                                                .toString(),
                                          ),
                                          _detail(
                                            Icons.people_alt_rounded,
                                            '${club['member_count'] ?? 0} members',
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Founded by ${club['founder_name'] ?? 'Eco community member'}',
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: OutlinedButton.icon(
                                          onPressed: () =>
                                              openClubDetails(club),
                                          icon: const Icon(
                                            Icons.open_in_new_rounded,
                                          ),
                                          label: const Text('View club'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: brightGreen,
                                            side: const BorderSide(
                                              color: brightGreen,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: createClub,
        backgroundColor: brightGreen,
        foregroundColor: darkGreen,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create club'),
      ),
    );
  }

  Widget _detail(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: brightGreen),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
