import 'dart:async';

import 'package:flutter/material.dart';

import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/noise_classifier.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_view.dart';
import '../widgets/noise_status_badge.dart';
import '../widgets/skeleton_loader.dart';

class HistoryScreen extends StatefulWidget {
  final VoidCallback? onStartMonitoring;

  const HistoryScreen({super.key, this.onStartMonitoring});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<NoiseMeasurement> allMeasurements = [];
  List<NoiseMeasurement> filteredMeasurements = [];

  bool isLoading = true;
  bool isSyncing = false;
  String? errorMessage;
  String? syncNotice;

  String filterCategory = 'ALL';
  String searchQuery = '';
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(fetchHistoryData(sync: false));
    unawaited(_syncNow());
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    try {
      final list = await MeasurementRepository.instance.getLocalMeasurements();
      if (!mounted) return;
      setState(() {
        allMeasurements = list;
        errorMessage = null;
        isLoading = false;
      });
      _applyFilters();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    if (isSyncing) return;
    if (mounted) setState(() => isSyncing = true);

    final result = await MeasurementRepository.instance.sync();
    if (!mounted) return;
    setState(() {
      isSyncing = false;
      syncNotice = result.error == null
          ? null
          : 'Offline mode: changes are saved on this device and will sync later.';
    });
    await _loadLocal();
  }

  Future<void> fetchHistoryData({bool sync = true}) async {
    if (!mounted) return;
    setState(() {
      isLoading = allMeasurements.isEmpty;
      errorMessage = null;
    });
    await _loadLocal();
    if (sync) {
      await _syncNow();
    }
  }

  void _applyFilters() {
    final filtered = allMeasurements.where((item) {
      bool matchesCategory = true;
      if (filterCategory == 'SAFE') {
        matchesCategory = item.decibel < 50.0;
      } else if (filterCategory == 'MODERATE') {
        matchesCategory = item.decibel >= 50.0 && item.decibel < 70.0;
      } else if (filterCategory == 'HIGH') {
        matchesCategory = item.decibel >= 70.0;
      }

      bool matchesSearch = true;
      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        matchesSearch =
            item.noiseLevel.toLowerCase().contains(query) ||
            item.formattedDate.contains(query) ||
            item.formattedTime.toLowerCase().contains(query) ||
            item.decibel.toString().contains(query) ||
            (item.locationName?.toLowerCase().contains(query) ?? false);
      }

      return matchesCategory && matchesSearch;
    }).toList();

