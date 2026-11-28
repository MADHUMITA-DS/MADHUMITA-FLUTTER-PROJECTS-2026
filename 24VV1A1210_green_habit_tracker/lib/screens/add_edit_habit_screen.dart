import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../repositories/habit_repository.dart';
import '../theme/app_colors.dart';

/// Screen for creating a new habit or editing an existing one in SQLite
class AddEditHabitScreen extends StatefulWidget {
  final String userId;
  final Habit? habitToEdit;
  final String? initialCategory;

  const AddEditHabitScreen({
    super.key,
    required this.userId,
    this.habitToEdit,
    this.initialCategory,
  });

  @override
  State<AddEditHabitScreen> createState() => _AddEditHabitScreenState();
}

class _AddEditHabitScreenState extends State<AddEditHabitScreen> {
  final HabitRepository _habitRepo = HabitRepository();
  static const _uuid = Uuid();

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  late String _selectedCategory;
  late String _selectedFrequency;
  List<int> _customDays = [];
  TimeOfDay? _reminderTime;
  double _co2Impact = 1.0;
  bool _isSaving = false;

  final List<String> _frequencies = ['Daily', 'Weekdays', 'Weekends', 'Custom'];
  final List<String> _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    if (widget.habitToEdit != null) {
      final h = widget.habitToEdit!;
      _nameController.text = h.name;
      _descriptionController.text = h.description;
      _selectedCategory = h.category;
      _selectedFrequency = h.frequency;
      _customDays = List.from(h.customDays);
      if (h.reminderHour != null && h.reminderMinute != null) {
        _reminderTime = TimeOfDay(hour: h.reminderHour!, minute: h.reminderMinute!);
      }
      _co2Impact = h.environmentalImpactValue;
    } else {
      _selectedCategory = widget.initialCategory ?? 'lifestyle';
      _selectedFrequency = 'Daily';
      _co2Impact = HabitCategories.byId(_selectedCategory).defaultCO2;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) {
      setState(() => _reminderTime = picked);
    }
  }

  Future<void> _saveHabit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final now = DateTime.now();
    final categoryMeta = HabitCategories.byId(_selectedCategory);

    if (widget.habitToEdit != null) {
      final updated = widget.habitToEdit!.copyWith(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        icon: categoryMeta.icon,
        frequency: _selectedFrequency,
        customDays: _customDays,
        reminderHour: _reminderTime?.hour,
        reminderMinute: _reminderTime?.minute,
        environmentalImpactValue: _co2Impact,
      );
      await _habitRepo.updateHabit(updated);
    } else {
      final newHabit = Habit(
        id: _uuid.v4(),
        userId: widget.userId,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        icon: categoryMeta.icon,
        frequency: _selectedFrequency,
        customDays: _customDays,
        reminderHour: _reminderTime?.hour,
        reminderMinute: _reminderTime?.minute,
        createdDate: now,
        environmentalImpactValue: _co2Impact,
      );
      await _habitRepo.createHabit(newHabit);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.habitToEdit != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'Edit Eco Habit' : 'Plant New Habit',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Habit Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Habit Name',
                  hintText: 'e.g., Carry Reusable Bag, Bike to Work',
                  prefixIcon: Icon(Icons.eco_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter habit name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Brief note on why and how you will practice this ritual',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 22),

              // Category Selector
              Text(
                'Select Category',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.forestDeep,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: HabitCategories.all.map((cat) {
                  final isSelected = _selectedCategory == cat.id;
                  return ChoiceChip(
                    avatar: Text(cat.emoji),
                    label: Text(cat.name),
                    selected: isSelected,
                    selectedColor: AppColors.forestEmerald,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
                    ),
                    onSelected: (sel) {
                      if (sel) {
                        setState(() {
                          _selectedCategory = cat.id;
                          _co2Impact = cat.defaultCO2;
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),

              // Frequency
              Text(
                'Frequency',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.forestDeep,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: _frequencies.map((freq) {
                  final isSelected = _selectedFrequency == freq;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedFrequency = freq),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.forestEmerald
                                : (isDark ? const Color(0xFF18261E) : const Color(0xFFEFF5F0)),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? AppColors.forestEmerald : (isDark ? AppColors.borderDark : AppColors.borderLight),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              freq,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              // Custom Days Selector if Custom
              if (_selectedFrequency == 'Custom') ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final isChecked = _customDays.contains(i);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isChecked) {
                            _customDays.remove(i);
                          } else {
                            _customDays.add(i);
                          }
                        });
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isChecked ? AppColors.forestEmerald : (isDark ? const Color(0xFF1E2F25) : const Color(0xFFEFF5F0)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            _dayNames[i],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isChecked ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 22),

              // Reminder Time Picker
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.forestEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_active_outlined, color: AppColors.forestEmerald, size: 20),
                ),
                title: const Text('Daily Reminder', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(
                  _reminderTime == null
                      ? 'No reminder set'
                      : 'Remind at ${_reminderTime!.format(context)}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: TextButton(
                  onPressed: _pickReminderTime,
                  child: Text(_reminderTime == null ? 'Set Time' : 'Change'),
                ),
              ),
              const SizedBox(height: 14),

              // Estimated Environmental Impact Slider
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Estimated Carbon Offset', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text(
                    '${_co2Impact.toStringAsFixed(1)} kg CO₂',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.forestEmerald),
                  ),
                ],
              ),
              Slider(
                value: _co2Impact,
                min: 0.1,
                max: 5.0,
                divisions: 49,
                activeColor: AppColors.forestEmerald,
                onChanged: (val) => setState(() => _co2Impact = double.parse(val.toStringAsFixed(1))),
              ),
              const SizedBox(height: 28),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveHabit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          isEditing ? 'Save Changes' : 'Plant This Habit',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
