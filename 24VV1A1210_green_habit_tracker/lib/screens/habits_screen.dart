import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/habit_repository.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/habit_card.dart';
import 'add_edit_habit_screen.dart';
import 'habit_detail_screen.dart';

/// Screen for managing all habits, filtering by category, searching, and creating habits
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final HabitRepository _habitRepo = HabitRepository();
  final UserRepository _userRepo = UserRepository();

  List<Habit> _habits = [];
  String _selectedCategory = 'all';
  String _searchQuery = '';
  bool _isLoading = true;
  String? _userId;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHabits() async {
    final userId = await _userRepo.getActiveUserId();
    if (userId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    _userId = userId;
    final habits = await _habitRepo.getHabitsForUser(userId);
    if (mounted) {
      setState(() {
        _habits = habits;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleHabit(Habit habit) async {
    if (_userId == null) return;
    await _habitRepo.toggleCompletion(
      habitId: habit.id,
      userId: _userId!,
      date: DateTime.now(),
    );
    _loadHabits();
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Habit?'),
        content: Text('Are you sure you want to delete "${habit.name}" and its completion history?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _habitRepo.deleteHabit(habit.id);
      _loadHabits();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Habit deleted')),
      );
    }
  }

  List<Habit> get _filteredHabits {
    return _habits.where((h) {
      final matchesCat = _selectedCategory == 'all' || h.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesSearch = _searchQuery.isEmpty ||
          h.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          h.description.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredHabits;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Habit Garden',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22),
        ),
        actions: [
          IconButton(
            tooltip: 'Add Habit',
            icon: const Icon(Icons.add_circle_outline, color: AppColors.forestEmerald, size: 26),
            onPressed: () async {
              if (_userId != null) {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => AddEditHabitScreen(userId: _userId!)),
                );
                if (created == true) _loadHabits();
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.forestEmerald))
          : Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search habits...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),

                // Category Filter Chips
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _categoryChip('all', 'All Habits', '🌟'),
                      ...HabitCategories.all.map((c) => _categoryChip(c.id, c.name, c.emoji)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Habits List or Empty State
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyStateWidget(
                          title: _searchQuery.isNotEmpty
                              ? 'No Matching Habits'
                              : 'No Habits In This Category',
                          description: _searchQuery.isNotEmpty
                              ? 'Try searching with a different keyword or create a new habit.'
                              : 'Plant a new habit in this category to begin tracking impact.',
                          buttonText: 'Add New Habit',
                          onAction: () async {
                            if (_userId != null) {
                              final created = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddEditHabitScreen(
                                    userId: _userId!,
                                    initialCategory: _selectedCategory == 'all' ? 'lifestyle' : _selectedCategory,
                                  ),
                                ),
                              );
                              if (created == true) _loadHabits();
                            }
                          },
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80, top: 4),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final habit = filtered[i];
                            return HabitCard(
                              habit: habit,
                              onToggle: () => _toggleHabit(habit),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => HabitDetailPage(habit: habit)),
                                );
                                _loadHabits();
                              },
                              onEdit: () async {
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddEditHabitScreen(userId: habit.userId, habitToEdit: habit),
                                  ),
                                );
                                if (updated == true) _loadHabits();
                              },
                              onDelete: () => _deleteHabit(habit),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.forestEmerald,
        foregroundColor: Colors.white,
        elevation: 3,
        onPressed: () async {
          if (_userId != null) {
            final created = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => AddEditHabitScreen(userId: _userId!)),
            );
            if (created == true) _loadHabits();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Habit', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _categoryChip(String id, String label, String emoji) {
    final isSelected = _selectedCategory == id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        avatar: Text(emoji, style: const TextStyle(fontSize: 14)),
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected
              ? Colors.white
              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
        ),
        backgroundColor: isDark ? const Color(0xFF19251E) : const Color(0xFFEFF5F0),
        selectedColor: AppColors.forestEmerald,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? AppColors.forestEmerald : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        onSelected: (_) => setState(() => _selectedCategory = id),
      ),
    );
  }
}
