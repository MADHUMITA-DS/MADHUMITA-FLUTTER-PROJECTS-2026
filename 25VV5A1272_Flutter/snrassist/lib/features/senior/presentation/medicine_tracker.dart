import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/medication_repository.dart';
import '../../../models/enums.dart';
import '../../../models/medication.dart';
import '../../../models/medication_log.dart';
import '../../../models/user.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/med_plan.dart';

/// Screen 05 — Medicine Tracker & Adherence.
/// A full-day chronological dose schedule with large single-tap "Mark Taken"
/// buttons and an expandable Dos & Don'ts safety guide for each medicine.
class MedicineTracker extends ConsumerStatefulWidget {
  const MedicineTracker({super.key});

  @override
  ConsumerState<MedicineTracker> createState() => _MedicineTrackerState();
}

class _MedicineTrackerState extends ConsumerState<MedicineTracker>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  final Set<String> _busySlots = {};
  final Set<String> _expandedMeds = {};

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _recordResponse(MedSlot slot, MedicationStatus status) async {
    final key = MedicationRepository.logIdFor(
      slot.medication.id,
      slot.scheduledTime,
    );
    setState(() => _busySlots.add(key));
    try {
      await ref
          .read(medicationRepositoryProvider)
          .recordResponse(
            medication: slot.medication,
            scheduledTime: slot.scheduledTime,
            status: status,
          );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save. Check your connection.')),
        );
      }
    }
    if (mounted) setState(() => _busySlots.remove(key));
  }

  void _toggleMed(String medicationId) {
    setState(() {
      if (!_expandedMeds.add(medicationId)) {
        _expandedMeds.remove(medicationId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final name = (profile?.name ?? '').trim();
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Today\u2019s Medicines',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepSlateBlue,
          ),
        ),
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildIn(0.1, _Header(date: DateTime.now())),
                  SizedBox(height: 20.h),
                  _buildIn(0.25, _buildSchedule(profile)),
                  SizedBox(height: 24.h),
                  if (name.isNotEmpty) _buildIn(0.4, _DidYouTakeTodayTip()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSchedule(User? profile) {
    final seniorUid = profile?.uid ?? '';
    if (seniorUid.isEmpty) return const SizedBox.shrink();

    final medsAsync = ref.watch(activeMedsProvider(seniorUid));
    final logsAsync = ref.watch(medLogsProvider(seniorUid));

    if (medsAsync.hasError || logsAsync.hasError) {
      return _TrackerCard(
        title: 'Something went wrong',
        icon: Icons.cloud_off_rounded,
        color: AppColors.urgentRed,
        child: _InlineRetry(
          message: 'Could not load your medicines.',
          onRetry: () => ref.invalidate(activeMedsProvider(seniorUid)),
        ),
      );
    }

    if (medsAsync.isLoading || logsAsync.isLoading) {
      return _TrackerCard(
        title: 'Loading your plan',
        icon: Icons.hourglass_top_rounded,
        color: AppColors.primaryBlue,
        child: Column(
          children: [
            for (var i = 0; i < 3; i++) ...[
              Container(
                height: 74.h,
                decoration: BoxDecoration(
                  color: AppColors.backgroundTint,
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
              if (i != 2) SizedBox(height: 10.h),
            ],
          ],
        ),
      );
    }

    final meds = medsAsync.value ?? const <Medication>[];
    final logs = logsAsync.value ?? const <MedicationLog>[];
    final slots = buildTodayPlan(meds, logs, DateTime.now());

    if (slots.isEmpty) {
      return _TrackerCard(
        title: 'All done for today',
        icon: Icons.celebration_rounded,
        color: AppColors.successGreen,
        child: Text(
          'No medicine is scheduled right now. You can relax — '
          'tomorrow\u2019s plan will appear here automatically.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
            height: 1.45,
          ),
        ),
      );
    }

    final taken = slots.where((s) => s.isTaken).length;
    return _DayPlan(
      slots: slots,
      takenCount: taken,
      busyKeys: _busySlots,
      expandedMeds: _expandedMeds,
      onToggleMed: _toggleMed,
      onResponse: _recordResponse,
      onViewGuide: (med) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => _DosDontsSheet(medication: med),
      ),
    );
  }

  // ---------- Entrance & ambience ----------

  Animation<double> _interval(double start) => CurvedAnimation(
    parent: _enter,
    curve: Interval(start, start + 0.5, curve: Curves.easeOutCubic),
  );

  Widget _buildIn(double start, Widget child) {
    final animation = _interval(start);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Widget _buildDecorations() {
    return GlassBackdrop(animation: _ambient);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepSlateBlue,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Tap Mark Taken when you\u2019ve swallowed it. '
          'Don\u2019t take anything unless you remember it.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _TrackerCard extends StatelessWidget {
  const _TrackerCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.all(20.w),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 22.sp, color: color),
              ),
              SizedBox(width: 12.w),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepSlateBlue,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          child,
        ],
      ),
    );
  }
}

