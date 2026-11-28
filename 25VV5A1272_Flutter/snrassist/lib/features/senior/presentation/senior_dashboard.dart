import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/medication_repository.dart';
import '../../../models/enums.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/med_plan.dart';
import 'benefits_vault_screen.dart';
import 'live_sharing_screen.dart';
import 'medicine_tracker.dart';
import 'sos_dispatcher_screen.dart';

class SeniorDashboard extends ConsumerStatefulWidget {
  const SeniorDashboard({super.key});

  @override
  ConsumerState<SeniorDashboard> createState() => _SeniorDashboardState();
}

class _SeniorDashboardState extends ConsumerState<SeniorDashboard>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  Timer? _statusTimer;
  final Set<String> _busySlots = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncDeviceStatus();
      _statusTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _syncDeviceStatus(),
      );
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _syncDeviceStatus() async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null || !profile.isSenior) return;
    final service = ref.read(deviceStatusServiceProvider);
    final battery = await service.batteryLevel();
    final location = await service.currentLocation();
    try {
      await ref
          .read(userRepositoryProvider)
          .updateLiveStatus(
            uid: profile.uid,
            batteryLevel: battery,
            lastLocation: location,
            lastLocationTimestamp: location == null ? null : DateTime.now(),
          );
    } catch (_) {
      // Firestore rules may block the write; the UI degrades gracefully.
    }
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

  Future<void> _openSosDispatcher() async {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const SosDispatcherScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.05),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _openBenefits() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const BenefitsVaultScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.05),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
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
    final authState = ref.watch(authControllerProvider);
    final profile = authState.profile;

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        leading: Padding(
          padding: EdgeInsets.only(left: 16.w),
          child: Image.asset(AppConstants.logoAsset, width: 48.w),
        ),
        title: Text(
          'Senior Home',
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
                  _buildGreeting(profile),
                  SizedBox(height: 24.h),
                  _buildIn(
                    0.2,
                    Row(
                      children: [
                        Expanded(child: _buildBatteryCard(profile)),
                        SizedBox(width: 14.w),
                        Expanded(child: _buildLocationCard(profile)),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  _buildIn(0.35, _buildMedsSection(profile)),
                  SizedBox(height: 24.h),
                  _buildIn(0.45, _buildReminderToggle(profile)),
                  SizedBox(height: 24.h),
                  _buildIn(0.5, _buildPerksShortcut()),
                  SizedBox(height: 24.h),
                  _buildIn(0.6, _buildSosButton()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Entrance & ambience ----------

  Animation<double> _interval(double start, [double end = 1.0]) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Widget _buildIn(double start, Widget child) {
    final end = start + 0.5 <= 1.0 ? start + 0.5 : 1.0;
    final animation = _interval(start, end);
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

  // ---------- Sections ----------

  Widget _buildGreeting(User? profile) {
    final name = (profile?.name ?? '').trim();
    final first = name.isEmpty ? '' : name.split(' ').first;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          first.isEmpty ? greeting : '$greeting, $first',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepSlateBlue,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          _formattedDate(DateTime.now()),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.deepSlateBlue.withValues(alpha: 0.6)),
        ),
        SizedBox(height: 12.h),
        Text(
          'Tap the red button any time you need immediate help. '
          'Your family sees it instantly.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildBatteryCard(User? profile) {
    final level = profile?.batteryLevel ?? 85;
    final color = level <= 20
        ? AppColors.urgentRed
        : level < 50
        ? AppColors.accentOrange
        : AppColors.successGreen;
    return _StatusCard(
      icon: Icons.battery_5_bar_rounded,
      iconColor: color,
      title: 'Battery',
      value: '$level%',
      caption: level <= 20 ? 'Low — please charge' : 'Shared with family',
      onTap: _openSharing,
    );
  }

  Widget _buildLocationCard(User? profile) {
    final sharing = profile?.isLocationSharing ?? true;
    final timestamp = profile?.lastLocationTimestamp;
    return _StatusCard(
      icon: Icons.my_location_rounded,
      iconColor: AppColors.primaryBlue,
      title: 'Location',
      value: sharing ? _relativeTime(timestamp) : 'Sharing off',
      caption: sharing ? 'Family can see you' : 'Turn on to share',
      onTap: _openSharing,
    );
  }

  void _openSharing() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const LiveSharingScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.05),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Widget _buildMedsSection(User? profile) {
    final seniorUid = profile?.uid ?? '';
    final seniorName = profile?.name ?? '';
    if (seniorUid.isEmpty) {
      return const SizedBox.shrink();
    }

    final medsAsync = ref.watch(activeMedsProvider(seniorUid));
    final logsAsync = ref.watch(medLogsProvider(seniorUid));

    return _SectionCard(
      icon: Icons.medication_rounded,
      color: AppColors.primaryBlue,
      title: 'Today\u2019s Medicines',
      action: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (_, _, _) => const MedicineTracker(),
            transitionsBuilder: (_, animation, _, child) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0, 0.05),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                  child: child,
                ),
              );
            },
          ),
        ),
        icon: Icon(Icons.chevron_right_rounded, size: 20.sp),
        label: const Text('Full day'),
      ),
      child: medsAsync.hasError || logsAsync.hasError
          ? _ErrorState(
              message: 'Could not load medicines.',
              onRetry: () => ref.invalidate(activeMedsProvider(seniorUid)),
            )
          : medsAsync.isLoading || logsAsync.isLoading
          ? _MedSkeleton()
          : medsAsync.value == null || (medsAsync.value!.isEmpty)
          ? _EmptyMeds(seniorName: seniorName)
          : _MedList(
              slots: buildTodayPlan(
                medsAsync.value!,
                logsAsync.value ?? const [],
                DateTime.now(),
              ),
              busyKeys: _busySlots,
              onResponse: _recordResponse,
              seniorName: seniorName,
            ),
    );
  }

  Widget _buildSosButton() {
    return Material(
      color: AppColors.urgentRed,
      borderRadius: BorderRadius.circular(24.r),
      elevation: 0,
      child: InkWell(
        onTap: _openSosDispatcher,
        borderRadius: BorderRadius.circular(24.r),
        splashColor: Colors.white24,
        highlightColor: Colors.white12,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 26.h, horizontal: 20.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.urgentRed.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) {
                  return Icon(
                    Icons.sos_rounded,
                    size: 42.sp,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.white.withValues(
                          alpha: 0.4 * _ambient.value,
                        ),
                        blurRadius: 6 + _ambient.value * 6,
                      ),
                    ],
                  );
                },
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SOS',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      'Tap for immediate help',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReminderToggle(User? profile) {
    final enabled = profile?.notificationsEnabled ?? true;
    return _SectionCard(
      icon: Icons.notifications_active_rounded,
      color: AppColors.accentOrange,
      title: 'Medicine reminders',
      action: Switch(
        value: enabled,
        activeThumbColor: AppColors.accentOrange,
        inactiveThumbColor: Colors.grey.shade400,
        onChanged: _toggleReminders,
      ),
      child: Text(
        enabled
            ? 'A reminder pings on your phone at every medicine time.'
            : 'Reminders are off. You\u2019ll only see medicines when you '
                  'open the app.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.deepSlateBlue.withValues(alpha: 0.65),
          height: 1.4,
        ),
      ),
    );
  }

  Future<void> _toggleReminders(bool enabled) async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null) return;
    ref
        .read(authControllerProvider.notifier)
        .updateProfile(profile.copyWith(notificationsEnabled: enabled));
    try {
      await ref
          .read(userRepositoryProvider)
          .updateNotificationPrefs(uid: profile.uid, remindersEnabled: enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the setting right now.'),
          ),
        );
      }
    }
  }

  Widget _buildPerksShortcut() {
    return _SectionCard(
      icon: Icons.card_giftcard_rounded,
      color: AppColors.accentOrange,
      title: 'Senior Perks',
      action: Icon(Icons.chevron_right_rounded, size: 20.sp),
      child: InkWell(
        onTap: _openBenefits,
        borderRadius: BorderRadius.circular(14.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bus, railway, temple & hospital discounts',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 10.h),
              _PerkPills(onTap: _openBenefits),
              SizedBox(height: 6.h),
              Text(
                'Tap to see the schemes you can claim.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Utils ----------

  String _formattedDate(DateTime d) {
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
    return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}'
        ' ${d.year}';
  }

  String _relativeTime(DateTime? t) {
    if (t == null) return 'Waiting…';
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Live now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.caption,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = _SectionCard(
      icon: icon,
      color: iconColor,
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            ),
            child: Text(
              value,
              key: ValueKey(value),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            caption,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24.r),
      child: card,
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.child,
    this.action,
  });

  final IconData icon;
  final Color color;
  final String title;
  final Widget child;
  final Widget? action;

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
              const Spacer(),
              ?action,
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepSlateBlue,
            ),
          ),
          SizedBox(height: 16.h),
          child,
        ],
      ),
    );
  }
}

