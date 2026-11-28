import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/medication.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';

/// Add / edit one medication for a senior: name, dosage, instructions,
/// a list of daily times, and optional Dos & Don'ts.
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({
    super.key,
    required this.senior,
    this.medication,
  });

  final User senior;
  final Medication? medication;

  @override
  ConsumerState<MedicationFormScreen> createState() =>
      _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _instructionsController;
  late final List<TextEditingController> _dosControllers;
  late final List<TextEditingController> _dontsControllers;

  final List<String> _times = [];
  bool _saving = false;

  bool get _isEditing => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final med = widget.medication;
    _nameController = TextEditingController(text: med?.name ?? '');
    _dosageController = TextEditingController(text: med?.dosage ?? '');
    _instructionsController =
        TextEditingController(text: med?.instructions ?? '');
    _times.addAll(med?.scheduleTimes ?? const []);
    _dosControllers = (med?.dos ?? const []).map((s) => TextEditingController(text: s)).toList();
    _dontsControllers =
        (med?.donts ?? const []).map((s) => TextEditingController(text: s)).toList();
    if (_dosControllers.isEmpty) _dosControllers.add(TextEditingController());
    if (_dontsControllers.isEmpty) _dontsControllers.add(TextEditingController());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _instructionsController.dispose();
    for (final c in _dosControllers) {
      c.dispose();
    }
    for (final c in _dontsControllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Pick a daily dose time',
    );
    if (time == null || !mounted) return;
    final formatted = _format24(time);
    if (_times.contains(formatted)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$formatted is already added.')),
      );
      return;
    }
    setState(() {
      _times.add(formatted);
      _times.sort();
    });
  }

  String _format24(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _pretty12(String v) {
    final parts = v.split(':');
    if (parts.length != 2) return v;
    var h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final suffix = h < 12 ? 'AM' : 'PM';
    if (h % 12 == 0) h = 12;
    if (h > 12) h = h - 12;
    final hh = h.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return '$hh:$mm $suffix';
  }

  List<String> _cleanTexts(List<TextEditingController> controllers) {
    return controllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    if (_times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Add at least one dose time.')),
      );
      return;
    }

    setState(() => _saving = true);

    final med = Medication(
      id: widget.medication?.id ?? '',
      seniorId: widget.senior.uid,
      createdBy:
          ref.read(authControllerProvider).profile?.uid ?? widget.senior.uid,
      name: name,
      dosage: _dosageController.text.trim(),
      scheduleTimes: List.of(_times),
      instructions: _instructionsController.text.trim(),
      dos: _cleanTexts(_dosControllers),
      donts: _cleanTexts(_dontsControllers),
      isActive: widget.medication?.isActive ?? true,
    );

    try {
      final repo = ref.read(medicationRepositoryProvider);
      if (_isEditing) {
        await repo.updateMedication(med);
      } else {
        await repo.addMedication(med);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save. Check your connection.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Medicine' : 'Add Medicine',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'For ${widget.senior.name}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                      ),
                ),
                SizedBox(height: 16.h),
                _field(
                  controller: _nameController,
                  label: 'Medicine name',
                  hint: 'e.g. Cardiosprin',
                  icon: Icons.medication_rounded,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                SizedBox(height: 14.h),
                _field(
                  controller: _dosageController,
                  label: 'Dosage',
                  hint: 'e.g. 500mg, 1 tablet',
                  icon: Icons.balance_rounded,
                  textCapitalization: TextCapitalization.sentences,
                ),
                SizedBox(height: 14.h),
                _timesSection(),
                SizedBox(height: 14.h),
                _field(
                  controller: _instructionsController,
                  label: 'Instructions (optional)',
                  hint: 'e.g. Take with water after breakfast',
                  icon: Icons.lightbulb_outline_rounded,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                ),
                SizedBox(height: 20.h),
                _dosDontsSection(
                  title: 'Dos (optional)',
                  icon: Icons.check_circle_rounded,
                  color: AppColors.successGreen,
                  addHint: 'Add a Do',
                  controllers: _dosControllers,
                  onAdd: () => setState(
                    () => _dosControllers.add(TextEditingController()),
                  ),
                  onRemove: (i) => setState(() {
                    if (_dosControllers.length == 1) {
                      _dosControllers.first.clear();
                    } else {
                      _dosControllers.removeAt(i);
                    }
                  }),
                ),
                SizedBox(height: 20.h),
                _dosDontsSection(
                  title: 'Don\u2019ts (optional)',
                  icon: Icons.block_rounded,
                  color: AppColors.urgentRed,
                  addHint: 'Add a Don\u2019t',
                  controllers: _dontsControllers,
                  onAdd: () => setState(
                    () => _dontsControllers.add(TextEditingController()),
                  ),
                  onRemove: (i) => setState(() {
                    if (_dontsControllers.length == 1) {
                      _dontsControllers.first.clear();
                    } else {
                      _dontsControllers.removeAt(i);
                    }
                  }),
                ),
                SizedBox(height: 28.h),
                SizedBox(
                  height: 56.h,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                    ),
                    child: _saving
                        ? SizedBox(
                            width: 22.r,
                            height: 22.r,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.6,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEditing ? 'Save changes' : 'Add medicine',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
        ),
        SizedBox(height: 6.h),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          textCapitalization: textCapitalization,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
            ),
            prefixIcon: Icon(icon, color: AppColors.primaryBlue),
            filled: true,
            fillColor: AppColors.cardSurface,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(
                color: AppColors.primaryBlue,
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: AppColors.urgentRed),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.r),
              borderSide: BorderSide(color: AppColors.urgentRed),
            ),
          ),
        ),
      ],
    );
  }

  Widget _timesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.schedule_rounded, size: 20.sp, color: AppColors.primaryBlue),
            SizedBox(width: 8.w),
            Text(
              'Daily times',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        if (_times.isNotEmpty) ...[
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final time in _times)
                InputChip(
                  label: Text(_pretty12(time)),
                  onDeleted: () => setState(() => _times.remove(time)),
                  deleteIconColor: AppColors.urgentRed.withValues(alpha: 0.7),
                  backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.08),
                  side: BorderSide(
                    color: AppColors.primaryBlue.withValues(alpha: 0.3),
                  ),
                  labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                      ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
        ],
        SizedBox(
          height: 46.h,
          child: OutlinedButton.icon(
            onPressed: _pickTime,
            icon: Icon(Icons.add_alarm_rounded, size: 20.sp),
            label: Text(_times.isEmpty ? 'Add a time' : 'Add another time'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: BorderSide(
                color: AppColors.primaryBlue.withValues(alpha: 0.4),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dosDontsSection({
    required String title,
    required IconData icon,
    required Color color,
    required String addHint,
    required List<TextEditingController> controllers,
    required VoidCallback onAdd,
    required ValueChanged<int> onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20.sp, color: color),
            SizedBox(width: 8.w),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        for (var i = 0; i < controllers.length; i++) ...[
          TextFormField(
            controller: controllers[i],
            decoration: InputDecoration(
              hintText: '$addHint…',
              hintStyle: TextStyle(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
              ),
              suffixIcon: IconButton(
                onPressed: () => onRemove(i),
                icon: Icon(
                  Icons.remove_circle_outline_rounded,
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
                ),
              ),
              filled: true,
              fillColor: AppColors.cardSurface,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: color, width: 1.6),
              ),
            ),
          ),
          if (i != controllers.length - 1) SizedBox(height: 8.h),
        ],
        SizedBox(height: 8.h),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onAdd,
            icon: Icon(Icons.add_rounded, size: 20.sp),
            label: const Text('Add another'),
            style: TextButton.styleFrom(foregroundColor: color),
          ),
        ),
      ],
    );
  }
}