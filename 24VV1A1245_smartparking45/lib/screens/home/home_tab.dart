import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/routes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/parking_provider.dart';
import '../../services/ai_service.dart';
import '../../services/parking_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/parking_card.dart';
import '../../widgets/quick_action_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_tile.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String? _aiRecommendation;

  @override
  void initState() {
    super.initState();
    _loadRecommendation();
  }

  Future<void> _loadRecommendation() async {
    final service = AIService(
      engine: LocalAiEngine(parkingService: context.read<ParkingService>()),
    );
    final recommendation = await service.getRecommendation();
    if (!mounted) return;
    setState(() => _aiRecommendation = recommendation);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final parkingProvider = context.watch<ParkingProvider>();
    final user = authProvider.user;
    final name = user != null ? user.name.split(' ').first : 'there';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppNumbers.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            // Greeting + AI shortcut
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, $name! 👋',
                          style: Theme.of(
                            context,
                          ).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Where would you like to park today?',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // AI assistant shortcut
                  GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.aiAssistant),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(
                          AppNumbers.radiusMedium,
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: AppSearchBar(
                hint: 'Search parking location...',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRoutes.parkingList),
              ),
            ),
            const SizedBox(height: 24),

            // Quick actions
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  QuickActionButton(
                    icon: Icons.search,
                    label: 'Find Parking',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.parkingList),
                  ),
                  QuickActionButton(
                    icon: Icons.book_outlined,
                    label: 'My Bookings',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.bookingHistory),
                  ),
                  QuickActionButton(
                    icon: Icons.auto_awesome_rounded,
                    label: 'AI Assistant',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.aiAssistant),
                  ),
                  QuickActionButton(
                    icon: Icons.history,
                    label: 'History',
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.bookingHistory),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // AI recommendation
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: _AiRecommendationCard(
                recommendation: _aiRecommendation,
                onOpenAssistant: () => Navigator.of(
                  context,
                ).pushNamed(AppRoutes.aiAssistant),
              ),
            ),
            const SizedBox(height: 24),

            // Quick stats
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppNumbers.paddingMedium,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.local_parking,
                      value: '${parkingProvider.totalParkingSpots}',
                      label: 'Total Spots',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      icon: Icons.check_circle_outline,
                      value: '${parkingProvider.totalAvailableSlots}',
                      label: 'Available Now',
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Nearby parking header
            SectionHeader(
              title: AppStrings.nearbyParking,
              actionLabel: AppStrings.viewAll,
              onAction: () =>
                  Navigator.of(context).pushNamed(AppRoutes.parkingList),
            ),
            const SizedBox(height: 4),

            // Nearby parking list (nearest 3)
            if (parkingProvider.isLoading)
              const Padding(
                padding: EdgeInsets.all(AppNumbers.paddingLarge),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (parkingProvider.allLocations.isEmpty)
              const Padding(
                padding: EdgeInsets.all(AppNumbers.paddingLarge),
                child: Text(
                  'No parking locations available.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ...parkingProvider.nearbyLocations.take(3).map(
                (location) => ParkingCard(
                  location: location,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.parkingDetail,
                    arguments: location.id,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AiRecommendationCard extends StatelessWidget {
  final String? recommendation;
  final VoidCallback onOpenAssistant;

  const _AiRecommendationCard({
    required this.recommendation,
    required this.onOpenAssistant,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppNumbers.paddingMedium),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppNumbers.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'AI Recommended',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onOpenAssistant,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Ask AI'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            recommendation ??
                'Analyzing the best parking spot for you right now...',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          if (recommendation == null) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(
              color: Colors.white,
              backgroundColor: Colors.white24,
            ),
          ],
        ],
      ),
    );
  }
}
