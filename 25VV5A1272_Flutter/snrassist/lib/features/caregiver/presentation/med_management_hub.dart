import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/medication.dart';
import '../../../models/user.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/med_plan.dart';
import 'med_form_screen.dart';

/// Screen 11 — Medication Management Hub (caregiver side).
/// Caregiver adds, edits, pauses and deletes a senior's medicines and their
/// dosage schedule, plus a safety "Dos & Don'ts" guide.
class MedicationManagementHub extends ConsumerStatefulWidget {
  const MedicationManagementHub({super.key, required this.senior});

  final User senior;

  @override
  ConsumerState<MedicationManagementHub> createState() =>
      _MedicationManagementHubState();
}

class _MedicationManagementHubState
    extends ConsumerState<MedicationManagementHub>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  final Set<String> _toggling = {};

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  User get _senior => widget.senior;

  Future<void> _toggleActive(Medication med) async {
    final key = med.id;
    setState(() => _toggling.add(key));
    try {
      await ref
          .read(medicationRepositoryProvider)
          .updateMedication(med.copyWith(isActive: !med.isActive));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save that change. Try again.')),
        );
      }
    }
    if (mounted) setState(() => _toggling.remove(key));
  }

  Future<void> _confirmDelete(Medication med) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: AppColors.urgentRed,
          size: 34.sp,
        ),
        title: Text('Remove ${med.name}?'),
        content: Text(
          'This medicine will be removed from ${_senior.name}\u2019s plan '
          'completely. This cannot be undone.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
              ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.urgentRed),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(medicationRepositoryProvider).deleteMedication(med.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.successGreen,
            content: Text('${med.name} removed.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not remove. Try again.')),
        );
      }
    }
  }

  void _openForm({Medication? medication}) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => MedicationFormScreen(
          senior: _senior,
          medication: medication,
        ),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          'Medicines',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        actions: [
          IconButton(
            tooltip: 'Add medicine',
            onPressed: () => _openForm(),
            icon: Icon(Icons.add_rounded, color: AppColors.primaryBlue, size: 28.sp),
          ),
          SizedBox(width: 8.w),
        ],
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
                  _buildIn(0.1, _Header(senior: _senior)),
                  SizedBox(height: 20.h),
                  _buildIn(0.25, _buildList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final seniorUid = _senior.uid;
    final medsAsync = ref.watch(allMedsProvider(seniorUid));

    if (medsAsync.hasError) {
      return _HubCard(
        icon: Icons.cloud_off_rounded,
        color: AppColors.urgentRed,
        title: 'Could not load',
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Check your connection and try again.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    ),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(allMedsProvider(seniorUid)),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (medsAsync.isLoading) {
      return _HubCard(
        icon: Icons.hourglass_top_rounded,
        color: AppColors.primaryBlue,
        title: 'Loading medicines',
        child: Column(
          children: [
            for (var i = 0; i < 3; i++) ...[
              Container(
                height: 92.h,
                decoration: BoxDecoration(
                  color: AppColors.backgroundTint,
                  borderRadius: BorderRadius.circular(18.r),
                ),
              ),
              if (i != 2) SizedBox(height: 12.h),
            ],
          ],
        ),
      );
    }

    final meds = medsAsync.value ?? const <Medication>[];
    if (meds.isEmpty) {
      return _HubCard(
        icon: Icons.medication_rounded,
        color: AppColors.accentOrange,
        title: 'No medicines yet',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add ${_senior.name}\u2019s first medicine to start tracking '
              'doses and reminders.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    height: 1.4,
                  ),
            ),
            SizedBox(height: 16.h),
            FilledButton.icon(
              onPressed: () => _openForm(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                minimumSize: Size.fromHeight(52.h),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add first medicine'),
            ),
          ],
        ),
      );
    }

    final activeCount = meds.where((m) => m.isActive).length;
    return _HubCard(
      icon: Icons.medication_rounded,
      color: AppColors.primaryBlue,
      title: '$activeCount active',
      child: Column(
        children: [
          for (var i = 0; i < meds.length; i++) ...[
            _MedCard(
              medication: meds[i],
              busy: _toggling.contains(meds[i].id),
              onToggle: () => _toggleActive(meds[i]),
              onEdit: () => _openForm(medication: meds[i]),
              onDelete: () => _confirmDelete(meds[i]),
            ),
            if (i != meds.length - 1) SizedBox(height: 12.h),
          ],
        ],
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
  const _Header({required this.senior});

  final User senior;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Medication plan',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Plan for ${senior.name} \u2014 times a caregiver sets here show up '
          'on their home screen as doses to take.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                height: 1.4,
              ),
        ),
      ],
    );
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final Color color;
  final String title;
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
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepSlateBlue,
                      ),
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