class _MedList extends StatelessWidget {
  const _MedList({
    required this.slots,
    required this.busyKeys,
    required this.onResponse,
    required this.seniorName,
  });

  final List<MedSlot> slots;
  final Set<String> busyKeys;
  final Future<void> Function(MedSlot, MedicationStatus) onResponse;
  final String seniorName;

  @override
  Widget build(BuildContext context) {
    final taken = slots.where((s) => s.isTaken).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 8.h),
          child: Text(
            '$taken of ${slots.length} doses taken',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        for (var i = 0; i < slots.length; i++) ...[
          _MedRow(
            slot: slots[i],
            isBusy: busyKeys.contains(
              MedicationRepository.logIdFor(
                slots[i].medication.id,
                slots[i].scheduledTime,
              ),
            ),
            onResponse: onResponse,
          ),
          if (i != slots.length - 1) SizedBox(height: 10.h),
        ],
      ],
    );
  }
}

class _MedRow extends StatelessWidget {
  const _MedRow({
    required this.slot,
    required this.isBusy,
    required this.onResponse,
  });

  final MedSlot slot;
  final bool isBusy;
  final Future<void> Function(MedSlot, MedicationStatus) onResponse;

  @override
  Widget build(BuildContext context) {
    final med = slot.medication;
    final status = slot.status;
    return GlassCard(
      padding: EdgeInsets.all(14.w),
      radius: 16,
      shadowAlpha: 0.08,
      tint: status == MedicationStatus.taken
          ? AppColors.successGreen.withValues(alpha: 0.06)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            flex: 2,
            fit: FlexFit.loose,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12.r),
              ),
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  prettyTime(slot.scheduledTime),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryBlue,
                    fontSize: 15.sp,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlateBlue,
                  ),
                ),
                if (med.dosage.isNotEmpty)
                  Text(
                    med.dosage,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
          ),
          if (status == MedicationStatus.taken)
            Flexible(
              flex: 3,
              fit: FlexFit.loose,
              child: _StatusPill(
                text: 'Taken',
                color: AppColors.successGreen,
                icon: Icons.check_circle_rounded,
              ),
            )
          else if (status == MedicationStatus.skipped)
            Flexible(
              flex: 3,
              fit: FlexFit.loose,
              child: _StatusPill(
                text: 'Skipped',
                color: AppColors.accentOrange,
                icon: Icons.remove_circle_outline_rounded,
              ),
            )
          else if (!slot.isPast)
            Flexible(
              flex: 3,
              fit: FlexFit.loose,
              child: _StatusPill(
                text: 'Due soon',
                color: AppColors.primaryBlue,
                icon: Icons.schedule_rounded,
              ),
            )
          else
            Flexible(
              flex: 4,
              fit: FlexFit.loose,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ActionButton(
                        label: isBusy ? '' : 'Take',
                        icon: isBusy ? null : Icons.check_rounded,
                        color: AppColors.successGreen,
                        busy: isBusy,
                        onPressed: () =>
                            onResponse(slot, MedicationStatus.taken),
                      ),
                      SizedBox(width: 8.w),
                      _ActionButton(
                        label: isBusy ? '' : 'Skip',
                        icon: isBusy ? null : Icons.close_rounded,
                        color: AppColors.accentOrange,
                        busy: isBusy,
                        onPressed: () =>
                            onResponse(slot, MedicationStatus.skipped),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.text,
    required this.color,
    required this.icon,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17.sp, color: color),
            SizedBox(width: 4.w),
            Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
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
      height: 38.h,
      child: OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.5)),
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          minimumSize: const Size(0, 0),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
        child: busy
            ? SizedBox(
                width: 16.r,
                height: 16.r,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16.sp),
                      SizedBox(width: 3.w),
                    ],
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _EmptyMeds extends StatelessWidget {
  const _EmptyMeds({required this.seniorName});

  final String seniorName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryBlue.withValues(alpha: 0.1),
            ),
            child: Icon(
              Icons.medication_liquid_rounded,
              color: AppColors.primaryBlue,
              size: 24.sp,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Text(
              'No medicines added yet. Ask ${seniorName.isEmpty ? 'your caregiver' : 'a family member'} '
              'to add them from their app.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++) ...[
          Container(
            height: 64.h,
            decoration: BoxDecoration(
              color: AppColors.backgroundTint,
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
          if (i != 2) SizedBox(height: 10.h),
        ],
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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

/// Compact category chips (Bus / Railway / Temple / Hospital) shown inside
/// the Senior Perks shortcut so the dashboard always surfaces real offers.
class _PerkPills extends StatelessWidget {
  const _PerkPills({required this.onTap});

  final VoidCallback onTap;

  static const _items = <(String, IconData, Color)>[
    (
      'Bus — free travel',
      Icons.directions_bus_rounded,
      AppColors.primaryBlue,
    ),
    ('Railway — 40% off', Icons.train_rounded, AppColors.successGreen),
    (
      'Temple — priority darshan',
      Icons.temple_hindu_rounded,
      AppColors.accentOrange,
    ),
    ('Hospital — free OPD', Icons.local_hospital_rounded, AppColors.urgentRed),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        for (final (label, icon, color) in _items)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12.r),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6.w,
                runSpacing: 2.h,
                children: [
                  Icon(icon, size: 18.sp, color: color),
                  Text(
                    label,
                    softWrap: true,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
