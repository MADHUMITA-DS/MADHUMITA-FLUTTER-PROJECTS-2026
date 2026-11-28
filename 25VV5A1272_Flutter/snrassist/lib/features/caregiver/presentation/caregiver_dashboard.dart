import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/emergency_alert.dart';
import '../../../models/medication.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/med_plan.dart';
import 'alerts_hub_screen.dart';
import 'caregiver_live_map_screen.dart';
import 'caregiver_senior_detail.dart';

class CaregiverDashboard extends ConsumerStatefulWidget {
  const CaregiverDashboard({super.key});

  @override
  ConsumerState<CaregiverDashboard> createState() => _CaregiverDashboardState();
}

class _CaregiverDashboardState extends ConsumerState<CaregiverDashboard>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).profile;
    final inbox = ref.watch(caregiverInboxProvider).value ?? const <EmergencyAlert>[];
    final openCount = inbox.where((a) => !a.isResolved).length;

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
          'Caregiver Hub',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        actions: [
          IconButton(
            onPressed: _openMap,
            tooltip: 'Live map',
            icon: Icon(
              Icons.map_rounded,
              color: AppColors.deepSlateBlue,
              size: 24.sp,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: _InboxButton(onTap: _openInbox, count: openCount),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(caregiverActiveAlertsProvider);
                ref.invalidate(linkedSeniorsProvider(profile?.linkedUids ?? const []));
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildGreeting(profile),
                    SizedBox(height: 24.h),
                    _buildIn(0.2, _buildAlertsBanner()),
                    SizedBox(height: 20.h),
                    _buildIn(0.3, _buildSeniorsSection(profile)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Entrance & ambience ----------

  Animation<double> _interval(double start) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(start, start + 0.5, curve: Curves.easeOutCubic),
    );
  }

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

  // ---------- Sections ----------

  Widget _buildGreeting(User? profile) {
    final name = (profile?.name ?? '').trim();
    final first = name.split(' ').first;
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
          'Here\u2019s how everyone is doing right now.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              ),
        ),
      ],
    );
  }

  Widget _buildAlertsBanner() {
    final alertAsync = ref.watch(caregiverActiveAlertsProvider);
    final alerts = alertAsync.value ?? const <EmergencyAlert>[];
    if (alerts.isEmpty) return const SizedBox.shrink();

    return Material(
      color: AppColors.urgentRed,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: () => _openFirstAlert(alerts.first),
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.urgentRed.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) => Icon(
                  Icons.notification_important_rounded,
                  size: 30.sp,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  '${alerts.length} open alert${alerts.length == 1 ? '' : 's'} '
                  'needs your attention.',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.white, size: 26.sp),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeniorsSection(User? profile) {
    final linkedUids = profile?.linkedUids ?? const <String>[];
    final seniorAsync = ref.watch(linkedSeniorsProvider(linkedUids));

    if (linkedUids.isEmpty) {
      return _EmptyState(
        title: 'No seniors linked yet',
        message: 'Add the person you care for to see their battery, location '
            'and meds here.',
        icon: Icons.person_add_alt_1_rounded,
        color: AppColors.accentOrange,
      );
    }

    if (seniorAsync.hasError) {
      return _ErrorState(
        message: 'Could not load your seniors.',
        onRetry: () => ref.invalidate(linkedSeniorsProvider(linkedUids)),
      );
    }

    if (seniorAsync.isLoading) {
      return Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            Container(
              height: 140.h,
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ],
      );
    }

    final seniors = seniorAsync.value ?? const <User>[];
    if (seniors.isEmpty) {
      return _EmptyState(
        title: 'No seniors linked yet',
        message: 'Add the person you care for from your profile screen.',
        icon: Icons.person_add_alt_1_rounded,
        color: AppColors.accentOrange,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your circle',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: 4.h),
        Text(
          '${seniors.length} senior${seniors.length == 1 ? '' : 's'} — tap '
          'for full details.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              ),
        ),
        SizedBox(height: 16.h),
        for (var i = 0; i < seniors.length; i++) ...[
          _SeniorCard(senior: seniors[i], onTap: () => _openSenior(seniors[i])),
          if (i != seniors.length - 1) SizedBox(height: 14.h),
        ],
      ],
    );
  }

  void _openSenior(User senior) {
    Navigator.of(context).push(
      _routeBuilder((_) => CaregiverSeniorDetail(senior: senior)),
    );
  }

  void _openMap() {
    Navigator.of(context).push(_routeBuilder((_) => const CaregiverLiveMapScreen()));
  }

  void _openInbox() {
    Navigator.of(context).push(_routeBuilder((_) => const AlertsHubScreen()));
  }

  Route<void> _routeBuilder(Widget Function(BuildContext) page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, _, _) => page(context),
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
    );
  }

  void _openFirstAlert(EmergencyAlert alert) {
    final seniorAsync = ref.read(linkedSeniorsProvider(
      ref.read(authControllerProvider).profile?.linkedUids ?? const [],
    ));
    final senior = seniorAsync.value?.firstWhere(
      (s) => s.uid == alert.seniorId,
      orElse: () => User(uid: alert.seniorId, name: 'Your senior'),
    );
    if (senior != null) _openSenior(senior);
  }
}

