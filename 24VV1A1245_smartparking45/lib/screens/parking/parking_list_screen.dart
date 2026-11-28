import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/parking_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/parking_card.dart';
import '../../app/routes.dart';

class ParkingListScreen extends StatefulWidget {
  const ParkingListScreen({super.key});

  @override
  State<ParkingListScreen> createState() => _ParkingListScreenState();
}

class _ParkingListScreenState extends State<ParkingListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parkingProvider = context.watch<ParkingProvider>();
    final locations = parkingProvider.locations;

    return Scaffold(
      appBar: AppBar(title: const Text('Find Parking')),
      body: Column(
        children: [
          // Search field
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppNumbers.paddingMedium,
              AppNumbers.paddingSmall,
              AppNumbers.paddingMedium,
              AppNumbers.paddingSmall,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: parkingProvider.setQuery,
              decoration: const InputDecoration(
                hintText: 'Search by name, type or location...',
                prefixIcon: Icon(Icons.search),
                suffixIcon: null,
              ),
            ),
          ),

          // Sort chips + open-only
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              children: [
                _FilterChip(
                  label: 'Nearest',
                  icon: Icons.near_me_outlined,
                  selected: parkingProvider.sortBy == 'nearest',
                  onTap: () => parkingProvider.setSortBy('nearest'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Cheapest',
                  icon: Icons.currency_rupee,
                  selected: parkingProvider.sortBy == 'cheapest',
                  onTap: () => parkingProvider.setSortBy('cheapest'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Highest Rated',
                  icon: Icons.star_outline_rounded,
                  selected: parkingProvider.sortBy == 'highestRated',
                  onTap: () => parkingProvider.setSortBy('highestRated'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Most Available',
                  icon: Icons.check_circle_outline,
                  selected: parkingProvider.sortBy == 'mostAvailable',
                  onTap: () => parkingProvider.setSortBy('mostAvailable'),
                ),
              ],
            ),
          ),

          // Open-only toggle
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppNumbers.paddingMedium,
              vertical: 4,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Show open only',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const Spacer(),
                Switch(
                  value: parkingProvider.showOpenOnly,
                  onChanged: (_) => parkingProvider.toggleOpenOnly(),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Results count
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppNumbers.paddingMedium,
              vertical: AppNumbers.paddingSmall,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${locations.length} ${locations.length == 1 ? 'parking' : 'parkings'} found',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ),

          // List
          Expanded(
            child: parkingProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : locations.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No parking found',
                        subtitle:
                            'Try a different search or change your filters.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        itemCount: locations.length,
                        itemBuilder: (context, index) {
                          final location = locations[index];
                          return ParkingCard(
                            location: location,
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.parkingDetail,
                              arguments: location.id,
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : AppColors.primary,
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.divider,
        ),
      ),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}