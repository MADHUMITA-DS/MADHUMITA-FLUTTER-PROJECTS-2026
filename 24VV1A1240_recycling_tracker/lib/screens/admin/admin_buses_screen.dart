import 'package:flutter/material.dart';

import '../../models/recycling_bus.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/bus_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Admin screen: the recycling bus fleet. The admin can add a bus,
/// edit its details and change its status - all changes stay in memory.
class AdminBusesScreen extends StatelessWidget {
  const AdminBusesScreen({super.key});

  Future<void> _addBus(BuildContext context) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => const BusFormDialog(),
    );
    if (added == true && context.mounted) {
      AppSnack.success(context, 'Bus added successfully.');
    }
  }

  Future<void> _editBus(BuildContext context, RecyclingBus bus) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => BusFormDialog(bus: bus),
    );
    if (saved == true && context.mounted) {
      AppSnack.success(context, 'Bus updated successfully.');
    }
  }

  Future<void> _changeStatus(BuildContext context, RecyclingBus bus) async {
    final status = await showDialog<BusStatus>(
      context: context,
      builder: (_) => BusStatusDialog(bus: bus),
    );
    if (status != null && context.mounted) {
      AppScope.read(context).updateBus(bus.id, status: status);
      AppSnack.success(context, 'Bus ${bus.busNumber} is now ${status.label}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final buses = data.buses;
    final available = buses
        .where((b) => b.status != BusStatus.maintenance)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Recycling Buses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addBus(context),
        icon: const Icon(Icons.add_road),
        label: const Text('Add Bus'),
      ),
      body: SafeArea(
        child: PageLayout(
          children: [
            const SectionHeader(
              title: 'Fleet',
              subtitle: 'Collection vehicles of the city',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Buses',
                  value: '${buses.length}',
                  icon: Icons.local_shipping_outlined,
                  color: AppTheme.primaryGreen,
                ),
                DashboardStatCard(
                  title: 'On Duty',
                  value: '$available',
                  icon: Icons.check_circle_outline,
                  color: AppTheme.infoBlue,
                ),
                DashboardStatCard(
                  title: 'In Maintenance',
                  value:
                      '${buses.where((b) => b.status == BusStatus.maintenance).length}',
                  icon: Icons.build_circle_outlined,
                  color: AppTheme.dangerRed,
                ),
                DashboardStatCard(
                  title: 'Total Capacity',
                  value:
                      '${buses.fold<double>(0, (sum, b) => sum + b.capacityKg).toStringAsFixed(0)} kg',
                  subtitle: 'Fleet wide',
                  icon: Icons.scale_outlined,
                  color: AppTheme.warningOrange,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'All buses'),
            const SizedBox(height: 12),
            if (buses.isEmpty)
              const Card(
                child: EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No buses',
                  message: 'Add a recycling bus using the button below.',
                ),
              )
            else
              StaggeredList(
                children: [
                  for (final bus in buses)
                    BusCard(
                      bus: bus,
                      actions: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _editBus(context, bus),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text('Edit'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _changeStatus(context, bus),
                              icon: const Icon(Icons.swap_horiz, size: 18),
                              label: const Text('Status'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                foregroundColor: bus.status.color,
                                side: BorderSide(color: bus.status.color),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

/// Adds a new bus or edits an existing one.
class BusFormDialog extends StatefulWidget {
  /// Null when a new bus should be created.
  final RecyclingBus? bus;

  const BusFormDialog({super.key, this.bus});

  @override
  State<BusFormDialog> createState() => _BusFormDialogState();
}

class _BusFormDialogState extends State<BusFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numberController;
  late final TextEditingController _driverController;
  late final TextEditingController _capacityController;

  String? _area;
  BusStatus _status = BusStatus.available;

  @override
  void initState() {
    super.initState();
    final bus = widget.bus;
    _numberController = TextEditingController(text: bus?.busNumber ?? '');
    _driverController = TextEditingController(text: bus?.driverName ?? '');
    _capacityController = TextEditingController(
      text: bus == null ? '' : bus.capacityKg.toStringAsFixed(0),
    );
    _area = bus?.area;
    _status = bus?.status ?? BusStatus.available;
  }

  @override
  void dispose() {
    _numberController.dispose();
    _driverController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_area == null) {
      AppSnack.error(context, 'Please select an area.');
      return;
    }

    final data = AppScope.read(context);
    final capacity = double.parse(_capacityController.text.trim());

    if (widget.bus == null) {
      data.addBus(
        busNumber: _numberController.text,
        driverName: _driverController.text,
        area: _area!,
        capacityKg: capacity,
        status: _status,
      );
    } else {
      data.updateBus(
        widget.bus!.id,
        busNumber: _numberController.text,
        driverName: _driverController.text,
        area: _area,
        capacityKg: capacity,
        status: _status,
      );
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final areaNames = AppScope.watch(context).areaNames;
    final isEditing = widget.bus != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      title: Text(isEditing ? 'Edit Bus' : 'Add Bus'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _numberController,
                  decoration: const InputDecoration(
                    labelText: 'Bus number',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Please enter the bus number'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _driverController,
                  decoration: const InputDecoration(
                    labelText: 'Driver name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Please enter the driver name'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _area,
                  decoration: const InputDecoration(
                    labelText: 'Assigned area',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  items: [
                    for (final name in areaNames)
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: (value) => setState(() => _area = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _capacityController,
                  decoration: const InputDecoration(
                    labelText: 'Capacity (kg)',
                    prefixIcon: Icon(Icons.scale_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final capacity = double.tryParse((value ?? '').trim());
                    if (capacity == null || capacity <= 0) {
                      return 'Please enter a valid capacity';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<BusStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'Current status',
                    prefixIcon: Icon(Icons.swap_horiz),
                  ),
                  items: [
                    for (final status in BusStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _status = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        SizedBox(
          width: 130,
          child: PrimaryButton(
            label: isEditing ? 'Save' : 'Add Bus',
            icon: Icons.check,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}

/// Simple dialog that changes the status of a bus.
class BusStatusDialog extends StatelessWidget {
  final RecyclingBus bus;

  const BusStatusDialog({super.key, required this.bus});

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      title: Text('Status of ${bus.busNumber}'),
      children: [
        for (final status in BusStatus.values)
          ListTile(
            leading: Icon(status.icon, color: status.color),
            title: Text(
              status.label,
              style: TextStyle(
                fontWeight: status == bus.status
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: status == bus.status ? status.color : AppTheme.textDark,
              ),
            ),
            trailing: status == bus.status
                ? Icon(Icons.check, color: status.color)
                : null,
            onTap: () => Navigator.of(context).pop(status),
          ),
      ],
    );
  }
}
