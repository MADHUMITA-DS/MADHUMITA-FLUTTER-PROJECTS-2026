import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/item_provider.dart';
import '../../models/item.dart';
import '../../utils/constants.dart';
import '../../widgets/status_badge.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});

  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final itemProvider = context.watch<ItemProvider>();
    final userId = auth.user?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final myLost = itemProvider.getMyLostPosts(userId);
    final myFound = itemProvider.getMyFoundPosts(userId);
    final myRecovered = itemProvider.getMyRecoveredPosts(userId);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.myPosts),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: isDark ? Colors.white54 : AppColors.textSecondary,
          tabs: [
            Tab(text: 'Lost (${myLost.length})'),
            Tab(text: 'Found (${myFound.length})'),
            Tab(text: 'Recovered (${myRecovered.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPostList(myLost, itemProvider, isDark, 'lost'),
          _buildPostList(myFound, itemProvider, isDark, 'found'),
          _buildPostList(myRecovered, itemProvider, isDark, 'recovered'),
        ],
      ),
    );
  }

  Widget _buildPostList(List<Item> items, ItemProvider provider, bool isDark, String type) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              type == 'lost' ? Icons.search_off : Icons.inventory_2,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              AppStrings.noPosts,
              style: TextStyle(
                fontSize: 18,
                color: isDark ? Colors.white54 : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: _resolveImage(context, item),
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                StatusBadge(status: item.status),
                const SizedBox(height: 4),
                Text(
                  item.location,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'view',
                  child: ListTile(
                    leading: Icon(Icons.visibility_outlined),
                    title: Text('View Details'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                if (!item.status.isRecovered)
                  const PopupMenuItem(
                    value: 'recovered',
                    child: ListTile(
                      leading: Icon(Icons.check_circle_outline, color: AppColors.success),
                      title: Text('Mark Recovered'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: AppColors.error),
                    title: Text('Delete'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
              onSelected: (value) {
                switch (value) {
                  case 'view':
                    Navigator.pushNamed(context, '/item-details', arguments: item.id);
                    break;
                  case 'recovered':
                    _confirmRecover(context, provider, item.id);
                    break;
                  case 'delete':
                    _confirmDelete(context, provider, item.id);
                    break;
                }
              },
            ),
          ),
        );
      },
    );
  }

  Widget _resolveImage(BuildContext context, Item item) {
    final bytes = context.read<ItemProvider>().getImageBytes(item.imagePath);
    final fallbackIcon = Icon(
      item.type == ItemType.lost ? Icons.search_off : Icons.inventory_2,
      color: Colors.grey,
    );
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
      );
    }
    if (item.imagePath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          item.imagePath!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallbackIcon,
        ),
      );
    }
    return fallbackIcon;
  }

  void _confirmRecover(BuildContext context, ItemProvider provider, String itemId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Recovered?'),
        content: const Text('Are you sure this item has been recovered?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              provider.markAsRecovered(itemId);
              Navigator.pop(context);
            },
            child: const Text('Yes'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, ItemProvider provider, String itemId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              provider.deleteItem(itemId);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