class _DayPlan extends StatelessWidget {
  const _DayPlan({
    required this.slots,
    required this.takenCount,
    required this.busyKeys,
    required this.expandedMeds,
    required this.onToggleMed,
    required this.onResponse,
    required this.onViewGuide,
  });

  final List<MedSlot> slots;
  final int takenCount;
  final Set<String> busyKeys;
  final Set<String> expandedMeds;
  final ValueChanged<String> onToggleMed;
  final Future<void> Function(MedSlot, MedicationStatus) onResponse;
  final ValueChanged<Medication> onViewGuide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.medication_rounded,
              size: 20.sp,
              color: AppColors.primaryBlue,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                '$takenCount of ${slots.length} doses taken',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        for (var i = 0; i < slots.length; i++) ...[
          _DoseCard(
            slot: slots[i],
            isBusy: busyKeys.contains(
              MedicationRepository.logIdFor(
                slots[i].medication.id,
                slots[i].scheduledTime,
              ),
            ),
            expanded: expandedMeds.contains(slots[i].medication.id),
            onToggle: () => onToggleMed(slots[i].medication.id),
            onViewGuide: () => onViewGuide(slots[i].medication),
            onResponse: onResponse,
          ),
          if (i != slots.length - 1) SizedBox(height: 14.h),
        ],
      ],
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.slot,
    required this.isBusy,
    required this.expanded,
    required this.onToggle,
    required this.onViewGuide,
    required this.onResponse,
  });

  final MedSlot slot;
  final bool isBusy;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onViewGuide;
  final Future<void> Function(MedSlot, MedicationStatus) onResponse;

  @override
  Widget build(BuildContext context) {
    final med = slot.medication;
    final status = slot.status;
    final accent = status == MedicationStatus.taken
        ? AppColors.successGreen
        : status == MedicationStatus.skipped
        ? AppColors.accentOrange
        : slot.isPast
        ? AppColors.urgentRed
        : AppColors.primaryBlue;

    return GlassCard(
      radius: 20,
      borderColor: accent.withValues(alpha: 0.35),
      shadowAlpha: 0.08,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _hourMinute(slot.scheduledTime),
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                        ),
                        Text(
                          _ampm(slot.scheduledTime),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: accent.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          med.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepSlateBlue,
                              ),
                        ),
                        if (med.dosage.isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          Text(
                            med.dosage,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.deepSlateBlue.withValues(
                                    alpha: 0.65,
                                  ),
                                ),
                          ),
                        ],
                        if (med.instructions.isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          Text(
                            med.instructions,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.deepSlateBlue.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Status / actions row
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.05),
              border: Border(
                top: BorderSide(color: accent.withValues(alpha: 0.15)),
              ),
            ),
            child: status == MedicationStatus.taken
                ? Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.successGreen,
                        size: 20.sp,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Taken — well done!',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.successGreen,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: onViewGuide,
                        child: const Text('How to take'),
                      ),
                    ],
                  )
                : status == MedicationStatus.skipped
                ? Row(
                    children: [
                      Icon(
                        Icons.remove_circle_outline_rounded,
                        color: AppColors.accentOrange,
                        size: 20.sp,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Skipped this dose',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.accentOrange,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      TextButton(
                        onPressed: onViewGuide,
                        child: const Text('How to take'),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _BulkAction(
                          label: isBusy ? '' : 'Take',
                          icon: isBusy ? null : Icons.check_rounded,
                          color: AppColors.successGreen,
                          busy: isBusy,
                          onPressed: () =>
                              onResponse(slot, MedicationStatus.taken),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _BulkAction(
                          label: isBusy ? '' : 'Skip',
                          icon: isBusy ? null : Icons.close_rounded,
                          color: AppColors.accentOrange,
                          busy: isBusy,
                          onPressed: () =>
                              onResponse(slot, MedicationStatus.skipped),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      IconButton(
                        onPressed: onViewGuide,
                        tooltip: 'How to take this medicine',
                        icon: Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.primaryBlue.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
          ),
          if (expanded) _ExpandedGuide(medication: med),
        ],
      ),
    );
  }

  String _hourMinute(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  String _ampm(DateTime t) => t.hour < 12 ? 'AM' : 'PM';
}

class _BulkAction extends StatelessWidget {
  const _BulkAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52.h,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 18.r,
                height: 18.r,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Icon(icon, size: 22.sp),
        label: Text(
          label.isEmpty ? 'Saving' : label,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}

class _ExpandedGuide extends StatelessWidget {
  const _ExpandedGuide({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final hasGuide =
        medication.instructions.isNotEmpty ||
        medication.dos.isNotEmpty ||
        medication.donts.isNotEmpty;
    if (!hasGuide) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
        child: Text(
          'No special instructions have been added for this medicine.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
          ),
        ),
      );
    }
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
      color: AppColors.backgroundTint.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (medication.instructions.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_rounded,
                    size: 18.sp,
                    color: AppColors.accentOrange,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      medication.instructions,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.8),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (medication.dos.isNotEmpty)
            _GuideRow(
              title: 'Do',
              icon: Icons.check_circle_rounded,
              color: AppColors.successGreen,
              items: medication.dos,
            ),
          if (medication.donts.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: _GuideRow(
                title: 'Don\u2019t',
                icon: Icons.block_rounded,
                color: AppColors.urgentRed,
                items: medication.donts,
              ),
            ),
        ],
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18.sp, color: color),
            SizedBox(width: 6.w),
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        for (final item in items)
          Padding(
            padding: EdgeInsets.only(bottom: 4.h),
            child: Text(
              '\u2022  $item',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.8),
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }
}

