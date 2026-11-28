import 'package:flutter/material.dart';
import '../../models/item.dart';
import '../../utils/constants.dart';

class FilterSheet extends StatefulWidget {
  final ItemType? currentType;
  final ItemStatus? currentStatus;
  final String? currentCategory;
  final String currentSort;
  final ValueChanged<Map<String, dynamic>> onApply;

  const FilterSheet({
    super.key,
    this.currentType,
    this.currentStatus,
    this.currentCategory,
    this.currentSort = 'newest',
    required this.onApply,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  ItemType? _selectedType;
  ItemStatus? _selectedStatus;
  String? _selectedCategory;
  late String _selectedSort;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.currentType;
    _selectedStatus = widget.currentStatus;
    _selectedCategory = widget.currentCategory;
    _selectedSort = widget.currentSort;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Filters',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Type',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChip('All', _selectedType == null, () {
                  setState(() => _selectedType = null);
                }),
                _buildChip('Lost', _selectedType == ItemType.lost, () {
                  setState(() => _selectedType = ItemType.lost);
                }),
                _buildChip('Found', _selectedType == ItemType.found, () {
                  setState(() => _selectedType = ItemType.found);
                }),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Status',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChip('All', _selectedStatus == null, () {
                  setState(() => _selectedStatus = null);
                }),
                _buildChip('Active', _selectedStatus == ItemStatus.lost || _selectedStatus == ItemStatus.found, () {
                  setState(() => _selectedStatus = null);
                }),
                _buildChip('Recovered', _selectedStatus == ItemStatus.recovered, () {
                  setState(() => _selectedStatus = ItemStatus.recovered);
                }),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Category',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildChip('All', _selectedCategory == null, () {
                  setState(() => _selectedCategory = null);
                }),
                ...['Mobile Phone', 'Wallet', 'Keys', 'ID Card', 'Bag', 'Laptop', 'Jewelry', 'Other']
                    .map((c) => _buildChip(c, _selectedCategory == c, () {
                          setState(() => _selectedCategory = c);
                        })),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Sort By',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChip('Newest', _selectedSort == 'newest', () {
                  setState(() => _selectedSort = 'newest');
                }),
                _buildChip('Oldest', _selectedSort == 'oldest', () {
                  setState(() => _selectedSort = 'oldest');
                }),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _selectedType = null;
                        _selectedStatus = null;
                        _selectedCategory = null;
                        _selectedSort = 'newest';
                      });
                    },
                    child: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onApply({
                        'type': _selectedType,
                        'status': _selectedStatus,
                        'category': _selectedCategory,
                        'sort': _selectedSort,
                      });
                      Navigator.pop(context);
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.darkSurface : Colors.grey[100]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey[300]!),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : AppColors.textPrimary),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
