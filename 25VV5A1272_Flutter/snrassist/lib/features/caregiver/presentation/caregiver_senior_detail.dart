import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/emergency_alert.dart';
import '../../../models/enums.dart';
import '../../../models/medication.dart';
import '../../../models/medication_log.dart';
import '../../../models/user.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/med_plan.dart';
import 'adherence_analytics_screen.dart';
import 'caregiver_live_map_screen.dart';
import 'med_management_hub.dart';

/// Caregiver's full view of one senior: live battery & location, today's med
/// plan (read-only) and alert history with quick resolve.
class CaregiverSeniorDetail extends ConsumerStatefulWidget {
  const CaregiverSeniorDetail({super.key, required this.senior});

  final User senior;

  @override
  ConsumerState<CaregiverSeniorDetail> createState() =>
      _CaregiverSeniorDetailState();
}

class _CaregiverSeniorDetailState extends ConsumerState<CaregiverSeniorDetail>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  final Set<String> _resolving = {};

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seniorUid = widget.senior.uid;
    final live = ref.watch(watchUserProvider(seniorUid));
    final senior = live.value ?? widget.senior;

    final medsAsync = ref.watch(activeMedsProvider(seniorUid));
    final logsAsync = ref.watch(medLogsProvider(seniorUid));
    final alertsAsync = ref.watch(seniorAlertsHistoryProvider(seniorUid));

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          senior.name.isEmpty ? 'Senior' : senior.name,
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
                  _buildIn(
                    0.1,
                    Row(
                      children: [
                        Expanded(child: _buildBatteryCard(senior)),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => _openLiveMap(senior),
                            child: _buildLocationCard(senior),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24.h),
                  _buildIn(0.15, _buildInsightsCard(senior)),
                  SizedBox(height: 24.h),
                  _buildIn(
                    0.25,
                    _buildMedsSection(
                      seniorUid: seniorUid,
                      medsAsync: medsAsync,
                      logsAsync: logsAsync,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  _buildIn(
                    0.4,
                    _buildAlertsSection(
                      seniorUid: seniorUid,
                      alertsAsync: alertsAsync,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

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

  Widget _buildBatteryCard(User senior) {
    final level = senior.batteryLevel;
    final color = level <= 20
        ? AppColors.urgentRed
        : level < 50
        ? AppColors.accentOrange
        : AppColors.successGreen;
    return _DetailCard(
      icon: Icons.battery_5_bar_rounded,
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$level%',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepSlateBlue,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            level <= 20 ? 'Charge soon' : 'Healthy',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(User senior) {
    final loc = senior.lastLocation;
    final t = senior.lastLocationTimestamp;
    return _DetailCard(
      icon: Icons.my_location_rounded,
      color: AppColors.primaryBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc == null
                ? '—'
                : '${loc.latitude.toStringAsFixed(4)}, '
                      '${loc.longitude.toStringAsFixed(4)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepSlateBlue,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            t == null ? 'No location yet' : 'Updated ${_relative(t)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCard(User senior) {
    final seniorUid = senior.uid;
    final medsAsync = ref.watch(activeMedsProvider(seniorUid));
    final logsAsync = ref.watch(medLogsProvider(seniorUid));

    Widget trailing = Icon(
      Icons.chevron_right_rounded,
      size: 22.sp,
      color: AppColors.deepSlateBlue,
    );
    if (medsAsync.isLoading || logsAsync.isLoading) {
      trailing = SizedBox(
        width: 18.r,
        height: 18.r,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.accentOrange,
        ),
      );
    }

    return Material(
      color: AppColors.cardSurface,
      borderRadius: BorderRadius.circular(24.r),
      child: InkWell(
        onTap: () => _openAnalytics(senior),
        borderRadius: BorderRadius.circular(24.r),
        splashColor: AppColors.accentOrange.withValues(alpha: 0.08),
        highlightColor: AppColors.accentOrange.withValues(alpha: 0.04),
        child: Container(
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppColors.accentOrange.withValues(alpha: 0.07),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.accentOrange.withValues(alpha: 0.3),
                      AppColors.accentOrange.withValues(alpha: 0.1),
                    ],
                  ),
                ),
                child: Icon(
                  Icons.insights_rounded,
                  size: 24.sp,
                  color: AppColors.accentOrange,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Health insights',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepSlateBlue,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      _adherenceCaption(seniorUid, medsAsync, logsAsync),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  String _adherenceCaption(
    String seniorUid,
    AsyncValue<List<Medication>> medsAsync,
    AsyncValue<List<MedicationLog>> logsAsync,
  ) {
    if (medsAsync.isLoading || logsAsync.isLoading) return 'Loading…';
    final meds = medsAsync.value ?? const <Medication>[];
    final logs = logsAsync.value ?? const <MedicationLog>[];
    if (meds.isEmpty) {
      return 'Add medicines to start tracking adherence.';
    }
    final total = logs.length;
    final taken = logs.where((l) => l.status == MedicationStatus.taken).length;
    if (total == 0) return 'No doses logged yet.';
    final pct = (taken / total * 100).round();
    return '$pct% of logged doses taken \u00b7 $taken of $total';
  }

  void _openLiveMap(User senior) {
    Navigator.of(context).push(
      _routeBuilder((_) => CaregiverLiveMapScreen(focusSeniorUid: senior.uid)),
    );
  }

  void _openAnalytics(User senior) {
    Navigator.of(context)
        .push(_routeBuilder((_) => AdherenceAnalyticsScreen(senior: senior)));
  }

  Route<void> _routeBuilder(Widget Function(BuildContext) page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, _, _) => page(context),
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
    );
  }

  Widget _buildMedsSection({
    required String seniorUid,
    required AsyncValue<List<Medication>> medsAsync,
    required AsyncValue<List<MedicationLog>> logsAsync,
  }) {
    return _DetailCard(
      icon: Icons.medication_rounded,
      color: AppColors.primaryBlue,
      action: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (_, _, _) =>
                MedicationManagementHub(senior: widget.senior),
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
        icon: Icon(Icons.chevron_right_rounded, size: 18.sp),
        label: const Text('Manage'),
      ),
      child: medsAsync.hasError
          ? _ErrorNote(
              message: 'Could not load medicines.',
              onRetry: () => ref.invalidate(activeMedsProvider(seniorUid)),
            )
          : medsAsync.isLoading || logsAsync.isLoading
          ? Text(
              'Loading…',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              ),
            )
          : medsAsync.value == null || (medsAsync.value ?? const []).isEmpty
          ? Text(
              'No medicines set up for today.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
              ),
            )
          : _PlanSummary(
              slots: buildTodayPlan(
                medsAsync.value!,
                logsAsync.value ?? const [],
                DateTime.now(),
              ),
            ),
    );
  }

  Widget _buildAlertsSection({
    required String seniorUid,
    required AsyncValue<List<EmergencyAlert>> alertsAsync,
  }) {
    final alerts = alertsAsync.value ?? const <EmergencyAlert>[];
    return _DetailCard(
      icon: Icons.notifications_rounded,
      color: AlertType.colorFor(EmergencyAlertType.sosTap),
      child: alerts.isEmpty
          ? Text(
              'No alerts yet. You\u2019ll see SOS, missed-medicine and '
              'low-battery alerts here.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                height: 1.4,
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < alerts.length; i++) ...[
                  _AlertTile(
                    alert: alerts[i],
                    busy: _resolving.contains(alerts[i].id),
                    onResolve: () => _resolve(alerts[i].id),
                  ),
                  if (i != alerts.length - 1) SizedBox(height: 8.h),
                ],
              ],
            ),
    );
  }

  Future<void> _resolve(String alertId) async {
    setState(() => _resolving.add(alertId));
    try {
      await ref.read(emergencyAlertRepositoryProvider).resolveAlert(alertId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not resolve right now.')));
      }
    }
    if (mounted) setState(() => _resolving.remove(alertId));
  }

  String _relative(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.color,
    required this.child,
    this.action,
  });

  final IconData icon;
  final Color color;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.all(18.w),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 20.sp, color: color),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  _labelFor(icon),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlateBlue,
                  ),
                ),
              ),
              if (action != null) ...[SizedBox(width: 8.w), action!],
            ],
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }

  String _labelFor(IconData icon) {
    if (icon == Icons.battery_5_bar_rounded) return 'Battery';
    if (icon == Icons.my_location_rounded) return 'Location';
    if (icon == Icons.medication_rounded) return 'Medicines today';
    if (icon == Icons.notifications_rounded) return 'Alerts';
    return '';
  }
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.slots});

  final List<MedSlot> slots;

  @override
  Widget build(BuildContext context) {
    final takenCount = slots.where((s) => s.isTaken).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$takenCount of ${slots.length} doses taken',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 10.h),
        for (var i = 0; i < slots.length; i++) ...[
          Row(
            children: [
              Container(
                width: 58.w,
                padding: EdgeInsets.symmetric(vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  prettyTime(slots[i].scheduledTime),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  slots[i].medication.name,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.deepSlateBlue),
                ),
              ),
              _planStatusPill(context, slots[i]),
            ],
          ),
          if (i != slots.length - 1) SizedBox(height: 8.h),
        ],
      ],
    );
  }

  Widget _planStatusPill(BuildContext context, MedSlot slot) {
    final (color, label, icon) = switch (slot.status) {
      MedicationStatus.taken => (
        AppColors.successGreen,
        'Taken',
        Icons.check_circle_rounded,
      ),
      MedicationStatus.skipped => (
        AppColors.accentOrange,
        'Skipped',
        Icons.remove_circle_outline_rounded,
      ),
      MedicationStatus.pending => (
        AppColors.primaryBlue,
        slot.isPast ? 'Missed' : 'Due',
        Icons.schedule_rounded,
      ),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18.sp, color: color),
        SizedBox(width: 4.w),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.alert,
    required this.busy,
    required this.onResolve,
  });

  final EmergencyAlert alert;
  final bool busy;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final color = AlertType.colorFor(alert.type);
    final icon = AlertType.iconFor(alert.type);
    final base64 = alert.voiceBase64;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
            children: [
              Icon(icon, size: 22.sp, color: color),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AlertType.labelFor(alert.type),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepSlateBlue,
                      ),
                    ),
                    Text(
                      _timeLabel(alert.timestamp),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              if ((base64?.isNotEmpty ?? false))
                _VoiceHearButton(base64: base64!, color: color),
              if (!alert.isResolved)
                TextButton(
                  onPressed: busy ? null : onResolve,
                  child: busy
                      ? SizedBox(
                          width: 16.r,
                          height: 16.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.successGreen,
                          ),
                        )
                      : Text('Resolve'),
                )
              else
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.successGreen,
                  size: 20.sp,
                ),
            ],
          ),
    );
  }

  String _timeLabel(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message, required this.onRetry});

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

