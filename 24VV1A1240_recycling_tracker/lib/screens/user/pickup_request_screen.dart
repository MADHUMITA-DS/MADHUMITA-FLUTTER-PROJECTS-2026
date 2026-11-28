import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/custom_text_field.dart';

/// Form used to create a new pickup request.
/// The request is kept in memory with the status "Pending".
class PickupRequestScreen extends StatefulWidget {
  const PickupRequestScreen({super.key});

  @override
  State<PickupRequestScreen> createState() => _PickupRequestScreenState();
}

class _PickupRequestScreenState extends State<PickupRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _addressController = TextEditingController();
  final _instructionsController = TextEditingController();

  WasteCategory _category = WasteCategory.plastic;
  String? _area;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = AppScope.read(context).activeUser;
    _area = user.area;
    _addressController.text = user.address;
  }

  @override
  void dispose() {
    _weightController.dispose();
    _addressController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Preferred pickup date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Preferred pickup time',
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_area == null) {
      _showError('Please select your area.');
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    final request = AppScope.read(context).addPickupRequest(
      category: _category,
      weightKg: double.parse(_weightController.text.trim()),
      address: _addressController.text,
      area: _area!,
      pickupDate: _date,
      pickupTime: _time.format(context),
      instructions: _instructionsController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    await _showSuccessDialog(request.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.dangerRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showSuccessDialog(String requestId) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        icon: const Icon(
          Icons.check_circle,
          color: AppTheme.primaryGreen,
          size: 56,
        ),
        title: const Text('Pickup request submitted successfully.'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Request ID: $requestId',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Status: Pending - our team will assign a recycling bus soon.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppTheme.textGrey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final areaNames = AppScope.watch(context).areaNames;

    return Scaffold(
      appBar: AppBar(title: const Text('Request Pickup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Pickup details',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<WasteCategory>(
                      initialValue: _category,
                      decoration: const InputDecoration(
                        labelText: 'Waste category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: [
                        for (final category in WasteCategory.values)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _category = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _weightController,
                      labelText: 'Approximate weight (kg)',
                      prefixIcon: Icons.scale_outlined,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final weight = double.tryParse((value ?? '').trim());
                        if (weight == null) return 'Please enter the weight';
                        if (weight <= 0) return 'Weight must be greater than 0';
                        if (weight > 500) {
                          return 'Weight cannot be more than 500 kg';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _area,
                      decoration: const InputDecoration(
                        labelText: 'Area',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: [
                        for (final name in areaNames)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: (value) => setState(() => _area = value),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _addressController,
                      labelText: 'House address',
                      prefixIcon: Icons.home_outlined,
                      maxLines: 2,
                      minLines: 1,
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Please enter your address'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            label: 'Pickup date',
                            value: Format.date(_date),
                            icon: Icons.event_outlined,
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PickerTile(
                            label: 'Pickup time',
                            value: _time.format(context),
                            icon: Icons.schedule_outlined,
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _instructionsController,
                      labelText: 'Additional instructions',
                      prefixIcon: Icons.sticky_note_2_outlined,
                      maxLines: 3,
                      minLines: 2,
                      hintText: 'Example: call before entering the gate',
                    ),
                    const SizedBox(height: 22),
                    PrimaryButton(
                      label: 'Request Pickup',
                      icon: Icons.local_shipping_outlined,
                      isLoading: _isLoading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, color: AppTheme.textDark),
        ),
      ),
    );
  }
}