    setState(() {
      filteredMeasurements = filtered;
    });
  }

  Future<void> _deleteMeasurement(NoiseMeasurement item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text(
          'Delete measurement?',
          style: TextStyle(color: AppColors.textPrimaryDark),
        ),
        content: Text(
          'This will remove the ${item.decibel.toStringAsFixed(1)} dB reading from this device and the server when online.',
          style: const TextStyle(color: AppColors.textSecondaryDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await MeasurementRepository.instance.deleteMeasurement(item);
    await _loadLocal();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Measurement deleted.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _editMeasurement(NoiseMeasurement item) async {
    final dbController = TextEditingController(
      text: item.decibel.toStringAsFixed(1),
    );
    final durationController = TextEditingController(
      text: (item.duration ?? 5).toString(),
    );
    final locationController = TextEditingController(
      text: item.locationName ?? '',
    );
    var level = item.noiseLevel;
    var selectedTime = item.dateTime;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.darkSurface,
          title: const Text(
            'Edit measurement',
            style: TextStyle(color: AppColors.textPrimaryDark),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: dbController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: AppColors.textPrimaryDark),
                    decoration: const InputDecoration(
                      labelText: 'Decibel (dB)',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0 || parsed > 200) {
                        return 'Enter a value between 0 and 200';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      final parsed = double.tryParse(value);
                      if (parsed != null) {
                        setDialogState(
                          () => level = NoiseClassifier.classify(parsed),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: level,
                    dropdownColor: AppColors.darkSurface,
                    decoration: const InputDecoration(labelText: 'Noise level'),
                    items:
                        const [
                              'Very Quiet',
                              'Quiet',
                              'Moderate',
                              'High',
                              'Very High',
                              'Dangerous',
                            ]
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(),
                    onChanged: (value) {
                      if (value != null) setDialogState(() => level = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimaryDark),
                    decoration: const InputDecoration(
                      labelText: 'Duration (seconds)',
                    ),
                    validator: (value) {
                      final parsed = int.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 1 || parsed > 3600) {
                        return 'Enter 1 to 3600 seconds';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: locationController,
                    style: const TextStyle(color: AppColors.textPrimaryDark),
                    decoration: const InputDecoration(
                      labelText: 'Location note (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.schedule_rounded,
                      color: AppColors.primaryLight,
                    ),
                    title: Text(
                      '${selectedTime.day.toString().padLeft(2, '0')}/${selectedTime.month.toString().padLeft(2, '0')}/${selectedTime.year} '
                      '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: AppColors.textPrimaryDark),
                    ),
                    trailing: const Icon(Icons.edit_calendar_rounded),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedTime,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                      );
                      if (date == null) return;
                      if (!context.mounted) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(selectedTime),
                      );
                      if (time == null) return;
                      setDialogState(() {
                        selectedTime = DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        );
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context, true);
              },
              child: const Text('SAVE'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    final updated = item.copyWith(
      decibel: double.parse(dbController.text.trim()),
      noiseLevel: level,
      duration: int.parse(durationController.text.trim()),
      timestamp: selectedTime.toIso8601String(),
      locationName: locationController.text.trim(),
      clearLocation: locationController.text.trim().isEmpty,
      synced: false,
    );

    await MeasurementRepository.instance.updateMeasurement(updated);
    await _loadLocal();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Measurement updated.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Acoustic History'),
        actions: [
          IconButton(
            onPressed: () => fetchHistoryData(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => fetchHistoryData(),
          color: AppColors.primary,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                color: AppColors.darkSurface,
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      style: const TextStyle(color: AppColors.textPrimaryDark),
                      onChanged: (val) {
                        searchQuery = val;
                        _applyFilters();
                      },
                      decoration: InputDecoration(
                        hintText: 'Search by decibel, status, date...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  searchController.clear();
                                  searchQuery = '';
                                  _applyFilters();
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterChip('ALL', 'All (${allMeasurements.length})'),
                          const SizedBox(width: 8),
                          _filterChip('SAFE', 'Safe (< 50 dB)'),
                          const SizedBox(width: 8),
                          _filterChip('MODERATE', 'Moderate (50-70 dB)'),
                          const SizedBox(width: 8),
                          _filterChip('HIGH', 'High / Critical (> 70 dB)'),
                        ],
                      ),
                    ),
                    if (isSyncing) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(
                        minHeight: 2,
                        color: AppColors.primaryLight,
                      ),
                    ],
                    if (syncNotice != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            size: 16,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              syncNotice!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: SkeletonCardList(itemCount: 6),
                      )
                    : errorMessage != null
                    ? ErrorView(
                        message: errorMessage!,
                        onRetry: () => fetchHistoryData(),
                      )
                    : filteredMeasurements.isEmpty
                    ? EmptyStateWidget(
                        title: 'No History Records Found',
                        description: searchQuery.isNotEmpty
                            ? 'No measurements match your search "$searchQuery".'
                            : 'Start live monitoring to capture noise measurements.',
                        icon: Icons.graphic_eq_rounded,
                        buttonText: 'START MONITORING',
                        onAction: widget.onStartMonitoring,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filteredMeasurements.length,
                        itemBuilder: (context, index) {
                          final item = filteredMeasurements[index];
                          return _measurementCard(item);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _measurementCard(NoiseMeasurement item) {
    final color = AppColors.getNoiseColor(item.decibel);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        onTap: () => _editMeasurement(item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(Icons.graphic_eq_rounded, color: color, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${item.decibel.toStringAsFixed(1)} dB',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: AppColors.textPrimaryDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: NoiseStatusBadge(
                            status: item.noiseLevel,
                            decibel: item.decibel,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        _meta(Icons.calendar_today_rounded, item.formattedDate),
                        _meta(Icons.schedule_rounded, item.formattedTime),
                        _meta(
                          Icons.timer_outlined,
                          '${item.duration ?? 5}s sample',
                        ),
                        if (item.locationName != null &&
                            item.locationName!.isNotEmpty)
                          _meta(Icons.location_on_rounded, item.locationName!),
                      ],
                    ),
                  ],
                ),
              ),
              if (!item.synced)
                const Tooltip(
                  message: 'Waiting to sync',
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 18,
                    color: AppColors.warning,
                  ),
                ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textSecondaryDark,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _editMeasurement(item);
                  } else if (value == 'delete') {
                    _deleteMeasurement(item);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_rounded),
                      title: Text('Edit'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                      title: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.error),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondaryDark),
        const SizedBox(width: 3),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondaryDark,
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String category, String label) {
    final isSelected = filterCategory == category;
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textSecondaryDark,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: AppColors.darkCard,
      selectedColor: AppColors.primary,
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.darkBorder,
        ),
      ),
      onSelected: (selected) {
        filterCategory = category;
        _applyFilters();
      },
    );
  }
}