/// Small presentational helper mapping alert kinds to colours/icons/labels.
abstract final class AlertType {
  static Color colorFor(EmergencyAlertType type) => switch (type) {
    EmergencyAlertType.sosTap => AppColors.urgentRed,
    EmergencyAlertType.voiceMessage => AppColors.accentOrange,
    EmergencyAlertType.lowBattery => AppColors.accentOrange,
    EmergencyAlertType.medMissed => AppColors.primaryBlue,
  };

  static IconData iconFor(EmergencyAlertType type) => switch (type) {
    EmergencyAlertType.sosTap => Icons.sos_rounded,
    EmergencyAlertType.voiceMessage => Icons.mic_rounded,
    EmergencyAlertType.lowBattery => Icons.battery_alert_rounded,
    EmergencyAlertType.medMissed => Icons.medication_rounded,
  };

  static String labelFor(EmergencyAlertType type) => switch (type) {
    EmergencyAlertType.sosTap => 'SOS alert',
    EmergencyAlertType.voiceMessage => 'Voice message',
    EmergencyAlertType.lowBattery => 'Low battery',
    EmergencyAlertType.medMissed => 'Medicine missed',
  };
}

class _VoiceHearButton extends StatefulWidget {
  const _VoiceHearButton({required this.base64, required this.color});
  final String base64;
  final Color color;
  @override
  State<_VoiceHearButton> createState() => _VoiceHearButtonState();
}

class _VoiceHearButtonState extends State<_VoiceHearButton> {
  late final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  File? _tmp;

  @override
  void dispose() {
    _player.dispose();
    _tmp = null; // OS cleans /tmp periodically
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    try {
      _tmp ??= File(
          '${(await Directory.systemTemp.createTemp('v')).path}/memo.m4a');
      await _tmp!.writeAsBytes(base64Decode(widget.base64), flush: true);
      await _player.play(DeviceFileSource(_tmp!.path));
      if (mounted) setState(() => _playing = true);
      _player.onPlayerComplete.first.then((_) {
        if (mounted) setState(() => _playing = false);
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: _toggle,
      tooltip: 'Hear voice message',
      icon: Icon(
        _playing ? Icons.stop_circle_rounded : Icons.play_circle_rounded,
        color: widget.color,
        size: 22.sp,
      ),
    );
  }
}
