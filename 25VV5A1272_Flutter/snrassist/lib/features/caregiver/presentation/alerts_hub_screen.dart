import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/emergency_alert.dart';
import '../../../models/enums.dart';
import '../../../models/user.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/voice_waveform.dart';

/// Screen 12 — Alerts & Emergency Voice Message Hub.
/// A caregiver inbox of every alert across linked seniors, with quick filters,
/// one-tap resolve and streaming playback of emergency voice messages.
class AlertsHubScreen extends ConsumerStatefulWidget {
  const AlertsHubScreen({super.key});

  @override
  ConsumerState<AlertsHubScreen> createState() => _AlertsHubScreenState();
}

class _AlertsHubScreenState extends ConsumerState<AlertsHubScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  EmergencyAlertType? _filter;
  final AudioPlayer _player = AudioPlayer();
  String? _playingId;
  int _positionMs = 0;
  int _durationMs = 0;
  StreamSubscription<void>? _completionSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  @override
  void initState() {
    super.initState();
    _completionSub = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playingId = null;
          _positionMs = 0;
          _durationMs = 0;
        });
      }
    });
    _positionSub = _player.onPositionChanged.listen((pos) {
      if (mounted) {
        setState(() => _positionMs = pos.inMilliseconds);
      }
    });
    _durationSub = _player.onDurationChanged.listen((dur) {
      if (mounted) {
        setState(() => _durationMs = dur.inMilliseconds);
      }
    });
  }

  @override
  void dispose() {
    _completionSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.dispose();
    _enter.dispose();
    super.dispose();
  }

  Future<void> _togglePlay(EmergencyAlert alert) async {
    final base64 = alert.voiceBase64;
    if (base64 == null || base64.isEmpty) return;

    if (_playingId == alert.id) {
      await _player.stop();
      if (mounted) {
        setState(() {
          _playingId = null;
          _positionMs = 0;
          _durationMs = 0;
        });
      }
      return;
    }

    try {
      final bytes = base64Decode(base64);
      final dir = await Directory.systemTemp.createTemp('snrassist_memo');
      final file = File('${dir.path}/memo.m4a');
      await file.writeAsBytes(bytes, flush: true);
      await _player.stop();
      setState(() {
        _playingId = null;
        _positionMs = 0;
        _durationMs = 0;
      });
      await _player.play(DeviceFileSource(file.path));
      if (mounted) setState(() => _playingId = alert.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play this message.')),
        );
      }
    }
  }

  Future<void> _resolve(String alertId) async {
    try {
      await ref.read(emergencyAlertRepositoryProvider).resolveAlert(alertId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not resolve right now.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final linkedUids = profile?.linkedUids ?? const <String>[];

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Alerts Inbox',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
                  child: _buildIn(0.1, const _Header()),
                ),
                SizedBox(height: 12.h),
                _buildIn(0.2, _buildFilterChips()),
                SizedBox(height: 8.h),
                Expanded(child: _buildIn(0.3, _buildInbox(linkedUids))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final types = <EmergencyAlertType?>[
      null,
      EmergencyAlertType.sosTap,
      EmergencyAlertType.voiceMessage,
      EmergencyAlertType.lowBattery,
      EmergencyAlertType.medMissed,
    ];
    return SizedBox(
      height: 44.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: types.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final type = types[index];
          final selected = _filter == type;
          final color = type == null
              ? AppColors.primaryBlue
              : AlertHubType.colorFor(type);
          final icon = type == null
              ? Icons.all_inbox_rounded
              : AlertHubType.iconFor(type);
          final label = type == null
              ? 'All'
              : '${AlertHubType.labelFor(type)} (${_countFor(type)})';
          return GestureDetector(
            onTap: () => setState(() => _filter = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? color : AppColors.cardSurface,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(
                  color: selected ? color : Colors.grey.shade300,
                  width: 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18.sp, color: selected ? Colors.white : color),
                  SizedBox(width: 6.w),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: selected ? Colors.white : AppColors.deepSlateBlue,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  int _countFor(EmergencyAlertType type) {
    final inbox = ref.read(caregiverInboxProvider).value ?? const [];
    return inbox.where((a) => a.type == type).length;
  }

  Widget _buildInbox(List<String> linkedUids) {
    final inbox = ref.watch(caregiverInboxProvider);
    final seniorsAsync = ref.watch(linkedSeniorsProvider(linkedUids));
    final nameOf = <String, String>{
      for (final s in seniorsAsync.value ?? const <User>[])
        s.uid: s.name.isEmpty ? 'Your senior' : s.name,
    };

    return inbox.when(
      loading: () => const _LoadingState(),
      error: (_, _) => _MessagePanel(
        icon: Icons.cloud_off_rounded,
        color: AppColors.urgentRed,
        title: 'Could not load alerts',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(caregiverInboxProvider),
      ),
      data: (alerts) {
        final filtered = _filter == null
            ? alerts
            : alerts.where((a) => a.type == _filter).toList();
        if (alerts.isEmpty) {
          return const _MessagePanel(
            icon: Icons.notifications_off_rounded,
            color: AppColors.primaryBlue,
            title: 'All clear',
            message: 'No alerts yet. SOS, voice messages, low-battery and '
                'missed-medicine alerts will land here.',
          );
        }
        if (filtered.isEmpty) {
          return const _MessagePanel(
            icon: Icons.filter_alt_off_rounded,
            color: AppColors.primaryBlue,
            title: 'Nothing here',
            message: 'No alerts of this type yet.',
          );
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
          itemCount: filtered.length,
          separatorBuilder: (_, _) => SizedBox(height: 10.h),
          itemBuilder: (context, index) => _AlertCard(
            alert: filtered[index],
            seniorName: nameOf[filtered[index].seniorId] ?? '',
            playing: _playingId == filtered[index].id,
            positionMs: _playingId == filtered[index].id ? _positionMs : 0,
            durationMs: _playingId == filtered[index].id ? _durationMs : 0,
            onPlay: () => _togglePlay(filtered[index]),
            onResolve: () => _resolve(filtered[index].id),
          ),
        );
      },
    );
  }

  // ---------- Decorations ----------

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
    return GlassBackdrop();
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Everything that needs you',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Voice messages, SOS alerts and battery warnings across '
          'everyone you care for.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                height: 1.4,
              ),
        ),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.seniorName,
    required this.playing,
    this.positionMs = 0,
    this.durationMs = 0,
    required this.onPlay,
    required this.onResolve,
  });

  final EmergencyAlert alert;
  final String seniorName;
  final bool playing;
  final int positionMs;
  final int durationMs;
  final VoidCallback onPlay;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final color = AlertHubType.colorFor(alert.type);
    final icon = AlertHubType.iconFor(alert.type);
    final hasAudio = alert.voiceBase64?.isNotEmpty ?? false;

    return GlassCard(
      padding: EdgeInsets.all(16.w),
      radius: 20,
      borderColor: alert.isResolved
          ? Colors.grey.shade300
          : color.withValues(alpha: 0.45),
      shadowAlpha: alert.isResolved ? 0.04 : 0.1,
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 22.sp, color: color),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          seniorName.isEmpty
                              ? AlertHubType.labelFor(alert.type)
                              : '$seniorName \u00b7 '
                                  '${AlertHubType.labelFor(alert.type)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepSlateBlue,
                              ),
                        ),
                      ),
                      if (!alert.isResolved)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.urgentRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            'OPEN',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.urgentRed,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    _timeLabel(alert.timestamp),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
                        ),
                  ),
                  if (alert.location != null)
                    Padding(
                      padding: EdgeInsets.only(top: 3.h),
                      child: Row(
                        children: [
                          Icon(
                            Icons.place_rounded,
                            size: 14.sp,
                            color: AppColors.primaryBlue,
                          ),
                          SizedBox(width: 4.w),
                          Expanded(
                            child: Text(
                              '${alert.location!.latitude.toStringAsFixed(4)}, '
                                  '${alert.location!.longitude.toStringAsFixed(4)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.primaryBlue,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (hasAudio) ...[
                    SizedBox(height: 10.h),
                    _AudioControl(
                      playing: playing,
                      positionMs: positionMs,
                      durationMs: durationMs,
                      seed: alert.id.hashCode,
                      onPlay: onPlay,
                      color: color,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 10.w),
            if (!alert.isResolved)
              Column(
                children: [
                  IconButton(
                    onPressed: onResolve,
                    tooltip: 'Resolve alert',
                    icon: Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.successGreen,
                      size: 26.sp,
                    ),
                  ),
                ],
              ),
          ],
        ),
    );
  }

  String _timeLabel(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _AudioControl extends StatelessWidget {
  const _AudioControl({
    required this.playing,
    required this.onPlay,
    required this.color,
    this.positionMs = 0,
    this.durationMs = 0,
    this.seed = 0,
  });

  final bool playing;
  final VoidCallback onPlay;
  final Color color;
  final int positionMs;
  final int durationMs;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(6.w, 8.h, 12.w, 8.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPlay,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              playing ? Icons.stop_circle_rounded : Icons.play_circle_rounded,
              color: color,
              size: 30.sp,
            ),
          ),
          SizedBox(width: 2.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VoiceWaveform(
                  positionMs: positionMs,
                  durationMs: durationMs,
                  seed: seed,
                  color: color,
                  height: 30,
                ),
                SizedBox(height: 2.h),
                Text(
                  playing ? 'Playing voice message' : 'Voice message',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w600,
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

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 32.h),
      itemCount: 4,
      separatorBuilder: (_, _) => SizedBox(height: 10.h),
      itemBuilder: (_, _) => Container(
        height: 96.h,
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: Colors.grey.shade200),
        ),
      ),
    );
  }
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 36.sp, color: color),
            ),
            SizedBox(height: 16.h),
            Text(
              title,
              textAlign: TextAlign.center,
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
            if (onRetry != null) ...[
              SizedBox(height: 10.h),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Alert visuals reused by the hub (mirrors AlertType in senior detail but
/// lives with the hub so the hub never depends on a private class).
abstract final class AlertHubType {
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
        EmergencyAlertType.sosTap => 'SOS',
        EmergencyAlertType.voiceMessage => 'Voice message',
        EmergencyAlertType.lowBattery => 'Low battery',
        EmergencyAlertType.medMissed => 'Medicine missed',
      };
}