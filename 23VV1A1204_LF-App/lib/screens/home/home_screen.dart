import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/search_provider.dart';
import '../../models/item.dart';
import '../../data/mock_data.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/item_card.dart';
import '../../widgets/category_card.dart';
import '../../widgets/bottom_navigation.dart';
import '../search/search_screen.dart';
import '../my_posts/my_posts_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _onNavItemTap(int index) {
    if (index == 2) {
      _showPostDialog();
    } else {
      setState(() => _currentIndex = index);
    }
  }

  void _showPostDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'What happened?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose an option below',
              style: TextStyle(
                color: isDark ? Colors.white54 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.lost.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.search_off, color: AppColors.lost),
              ),
              title: const Text('I Lost Something', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Report a lost item'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/post-lost');
              },
            ),
            Divider(color: isDark ? Colors.white10 : null),
            ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.found.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.inventory_2, color: AppColors.found),
              ),
              title: const Text('I Found Something', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Report a found item'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/post-found');
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeContent(),
      const SearchScreen(),
      const SizedBox.shrink(),
      const MyPostsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _currentIndex,
        onTap: _onNavItemTap,
      ),
    );
  }

  Widget _buildHomeContent() {
    final itemProvider = context.watch<ItemProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lostItems = itemProvider.activeLostItems.take(4).toList();
    final foundItems = itemProvider.activeFoundItems.take(4).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Helpers.getGreeting(),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppStrings.appTagline,
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? Colors.white54 : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildIconButton(
                        Icons.notifications_outlined,
                        () => Navigator.pushNamed(context, '/notifications'),
                        isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/search'),
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          Icon(Icons.search, color: isDark ? Colors.white54 : AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.searchHint,
                            style: TextStyle(
                              color: isDark ? Colors.white38 : AppColors.textSecondary,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickAction(
                          AppStrings.lostSomething,
                          Icons.search_off,
                          AppColors.lost,
                          () => Navigator.pushNamed(context, '/post-lost'),
                          isDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildQuickAction(
                          AppStrings.foundSomething,
                          Icons.inventory_2,
                          AppColors.found,
                          () => Navigator.pushNamed(context, '/post-found'),
                          isDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    AppStrings.categories,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: MockData.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final entry = MockData.categories.entries.elementAt(index);
                  return SizedBox(
                    width: 80,
                    child: CategoryCard(
                      name: entry.key,
                      emoji: entry.value,
                      onTap: () {
                        context.read<SearchProvider>().setCategoryFilter(entry.key);
                        Navigator.pushNamed(context, '/search');
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.recentLost,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/lost'),
                    child: const Text('See All'),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index >= lostItems.length) return null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ItemCard(
                      item: lostItems[index],
                      isSaved: itemProvider.isSaved(lostItems[index].id),
                      onSave: () => itemProvider.toggleSave(lostItems[index].id),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/item-details',
                        arguments: lostItems[index].id,
                      ),
                    ),
                  );
                },
                childCount: lostItems.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.recentFound,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/found'),
                    child: const Text('See All'),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index >= foundItems.length) return null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ItemCard(
                      item: foundItems[index],
                      isSaved: itemProvider.isSaved(foundItems[index].id),
                      onSave: () => itemProvider.toggleSave(foundItems[index].id),
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/item-details',
                        arguments: foundItems[index].id,
                      ),
                    ),
                  );
                },
                childCount: foundItems.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text(
                AppStrings.nearbyItems,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _nearbyItems(itemProvider).length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final entry = _nearbyItems(itemProvider)[index];
                  return _buildNearbyCard(entry.key, entry.value, isDark);
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                AppStrings.communityAlerts,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                children: _buildAlerts(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<MapEntry<Item, double>> _nearbyItems(ItemProvider provider) {
    const baseLat = 40.7128;
    const baseLng = -74.0060;
    final withDistance = provider.items
        .where((i) => i.latitude != null && i.longitude != null)
        .map((i) {
      final dLat = (i.latitude! - baseLat) * 111.0;
      final dLng = (i.longitude! - baseLng) * 111.0 * 0.71;
      final distSq = dLat * dLat + dLng * dLng;
      return MapEntry(i, distSq);
    }).toList();
    withDistance.sort((a, b) => a.value.compareTo(b.value));
    return withDistance.take(6).toList();
  }

  Widget _buildNearbyCard(Item item, double distanceSq, bool isDark) {
    final km = sqrt(distanceSq);
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/item-details', arguments: item.id),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? Colors.white10 : AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(
                  item.type == ItemType.lost ? Icons.search_off : Icons.inventory_2,
                  size: 16,
                  color: item.type == ItemType.lost ? AppColors.lost : AppColors.found,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.near_me,
                  size: 14,
                  color: isDark ? Colors.white54 : AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  Helpers.distanceAway(km),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.type == ItemType.lost ? 'Lost' : 'Found',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: item.type == ItemType.lost ? AppColors.lost : AppColors.found,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAlerts(bool isDark) {
    const alerts = [
      'Multiple items reported lost near University Campus today.',
      'Bus Stand area: 3 wallets found this week — check Found Items.',
      'Remember to meet in a safe public place when exchanging items.',
    ];
    return alerts.map((alert) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.campaign_outlined, color: Colors.amber, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                alert,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildIconButton(IconData icon, VoidCallback onTap, bool isDark) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: isDark ? Colors.white70 : AppColors.textPrimary),
      ),
    );
  }

  Widget _buildQuickAction(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isDark,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
