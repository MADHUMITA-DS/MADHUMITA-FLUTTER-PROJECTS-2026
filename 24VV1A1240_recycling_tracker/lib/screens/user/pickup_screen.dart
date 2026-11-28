import 'package:flutter/material.dart';

import '../../models/pickup_request.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/pickup_request_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import 'pickup_request_screen.dart';

/// "Pickup" tab - shows every pickup request of the user together with its
/// progress (Pending -> Assigned -> Picked Up -> Completed).
class PickupScreen extends StatefulWidget {
  const PickupScreen({super.key});

  @override
  State<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends State<PickupScreen> {
  PickupStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final user = data.activeUser;
    final allRequests = data.requestsForUser(user.id);
    final requests = _filter == null
        ? allRequests
        : allRequests.where((r) => r.status == _filter).toList();

    final openCount = allRequests.where((r) => r.isOpen).length;
    final completedCount = allRequests
        .where((r) => r.status == PickupStatus.completed)
        .length;

    return SafeArea(
      child: PageLayout(
        children: [
          _SummaryCard(
            total: allRequests.length,
            open: openCount,
            completed: completedCount,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Request Pickup',
            icon: Icons.add_task,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PickupRequestScreen()),
            ),
          ),
          const SizedBox(height: 18),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(null, 'All', allRequests.length),
                _filterChip(
                  PickupStatus.pending,
                  'Pending',
                  allRequests
                      .where((r) => r.status == PickupStatus.pending)
                      .length,
                ),
                _filterChip(
                  PickupStatus.assigned,
                  'Assigned',
                  allRequests
                      .where((r) => r.status == PickupStatus.assigned)
                      .length,
                ),
                _filterChip(
                  PickupStatus.completed,
                  'Completed',
                  completedCount,
                ),
                _filterChip(
                  PickupStatus.cancelled,
                  'Cancelled',
                  allRequests
                      .where((r) => r.status == PickupStatus.cancelled)
                      .length,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (requests.isEmpty)
            const Card(
              child: EmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'No pickup requests',
                message:
                    'You have no requests with this status. Request a pickup '
                    'to schedule a collection.',
              ),
            )
          else
            StaggeredList(
              children: [
                for (final request in requests)
                  PickupRequestCard(request: request),
              ],
            ),
        ],
      ),
    );
  }

  Widget _filterChip(PickupStatus? status, String label, int count) {
    final isSelected = _filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text('$label ($count)'),
        selected: isSelected,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppTheme.primaryGreen,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.borderGrey,
        ),
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int total;
  final int open;
  final int completed;

  const _SummaryCard({
    required this.total,
    required this.open,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.blue, AppTheme.green, AppTheme.violet],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.blue.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Track your pickups',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Follow every request from Pending to Completed.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _item('Total', '$total'),
              _item('In progress', '$open'),
              _item('Completed', '$completed'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _item(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          CountUpText(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}
