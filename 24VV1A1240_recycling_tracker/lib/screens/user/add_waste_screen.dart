import 'package:flutter/material.dart';

import '../../models/waste_record.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/custom_text_field.dart';

/// "Add Waste" tab. The record is added to the in-memory list, the points are
/// increased immediately and the user is taken back to the dashboard.
class AddWasteScreen extends StatefulWidget {
  /// Called after a successful submit (the shell switches to the Home tab).
  final VoidCallback onSubmitted;

  const AddWasteScreen({super.key, required this.onSubmitted});

  @override
  State<AddWasteScreen> createState() => _AddWasteScreenState();
}

class _AddWasteScreenState extends State<AddWasteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _descriptionController = TextEditingController();

  WasteCategory _category = WasteCategory.plastic;
  DateTime _date = DateTime.now();
  String? _photoName;
  bool _isLoading = false;

  @override
  void dispose() {
    _weightController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  double get _weight => double.tryParse(_weightController.text.trim()) ?? 0;

  int get _pointsPreview =>
      WasteRecord.calculatePoints(_category, _weight.clamp(0, 100000));

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
      helpText: 'Select the date of the waste',
    );
    if (picked != null) setState(() => _date = picked);
  }

  /// Dummy image picker - no camera or gallery package is used, the user only
  /// picks which photo would be attached to the record.
  void _pickPhoto() {
    const samples = [
      ('waste_front.png', Icons.photo_camera_outlined, 'Front view'),
      ('waste_weight.png', Icons.scale_outlined, 'Weight photo'),
      ('waste_sorted.png', Icons.sort_by_alpha_outlined, 'Sorted waste'),
      ('waste_closeup.png', Icons.zoom_in_outlined, 'Close up'),
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Attach a photo (optional)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose a sample photo for this record.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textGrey),
                ),
                const SizedBox(height: 12),
                for (final sample in samples)
                  ListTile(
                    leading: Icon(sample.$2, color: AppTheme.primaryGreen),
                    title: Text(sample.$3),
                    subtitle: Text(sample.$1),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      setState(() => _photoName = sample.$1);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    final record = AppScope.read(context).addWasteRecord(
      category: _category,
      weightKg: _weight,
      description: _descriptionController.text,
      date: _date,
      photoName: _photoName,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    AppSnack.success(
      context,
      'Waste added! You earned ${record.pointsEarned} points.',
    );

    // Clear the form so the next entry starts empty.
    _formKey.currentState!.reset();
    _weightController.clear();
    _descriptionController.clear();
    setState(() {
      _category = WasteCategory.plastic;
      _photoName = null;
      _date = DateTime.now();
    });

    widget.onSubmitted();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.green.withValues(alpha: 0.15),
                        AppTheme.blue.withValues(alpha: 0.15),
                      ],
                    ),
                    border: Border.all(
                      color: AppTheme.green.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.green.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lightbulb_outline,
                            color: AppTheme.green,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Sort your waste before adding it. Cleaner waste '
                            'earns more points.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.primaryGreen.withValues(
                                alpha: 0.95,
                              ),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Waste details',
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
                    labelText: 'Waste Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final category in WasteCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Row(
                          children: [
                            Icon(
                              category.icon,
                              size: 18,
                              color: category.color,
                            ),
                            const SizedBox(width: 10),
                            Text(category.label),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _weightController,
                  labelText: 'Weight in kg',
                  prefixIcon: Icons.scale_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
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
                _DatePickerTile(date: _date, onTap: _pickDate),
                const SizedBox(height: 16),
                _PhotoPickerTile(photoName: _photoName, onTap: _pickPhoto),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _descriptionController,
                  labelText: 'Description',
                  prefixIcon: Icons.notes_outlined,
                  maxLines: 3,
                  minLines: 2,
                  hintText: 'Example: 3 cleaned water bottles',
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                    gradient: AppTheme.pointsGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.orange.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.stars, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _weight <= 0
                              ? 'Enter a weight to see the points you will earn.'
                              : 'You will earn $_pointsPreview points for '
                                    '${Format.weight(_weight)} of ${_category.label.toLowerCase()}.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Submit Waste',
                  icon: Icons.check_circle_outline,
                  isLoading: _isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DatePickerTile({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date',
          prefixIcon: Icon(Icons.event_outlined),
        ),
        child: Text(
          Format.date(date),
          style: const TextStyle(fontSize: 15, color: AppTheme.textDark),
        ),
      ),
    );
  }
}

class _PhotoPickerTile extends StatelessWidget {
  final String? photoName;
  final VoidCallback onTap;

  const _PhotoPickerTile({required this.photoName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardWhite,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: photoName == null
                ? AppTheme.borderGrey
                : AppTheme.primaryGreen,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Icon(
              photoName == null
                  ? Icons.add_a_photo_outlined
                  : Icons.check_circle,
              color: photoName == null
                  ? AppTheme.primaryGreen
                  : AppTheme.primaryGreen,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    photoName == null ? 'Add photo (optional)' : photoName!,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Tap to choose a sample photo',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textGrey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textGrey),
          ],
        ),
      ),
    );
  }
}


