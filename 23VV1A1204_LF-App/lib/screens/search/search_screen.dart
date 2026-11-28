import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/item_provider.dart';
import '../../providers/search_provider.dart';
import '../../models/item.dart';
import '../../utils/constants.dart';
import '../../widgets/item_card.dart';
import '../../widgets/search_bar.dart';
import '../../widgets/filter_sheet.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet() {
    final searchProvider = context.read<SearchProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => FilterSheet(
        currentType: searchProvider.filterType,
        currentStatus: searchProvider.filterStatus,
        currentCategory: searchProvider.filterCategory,
        currentSort: searchProvider.sortBy,
        onApply: (filters) {
          searchProvider.setTypeFilter(filters['type']);
          searchProvider.setStatusFilter(filters['status']);
          searchProvider.setCategoryFilter(filters['category']);
          searchProvider.setSortBy(filters['sort']);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemProvider = context.watch<ItemProvider>();
    final searchProvider = context.watch<SearchProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    List<Item> results;
    if (searchProvider.query.isNotEmpty) {
      results = itemProvider.searchItems(searchProvider.query);
    } else {
      results = itemProvider.items;
    }

    if (searchProvider.filterType != null) {
      results = results.where((i) => i.type == searchProvider.filterType).toList();
    }
    if (searchProvider.filterStatus != null) {
      results = results.where((i) => i.status == searchProvider.filterStatus).toList();
    }
    if (searchProvider.filterCategory != null) {
      results = results.where((i) => i.category == searchProvider.filterCategory).toList();
    }

    if (searchProvider.sortBy == 'oldest') {
      results.sort((a, b) => a.postedAt.compareTo(b.postedAt));
    } else {
      results.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SearchBarWidget(
                hintText: AppStrings.searchHint,
                autofocus: false,
                controller: _searchController,
                onChanged: (value) => searchProvider.setQuery(value),
                onFilterTap: _showFilterSheet,
              ),
            ),
            if (searchProvider.hasActiveFilters)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    if (searchProvider.filterType != null)
                      _buildFilterChip(
                        searchProvider.filterType == ItemType.lost ? 'Lost' : 'Found',
                        () => searchProvider.setTypeFilter(null),
                      ),
                    if (searchProvider.filterCategory != null)
                      _buildFilterChip(
                        searchProvider.filterCategory!,
                        () => searchProvider.setCategoryFilter(null),
                      ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        searchProvider.clearFilters();
                        _searchController.clear();
                      },
                      child: const Text(
                        'Clear all',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Text(
                    '${results.length} results',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white54 : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            AppStrings.noResults,
                            style: TextStyle(
                              fontSize: 18,
                              color: isDark ? Colors.white54 : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ItemCard(
                            item: results[index],
                            isSaved: itemProvider.isSaved(results[index].id),
                            onSave: () => itemProvider.toggleSave(results[index].id),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/item-details',
                              arguments: results[index].id,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Chip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        deleteIcon: const Icon(Icons.close, size: 16),
        onDeleted: onRemove,
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        labelStyle: const TextStyle(color: AppColors.primary),
      ),
    );
  }
}
