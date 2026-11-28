import 'package:flutter/material.dart';

import '../../models/pickup_request.dart';
import '../../models/recycling_bus.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/pickup_request_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Admin screen: every pickup request of every user with the actions
/// Assign, Mark Picked Up, Mark Completed and Cancel.
class AdminPickupRequestsScreen extends StatefulWidget {
  const AdminPickupRequestsScreen({super.key});

  @override
  State<AdminPickupRequestsScreen> createState() =>
      _AdminPickupRequestsScreenState();
}

class _AdminPickupRequestsScreenState extends State<AdminPickupRequestsScreen> {
  PickupStatus? _filter;

  Future<void> _assignBus(PickupRequest request) async {
    final buses = AppScope.read(context).buses;
    if (buses.isEmpty) {
      AppSnack.error(context, 'Add a recycling bus before assigning.');
      return;
    }

    final busNumber = await showDialog<String>(
      context: context,
      builder: (_) => AssignBusDialog(request: request, buses: buses),
    );
    if (busNumber == null || !mounted) return;

    AppScope.read(context).updateRequestStatus(
      request.id,
      PickupStatus.assigned,
      busNumber: busNumber,
    );
    AppSnack.success(context, 'Request ${request.id} assigned to $busNumber.');
  }

  Future<void> _updateStatus(PickupRequest request, PickupStatus status) async {
    AppScope.read(context).updateRequestStatus(request.id, status);
    AppSnack.success(
      context,
      'Request ${request.id} marked as ${status.label.toLowerCase()}.',
    );
  }

  Future<void> _cancelRequest(PickupRequest request) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Cancel request',
      message:
          'Cancel request ${request.id} of ${request.userName}? This cannot be '
          'undone.',
      confirmLabel: 'Cancel request',
    );
    if (!confirmed || !mounted) return;
    await _updateStatus(request, PickupStatus.cancelled);
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final all = data.pickupRequests;
    final requests = _filter == null
        ? all
        : all.where((r) => r.status == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Pickup Requests')),
      body: SafeArea(
        child: PageLayout(
          children: [
            const SectionHeader(
              title: 'Requests',
              subtitle: 'Assign buses and update the collection status',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Requests',
                  value: '${all.length}',
                  icon: Icons.list_alt_outlined,
                  color: AppTheme.infoBlue,
                ),
                DashboardStatCard(
                  title: 'Pending',
                  value: '${data.pendingRequestCount}',
                  icon: Icons.hourglass_top_outlined,
                  color: AppTheme.warningOrange,
                ),
                DashboardStatCard(
                  title: 'Completed',
                  value: '${data.completedPickupCount}',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.primaryGreen,
                ),
                DashboardStatCard(
                  title: 'Cancelled',
                  value:
                      '${all.where((r) => r.status == PickupStatus.cancelled).length}',
                  icon: Icons.cancel_outlined,
                  color: AppTheme.dangerRed,
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chip(null, 'All', all.length),
                  for (final status in PickupStatus.values)
                    _chip(
                      status,
                      status.label,
                      all.where((r) => r.status == status).length,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (requests.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'No requests found',
                  message: 'There is no pickup request with this status.',
                ),
              )
            else
              StaggeredList(
                children: [
                  for (final request in requests)
                    PickupRequestCard(
                      request: request,
                      showUser: true,
                      actions: _RequestActions(
                        request: request,
                        onView: () => _showDetails(context, request),
                        onAssign: () => _assignBus(request),
                        onPickedUp: () =>
                            _updateStatus(request, PickupStatus.pickedUp),
                        onComplete: () =>
                            _updateStatus(request, PickupStatus.completed),
                        onCancel: () => _cancelRequest(request),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _chip(PickupStatus? status, String label, int count) {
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

  void _showDetails(BuildContext context, PickupRequest request) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Request ${request.id}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Requested by ${request.userName}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textGrey,
                    ),
                  ),
                  const SizedBox(height: 14),
                  PickupRequestCard(request: request, showUser: true),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The action buttons of one request card.
class _RequestActions extends StatelessWidget {
  final PickupRequest request;
  final VoidCallback onView;
  final VoidCallback onAssign;
  final VoidCallback onPickedUp;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  const _RequestActions({
    required this.request,
    required this.onView,
    required this.onAssign,
    required this.onPickedUp,
    required this.onComplete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isClosed =
        request.status == PickupStatus.completed ||
        request.status == PickupStatus.cancelled;

    if (isClosed) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton.icon(
            onPressed: onView,
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: const Text('View'),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: [
        TextButton.icon(
          onPressed: onView,
          icon: const Icon(Icons.visibility_outlined, size: 18),
          label: const Text('View'),
        ),
        if (request.status == PickupStatus.pending)
          SmallActionButton(
            label: 'Assign',
            icon: Icons.local_shipping_outlined,
            onPressed: onAssign,
          ),
        if (request.status == PickupStatus.assigned)
          SmallActionButton(
            label: 'Picked Up',
            icon: Icons.inventory_2_outlined,
            onPressed: onPickedUp,
            color: const Color(0xFF7E57C2),
          ),
        if (request.status != PickupStatus.pickedUp)
          SmallActionButton(
            label: 'Complete',
            icon: Icons.check,
            onPressed: onComplete,
          ),
        TextButton.icon(
          onPressed: onCancel,
          icon: const Icon(Icons.close, size: 18, color: AppTheme.dangerRed),
          label: const Text(
            'Cancel',
            style: TextStyle(color: AppTheme.dangerRed),
          ),
        ),
      ],
    );
  }
}

/// Dialog used to assign a recycling bus to a request.
class AssignBusDialog extends StatelessWidget {
  final PickupRequest request;
  final List<RecyclingBus> buses;

  const AssignBusDialog({
    super.key,
    required this.request,
    required this.buses,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      title: const Text('Assign a bus'),
      contentPadding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
      content: SizedBox(
        width: double.maxFinite,
        // Bounded + scrollable so the last bus is always reachable,
        // even on a short screen.
        height: (buses.length * 64.0).clamp(64.0, 280.0),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                '${request.id} - ${request.area}',
                style: const TextStyle(fontSize: 13, color: AppTheme.textGrey),
              ),
            ),
            for (final bus in buses)
              ListTile(
                leading: Icon(bus.status.icon, color: bus.status.color),
                title: Text('Bus ${bus.busNumber}'),
                subtitle: Text('${bus.driverName} - ${bus.area}'),
                trailing: Text(
                  bus.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: bus.status.color,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(bus.busNumber),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