class _InboxButton extends StatelessWidget {
  const _InboxButton({required this.onTap, required this.count});

  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onTap,
          tooltip: 'Alerts inbox',
          icon: Icon(
            Icons.notifications_rounded,
            color: AppColors.deepSlateBlue,
            size: 24.sp,
          ),
        ),
        if (count > 0)
          Positioned(
            top: 4.h,
            right: 0,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: AppColors.urgentRed,
                borderRadius: BorderRadius.circular(9.r),
                border: Border.all(color: AppColors.backgroundTint, width: 1.5),
              ),
              constraints: BoxConstraints(minWidth: 18.w),
              alignment: Alignment.center,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.sp,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SeniorCard extends ConsumerWidget {
  const _SeniorCard({required this.senior, required this.onTap});

  final User senior;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final battery = senior.batteryLevel;
    final batteryColor = battery <= 20
        ? AppColors.urgentRed
        : battery < 50
            ? AppColors.accentOrange
            : AppColors.successGreen;

    final statusChip = _medStatusChip(context, ref);

    return GlassCard(
      padding: EdgeInsets.all(18.w),
      radius: 24,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
              Row(
                children: [
                  Container(
                    width: 52.w,
                    height: 52.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryBlue.withValues(alpha: 0.18),
                          AppColors.primaryBlue.withValues(alpha: 0.06),
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 26.sp,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          senior.name.isEmpty ? 'Your senior' : senior.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepSlateBlue,
                              ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          senior.isLocationSharing
                              ? _locationCaption(senior)
                              : 'Location sharing is off',
                          maxLines: 2,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color:
                                    AppColors.deepSlateBlue.withValues(alpha: 0.6),
                              ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.battery_5_bar_rounded,
                            size: 20.sp,
                            color: batteryColor,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            '$battery%',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: batteryColor,
                                ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Row(
                        children: [
                          Icon(
                            senior.isLocationSharing
                                ? Icons.my_location_rounded
                                : Icons.location_off_rounded,
                            size: 16.sp,
                            color: AppColors.primaryBlue,
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18.sp,
                            color: AppColors.deepSlateBlue.withValues(alpha: 0.3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              if (statusChip != null) ...[
                SizedBox(height: 12.h),
                statusChip,
              ],
            ],
          ),
    );
  }

  /// A compact "immediate medication status" chip: today's next dose, a missed
  /// count, or all-caught-up. Waits on the live plan so it always reflects
  /// what the senior recorded.
  Widget? _medStatusChip(BuildContext context, WidgetRef ref) {
    final medsAsync = ref.watch(activeMedsProvider(senior.uid));
    final logsAsync = ref.watch(medLogsProvider(senior.uid));
    final meds = medsAsync.value ?? const <Medication>[];
    if (meds.isEmpty || logsAsync.isLoading) return null;

    final now = DateTime.now();
    final slots = buildTodayPlan(meds, logsAsync.value ?? const [], now);

    final missed = slots
        .where((s) => !s.scheduledTime.isAfter(now) && s.isPending)
        .length;
    MedSlot? next;
    for (final s in slots) {
      if (s.scheduledTime.isAfter(now)) {
        next = s;
        break;
      }
    }

    String label;
    Color color;
    IconData icon;
    if (missed > 0) {
      label = missed == 1 ? '1 dose to answer' : '$missed doses awaiting answer';
      color = AppColors.urgentRed;
      icon = Icons.error_rounded;
    } else if (next != null) {
      label = 'Next ${prettyTime(next.scheduledTime)}';
      color = AppColors.accentOrange;
      icon = Icons.schedule_rounded;
    } else if (slots.isNotEmpty) {
      label = 'All doses answered today';
      color = AppColors.successGreen;
      icon = Icons.check_circle_rounded;
    } else {
      return null;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16.sp, color: color),
          SizedBox(width: 5.w),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  String _locationCaption(User senior) {
    final t = senior.lastLocationTimestamp;
    if (t == null) return 'Waiting for location…';
    final diff = DateTime.now().difference(t);
    String ago;
    if (diff.inMinutes < 1) {
      ago = 'now';
    } else if (diff.inMinutes < 60) {
      ago = '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      ago = '${diff.inHours}h ago';
    } else {
      ago = '${diff.inDays}d ago';
    }
    final loc = senior.lastLocation;
    if (loc == null) return 'Location updated $ago';
    return '${loc.latitude.toStringAsFixed(3)}, '
        '${loc.longitude.toStringAsFixed(3)} \u00b7 $ago';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 32.sp, color: color),
          ),
          SizedBox(height: 14.h),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepSlateBlue,
                ),
          ),
          SizedBox(height: 6.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                  height: 1.4,
                ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.urgentRed.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.urgentRed.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.urgentRed.withValues(alpha: 0.9),
                  ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}