class _MedCard extends StatelessWidget {
  const _MedCard({
    required this.medication,
    required this.busy,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Medication medication;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final med = medication;
    final eyeColor =
        med.isActive ? AppColors.successGreen : AppColors.deepSlateBlue.withValues(alpha: 0.35);

    final accent = med.isActive ? AppColors.successGreen : AppColors.deepSlateBlue;
    return GlassCard(
      padding: EdgeInsets.zero,
      radius: 20,
      borderColor: accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (med.isActive ? AppColors.primaryBlue : Colors.grey)
                        .withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    Icons.medication_liquid_rounded,
                    color: med.isActive
                        ? AppColors.primaryBlue
                        : AppColors.deepSlateBlue.withValues(alpha: 0.3),
                    size: 24.sp,
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              med.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: med.isActive
                                        ? AppColors.deepSlateBlue
                                        : AppColors.deepSlateBlue.withValues(alpha: 0.4),
                                    decorationColor: AppColors.deepSlateBlue.withValues(alpha: 0.4),
                                  ),
                            ),
                          ),
                          if (!med.isActive) ...[
                            SizedBox(width: 8.w),
                            _PausedChip(),
                          ],
                        ],
                      ),
                      if (med.dosage.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: 3.h, bottom: 8.h),
                          child: Text(
                            med.dosage,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                                ),
                          ),
                        ),
                      _ScheduleWrap(
                        times: med.scheduleTimes,
                        muted: !med.isActive,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: med.isActive
                  ? AppColors.primaryBlue.withValues(alpha: 0.04)
                  : AppColors.backgroundTint,
              border: Border(
                top: BorderSide(
                  color: Colors.grey.shade200.withValues(alpha: 0.7),
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: med.isActive
                      ? 'Pause this medicine'
                      : 'Resume this medicine',
                  onPressed: busy ? null : onToggle,
                  icon: busy
                      ? SizedBox(
                          width: 18.r,
                          height: 18.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: eyeColor,
                          ),
                        )
                      : Icon(
                          med.isActive
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          color: eyeColor,
                          size: 26.sp,
                        ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: Icon(Icons.edit_rounded, size: 18.sp),
                  label: const Text('Edit'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Delete medicine',
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.urgentRed.withValues(alpha: 0.75),
                    size: 24.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PausedChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: AppColors.deepSlateBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        'Paused',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _ScheduleWrap extends StatelessWidget {
  const _ScheduleWrap({required this.times, required this.muted});

  final List<String> times;
  final bool muted;

  static String _label(String raw) {
    final parts = parseScheduleTime(raw);
    if (parts == null) return raw;
    return prettyTime(DateTime(2024, 1, 1, parts.hour, parts.minute));
  }

  @override
  Widget build(BuildContext context) {
    final color = muted
        ? AppColors.deepSlateBlue.withValues(alpha: 0.35)
        : AppColors.primaryBlue;
    return Wrap(
      spacing: 6.w,
      runSpacing: 6.h,
      children: [
        for (final time in times)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule_rounded, size: 15.sp, color: color),
                SizedBox(width: 4.w),
                Flexible(
                  child: Text(
                    _label(time),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}