class _DosDontsSheet extends StatelessWidget {
  const _DosDontsSheet({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        margin: EdgeInsets.all(16.w),
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46.w,
                    height: 46.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      Icons.medication_rounded,
                      color: AppColors.primaryBlue,
                      size: 24.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medication.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepSlateBlue,
                              ),
                        ),
                        if (medication.dosage.isNotEmpty)
                          Text(
                            medication.dosage,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.deepSlateBlue.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
              if (medication.instructions.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: 12.h),
                  child: Text(
                    medication.instructions,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.8),
                      height: 1.4,
                    ),
                  ),
                ),
              if (medication.dos.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: AppColors.successGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: _GuideRowInSheet(
                    title: 'Keep these in mind',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.successGreen,
                    items: medication.dos,
                  ),
                ),
              if (medication.donts.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: AppColors.urgentRed.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: _GuideRowInSheet(
                    title: 'Avoid these',
                    icon: Icons.block_rounded,
                    color: AppColors.urgentRed,
                    items: medication.donts,
                  ),
                ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 52.h,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideRowInSheet extends StatelessWidget {
  const _GuideRowInSheet({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18.sp, color: color),
            SizedBox(width: 6.w),
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        for (final item in items)
          Padding(
            padding: EdgeInsets.only(bottom: 4.h),
            child: Text(
              '\u2022  $item',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.8),
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }
}

class _InlineRetry extends StatelessWidget {
  const _InlineRetry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.urgentRed.withValues(alpha: 0.9)),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}

class _DidYouTakeTodayTip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.verified_user_rounded,
          color: AppColors.successGreen,
          size: 20.sp,
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            'Never double-dose a skipped time. Tell your family if you '
            'missed one.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
