import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/app_search_bar.dart';

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppNumbers.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'Find Parking',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Search across all parking locations near you.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            // Search bar
            AppSearchBar(
              hint: 'Search parking location...',
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.parkingList),
            ),
            const SizedBox(height: 32),
            Text(
              'Smart filters',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            // Quick filter shortcuts
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _FilterShortcut(
                  icon: Icons.near_me_outlined,
                  label: 'Nearest',
                  onTap: () => _openParkingList(context, 'nearest'),
                ),
                _FilterShortcut(
                  icon: Icons.currency_rupee,
                  label: 'Cheapest',
                  onTap: () => _openParkingList(context, 'cheapest'),
                ),
                _FilterShortcut(
                  icon: Icons.star_outline_rounded,
                  label: 'Highest Rated',
                  onTap: () => _openParkingList(context, 'highestRated'),
                ),
                _FilterShortcut(
                  icon: Icons.check_circle_outline,
                  label: 'Most Available',
                  onTap: () => _openParkingList(context, 'mostAvailable'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openParkingList(BuildContext context, String sortBy) {
    context.read<ParkingProvider>().setSortBy(sortBy);
    Navigator.of(context).pushNamed(AppRoutes.parkingList);
  }
}

class _FilterShortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FilterShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
      child: Container(
        width: (MediaQuery.of(context).size.width - 52) / 2,
        padding: const EdgeInsets.symmetric(
          horizontal: AppNumbers.paddingMedium,
          vertical: AppNumbers.paddingMedium,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}