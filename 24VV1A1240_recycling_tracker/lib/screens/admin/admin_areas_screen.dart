import 'package:flutter/material.dart';

import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/buttons/primary_button.dart';
import '../../widgets/cards/area_card.dart';
import '../../widgets/common/animations.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/page_layout.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/dashboard_stat_card.dart';

/// Admin screen: every recycling area with its statistics and an
/// "Add Area" form. New areas are only added to the in-memory list.
class AdminAreasScreen extends StatelessWidget {
  const AdminAreasScreen({super.key});

  Future<void> _addArea(BuildContext context) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => const AddAreaDialog(),
    );
    if (added == true && context.mounted) {
      AppSnack.success(context, 'Area added successfully.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final areas = data.areas;

    return Scaffold(
      appBar: AppBar(title: const Text('Areas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addArea(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add Area'),
      ),
      body: SafeArea(
        child: PageLayout(
          children: [
            const SectionHeader(
              title: 'Overview',
              subtitle: 'City wide recycling performance',
            ),
            const SizedBox(height: 12),
            StatGrid(
              children: [
                DashboardStatCard(
                  title: 'Total Areas',
                  value: '${data.totalAreaCount}',
                  icon: Icons.location_city_outlined,
                  color: AppTheme.primaryGreen,
                ),
                DashboardStatCard(
                  title: 'Population',
                  value: Format.number(
                    areas.fold<int>(0, (sum, a) => sum + a.population),
                  ),
                  icon: Icons.groups_outlined,
                  color: AppTheme.infoBlue,
                ),
                DashboardStatCard(
                  title: 'Households',
                  value: Format.number(
                    areas.fold<int>(0, (sum, a) => sum + a.households),
                  ),
                  icon: Icons.home_work_outlined,
                  color: AppTheme.warningOrange,
                ),
                DashboardStatCard(
                  title: 'Recycling Rate',
                  value: Format.percent(data.overallRecyclingRate),
                  icon: Icons.donut_large_outlined,
                  color: AppTheme.lightGreen,
                ),
              ],
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'All areas',
              subtitle: '${areas.length} areas registered',
            ),
            const SizedBox(height: 12),
            StaggeredList(
              children: [for (final area in areas) AreaCard(area: area)],
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

/// Dialog that adds a new area to the in-memory list.
class AddAreaDialog extends StatefulWidget {
  const AddAreaDialog({super.key});

  @override
  State<AddAreaDialog> createState() => _AddAreaDialogState();
}

class _AddAreaDialogState extends State<AddAreaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _populationController = TextEditingController();
  final _householdsController = TextEditingController();
  final _usersController = TextEditingController();
  final _generatedController = TextEditingController();
  final _recycledController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _populationController.dispose();
    _householdsController.dispose();
    _usersController.dispose();
    _generatedController.dispose();
    _recycledController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final generated = double.parse(_generatedController.text.trim());
    final recycled = double.parse(_recycledController.text.trim());
    if (recycled > generated) {
      AppSnack.error(
        context,
        'Recycled waste cannot be more than the generated waste.',
      );
      return;
    }

    AppScope.read(context).addArea(
      name: _nameController.text,
      population: int.parse(_populationController.text.trim()),
      households: int.parse(_householdsController.text.trim()),
      activeUsers: int.parse(_usersController.text.trim()),
      totalWasteGeneratedKg: generated,
      totalWasteRecycledKg: recycled,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      title: const Text('Add Area'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Area name',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: _required('Please enter the area name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _populationController,
                  decoration: const InputDecoration(
                    labelText: 'Population',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  keyboardType: TextInputType.number,
                  validator: _number('Please enter the population'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _householdsController,
                  decoration: const InputDecoration(
                    labelText: 'Households',
                    prefixIcon: Icon(Icons.home_work_outlined),
                  ),
                  keyboardType: TextInputType.number,
                  validator: _number('Please enter the number of households'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usersController,
                  decoration: const InputDecoration(
                    labelText: 'Active users',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  keyboardType: TextInputType.number,
                  validator: _number('Please enter the active users'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _generatedController,
                  decoration: const InputDecoration(
                    labelText: 'Total waste generated (kg)',
                    prefixIcon: Icon(Icons.delete_outline),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: _decimal('Please enter the total waste'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _recycledController,
                  decoration: const InputDecoration(
                    labelText: 'Total waste recycled (kg)',
                    prefixIcon: Icon(Icons.recycling),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: _decimal('Please enter the recycled waste'),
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
            label: 'Add Area',
            icon: Icons.add,
            onPressed: _save,
          ),
        ),
      ],
    );
  }

  String? Function(String?) _required(String message) {
    return (value) => (value?.trim().isEmpty ?? true) ? message : null;
  }

  String? Function(String?) _number(String message) {
    return (value) {
      final number = int.tryParse((value ?? '').trim());
      if (number == null || number < 0) return message;
      return null;
    };
  }

  String? Function(String?) _decimal(String message) {
    return (value) {
      final number = double.tryParse((value ?? '').trim());
      if (number == null || number < 0) return message;
      return null;
    };
  }
}
