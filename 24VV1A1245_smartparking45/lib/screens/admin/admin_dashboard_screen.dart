import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/parking_location.dart';
import '../../providers/booking_provider.dart';
import '../../providers/parking_provider.dart';
import '../../services/parking_service.dart';
import '../../utils/constants.dart';
import '../../utils/formatters.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_tile.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final parkingProvider = context.watch<ParkingProvider>();
    final bookingProvider = context.watch<BookingProvider>();

    final totalSpots = parkingProvider.totalParkingSpots;
    final available = parkingProvider.totalAvailableSlots;
    final occupied = parkingProvider.totalOccupiedSlots;
    final activeBookings = bookingProvider.active.length;
    final revenue = bookingProvider.completed.fold<double>(
      0,
      (sum, b) => sum + b.totalAmount,
    );
    final bookingCount = bookingProvider.bookings.length;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.dashboard),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.insights_outlined), text: 'Overview'),
              Tab(icon: Icon(Icons.local_parking), text: 'Manage Parking'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(AppNumbers.paddingMedium),
              children: [
                // Stat grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.5,
                  children: [
                    StatTile(
                      icon: Icons.local_parking,
                      label: AppStrings.totalSlots,
                      value: '$totalSpots',
                      color: AppColors.primary,
                    ),
                    StatTile(
                      icon: Icons.lock_open_outlined,
                      label: AppStrings.availableSlots,
                      value: '$available',
                      color: AppColors.success,
                    ),
                    StatTile(
                      icon: Icons.directions_car_outlined,
                      label: AppStrings.occupied,
                      value: '$occupied',
                      color: AppColors.error,
                    ),
                    StatTile(
                      icon: Icons.event_available_outlined,
                      label: AppStrings.active,
                      value: '$activeBookings',
                      color: AppColors.warning,
                    ),
                    StatTile(
                      icon: Icons.receipt_long_outlined,
                      label: AppStrings.bookings,
                      value: '$bookingCount',
                      color: AppColors.accent,
                    ),
                    StatTile(
                      icon: Icons.payments_outlined,
                      label: 'Revenue',
                      value: Formatters.currency(revenue),
                      color: AppColors.success,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Recent bookings
                SectionHeader(title: 'Recent Bookings'),
                const SizedBox(height: 4),
                if (bookingProvider.bookings.isEmpty)
                  const EmptyState(
                    icon: Icons.book_outlined,
                    title: 'No bookings yet',
                  )
                else
                  ...bookingProvider.bookings.take(5).map((booking) {
                    final location = context
                        .read<ParkingService>()
                        .tryGet(booking.locationId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(
                          Icons.bookmark_outline,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        booking.id,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${location?.name ?? 'Parking'} · Slot ${booking.slotId.split('s').last}',
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: Text(
                        Formatters.currency(booking.totalAmount),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }),
              ],
            ),
            const _ManageParkingTab(),
          ],
        ),
      ),
    );
  }
}

class _ManageParkingTab extends StatelessWidget {
  const _ManageParkingTab();

  @override
  Widget build(BuildContext context) {
    final parkingService = context.watch<ParkingService>();
    final locations = parkingService.all;

    return Scaffold(
      body: locations.isEmpty
          ? const EmptyState(
              icon: Icons.local_parking,
              title: 'No parking locations',
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: locations.length,
              itemBuilder: (context, index) {
                final location = locations[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLight,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      location.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${location.availableSlots}/${location.totalSlots} free · '
                      '${Formatters.currency(location.pricePerHour)}/hr · '
                      '${location.rating.toStringAsFixed(1)}★',
                      style: const TextStyle(fontSize: 13),
                    ),
                    isThreeLine: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.primary,
                          ),
                          onPressed: () => _openForm(
                            context,
                            parkingService,
                            location: location,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.error,
                          ),
                          onPressed: () => _confirmDelete(
                            context,
                            parkingService,
                            location,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, parkingService),
        icon: const Icon(Icons.add),
        label: const Text('Add Parking'),
      ),
    );
  }

  void _openForm(
    BuildContext context,
    ParkingService service, {
    ParkingLocation? location,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppNumbers.radiusLarge),
        ),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: _LocationForm(
          service: service,
          location: location,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ParkingService service,
    ParkingLocation location,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete parking?',
      message: 'Delete "${location.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
    );
    if (confirmed) {
      service.deleteLocation(location.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Parking location deleted')),
        );
      }
    }
  }
}

class _LocationForm extends StatefulWidget {
  final ParkingService service;
  final ParkingLocation? location;

  const _LocationForm({required this.service, this.location});

  @override
  State<_LocationForm> createState() => _LocationFormState();
}

class _LocationFormState extends State<_LocationForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _distance;
  late final TextEditingController _price;
  late final TextEditingController _rating;

  bool get _isEdit => widget.location != null;

  @override
  void initState() {
    super.initState();
    final l = widget.location;
    _name = TextEditingController(text: l?.name ?? '');
    _address = TextEditingController(text: l?.address ?? '');
    _distance = TextEditingController(text: l?.distanceKm.toStringAsFixed(1) ?? '');
    _price = TextEditingController(text: l?.pricePerHour.toStringAsFixed(2) ?? '');
    _rating = TextEditingController(text: l?.rating.toStringAsFixed(1) ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _distance.dispose();
    _price.dispose();
    _rating.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppNumbers.paddingLarge),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? 'Edit Parking Location' : 'Add Parking Location',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppNumbers.paddingMedium),
            _Field(
              controller: _name,
              label: 'Name',
              icon: Icons.business_outlined,
            ),
            const SizedBox(height: 12),
            _Field(
              controller: _address,
              label: 'Address',
              icon: Icons.place_outlined,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Field(
                    controller: _distance,
                    label: 'Distance (km)',
                    icon: Icons.near_me_outlined,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Field(
                    controller: _price,
                    label: 'Price / hour',
                    icon: Icons.currency_rupee,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Field(
              controller: _rating,
              label: 'Rating (0.0 - 5.0)',
              icon: Icons.star_outline,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: AppNumbers.paddingLarge),
            ElevatedButton.icon(
              onPressed: _save,
              icon: Icon(_isEdit ? Icons.save_outlined : Icons.add),
              label: Text(_isEdit ? 'Save Changes' : 'Add Location'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final name = _name.text.trim();
    final address = _address.text.trim();
    final distance = double.tryParse(_distance.text) ?? 0;
    final price = double.tryParse(_price.text) ?? 0;
    final rating = (double.tryParse(_rating.text) ?? 0).clamp(0.0, 5.0);

    if (name.isEmpty || address.isEmpty || distance <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name, address, distance and price are required.'),
        ),
      );
      return;
    }

    if (_isEdit) {
      widget.service.updateLocation(
        id: widget.location!.id,
        name: name,
        address: address,
        distanceKm: distance,
        pricePerHour: price,
        rating: rating,
      );
    } else {
      widget.service.addLocation(
        name: name,
        address: address,
        distanceKm: distance,
        pricePerHour: price,
        rating: rating,
      );
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEdit ? 'Parking location updated' : 'Parking location added',
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;

  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      validator: (value) =>
          (value == null || value.trim().isEmpty) ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppNumbers.radiusSmall),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}
