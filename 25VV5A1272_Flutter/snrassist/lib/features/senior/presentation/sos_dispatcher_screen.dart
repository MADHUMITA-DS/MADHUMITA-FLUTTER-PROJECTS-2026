import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/emergency_alert.dart';
import '../../../models/enums.dart';
import '../../../models/geo_coordinate.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import '../../shared/voice_waveform.dart';

/// Screen 07 — Emergency SOS & Voicemail Dispatcher.
/// A 3-second accidental-tap cancellation window that fires a live SOS, then
/// lets the senior "Hold to Record" a voice message straight to their family.
class SosDispatcherScreen extends ConsumerStatefulWidget {
  const SosDispatcherScreen({super.key});

  @override
  ConsumerState<SosDispatcherScreen> createState() => _SosDispatcherScreenState();
}

enum _SosStage { idle, arming, active }

class _SosDispatcherScreenState extends ConsumerState<SosDispatcherScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  late final AnimationController _countdownRing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  _SosStage _stage = _SosStage.idle;
  int _countdown = 3;
  Timer? _countdownTimer;
  bool _firing = false;

  AudioRecorder? _recorder;
  AudioPlayer? _audioPlayer;
  bool _recording = false;
  bool _sendingVoice = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  int _replayPositionMs = 0;
  int _replayDurationMs = 0;
  bool _replaying = false;
  StreamSubscription<Duration>? _replayPosSub;
  StreamSubscription<Duration>? _replayDurSub;
  StreamSubscription<void>? _replayDoneSub;

  String? _activeAlertId;
  String? _lastRecordingPath;
  String? _voiceMemo;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _recordTimer?.cancel();
    _replayPosSub?.cancel();
    _replayDurSub?.cancel();
    _replayDoneSub?.cancel();
    _enter.dispose();
    _ambient.dispose();
    _countdownRing.dispose();
    _recorder?.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  // ---------- SOS flow ----------

  void _startArming() {
    setState(() {
      _stage = _SosStage.arming;
      _countdown = 3;
    });
    _countdownRing
      ..reset()
      ..forward();
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown <= 1) {
        timer.cancel();
        _fireSos();
      } else {
        setState(() => _countdown--);
        _countdownRing
          ..reset()
          ..forward();
      }
    });
  }

  void _cancelArming() {
    _countdownTimer?.cancel();
    _countdownRing.stop();
    setState(() {
      _stage = _SosStage.idle;
      _countdown = 3;
    });
  }

  Future<void> _fireSos() async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null || _firing) return;

    setState(() => _firing = true);
    GeoCoordinate? location;
    try {
      location = await ref.read(deviceStatusServiceProvider).currentLocation();
    } catch (_) {
      location = null;
    }

    final alert = EmergencyAlert(
      id: 'sos_${DateTime.now().millisecondsSinceEpoch}',
      seniorId: profile.uid,
      caregiverIds: profile.linkedUids,
      type: EmergencyAlertType.sosTap,
      location: location,
      timestamp: DateTime.now(),
    );

    try {
      await ref.read(emergencyAlertRepositoryProvider).raiseAlert(alert);
      if (!mounted) return;
      setState(() {
        _activeAlertId = alert.id;
        _stage = _SosStage.active;
        _firing = false;
      });
      _sosAlerted();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _stage = _SosStage.idle;
        _firing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.urgentRed,
          content: Text('Could not send the alert. Please try again.'),
        ),
      );
    }
  }

  Future<void> _sosAlerted() async {
    // Haptic feedback + toast works on top of the state push.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.successGreen,
        content: Text('Help is on the way — your family has been notified.'),
      ),
    );
  }

  // ---------- Voice memo flow ----------

  Future<void> _startRecording() async {
    if (_sendingVoice || _recording) return;

    // Request microphone permission at runtime (Android 6+)
    final status = await Permission.microphone.request();
    if (!status.isGranted || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is needed to record.'),
          ),
        );
      }
      return;
    }

    final recorder = _recorder ??= AudioRecorder();
    final allowed = await recorder.hasPermission();
    if (!allowed || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is needed to record.'),
          ),
        );
      }
      return;
    }
    final path = '${Directory.systemTemp.path}'
        '/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    try {
      await recorder.start(const RecordConfig(), path: path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not start recording. Please try again.'),
          ),
        );
      }
      return;
    }
    setState(() {
      _recording = true;
      _recordSeconds = 0;
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    if (!_recording) return;
    setState(() => _recording = false);

    String? path;
    try {
      path = await _recorder?.stop();
    } catch (_) {
      path = null;
    }
    if (path == null || path.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recording failed. Please try again.')),
        );
      }
      return;
    }
    _lastRecordingPath = path;
    await _sendVoiceMemo();
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    if (!_recording) return;
    setState(() => _recording = false);
    try {
      await _recorder?.cancel();
    } catch (_) {
      // Nothing to clean up on the native side.
    }
  }

  Future<void> _sendVoiceMemo() async {
    final profile = ref.read(authControllerProvider).profile;
    final file = _lastRecordingPath == null ? null : File(_lastRecordingPath!);
    if (profile == null || file == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save recording. Please try again.'),
          ),
        );
      }
      return;
    }

    setState(() => _sendingVoice = true);
    try {
      final alertId = _activeAlertId ??
          'voice_${DateTime.now().millisecondsSinceEpoch}';
      final memo = await ref
          .read(voiceMemoRepositoryProvider)
          .encodeVoiceMemo(file: file, uid: profile.uid);

      if (_activeAlertId != null) {
        await ref
            .read(emergencyAlertRepositoryProvider)
            .attachVoiceMemo(alertId: alertId, base64: memo);
      } else {
        GeoCoordinate? location;
        try {
          location =
              await ref.read(deviceStatusServiceProvider).currentLocation();
        } catch (_) {
          location = null;
        }
        await ref.read(emergencyAlertRepositoryProvider).raiseAlert(
              EmergencyAlert(
                id: alertId,
                seniorId: profile.uid,
                caregiverIds: profile.linkedUids,
                type: EmergencyAlertType.voiceMessage,
                location: location,
                voiceBase64: memo,
                timestamp: DateTime.now(),
              ),
            );
        _activeAlertId = alertId;
      }

      if (!mounted) return;
      setState(() {
        _voiceMemo = memo;
        _sendingVoice = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.successGreen,
          content: Text('Voice message sent to your family.'),
        ),
      );
    } catch (e) {
      debugPrint('Voice memo send failed: $e');
      if (!mounted) return;
      setState(() => _sendingVoice = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not send the voice message: ${e.toString().contains('storage') ? 'storage permission denied. Deploy storage rules.' : 'Try again.'}'),
        ),
      );
    }
  }

  Future<void> _replayLast() async {
    final path = _lastRecordingPath;
    if (path == null) return;

    _replayPosSub?.cancel();
    _replayDurSub?.cancel();
    _replayDoneSub?.cancel();
    await _audioPlayer?.dispose();

    final player = AudioPlayer();
    _audioPlayer = player;
    _replayPosSub = player.onPositionChanged.listen((pos) {
      if (mounted) {
        setState(() {
          _replayPositionMs = pos.inMilliseconds;
          _replaying = true;
        });
      }
    });
    _replayDurSub = player.onDurationChanged.listen((dur) {
      if (mounted) {
        setState(() => _replayDurationMs = dur.inMilliseconds);
      }
    });
    _replayDoneSub = player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _replaying = false;
          _replayPositionMs = 0;
        });
      }
    });

    try {
      if (_replaying) {
        await player.stop();
        if (mounted) {
          setState(() {
            _replaying = false;
            _replayPositionMs = 0;
          });
        }
        return;
      }
      await player.play(DeviceFileSource(path));
      if (mounted) setState(() => _replaying = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play the message.')),
        );
      }
    }
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Emergency',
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
            child: _stage == _SosStage.arming
                ? _buildArming()
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                    child: _stage == _SosStage.active
                        ? _buildActive()
                        : _buildIdle(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdle() {
    final profile = ref.watch(currentProfileProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildIn(0.1, _Header(profile: profile)),
        SizedBox(height: 24.h),
        _buildIn(0.2, _buildSosButton()),
        SizedBox(height: 24.h),
        _buildIn(0.35, _buildVoiceMemoCard()),
      ],
    );
  }

  Widget _buildActive() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildIn(0.05, _SentCard(voiceMemo: _voiceMemo, onHear: _replayLast)),
        SizedBox(height: 24.h),
        _buildIn(0.2, _buildVoiceMemoCard()),
        SizedBox(height: 24.h),
        _buildIn(0.35, _roundedButton()),
      ],
    );
  }

  Widget _buildSosButton() {
    return Material(
      color: AppColors.urgentRed,
      borderRadius: BorderRadius.circular(24.r),
      child: InkWell(
        onTap: _startArming,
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
                    size: 46.sp,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color:
                            Colors.white.withValues(alpha: 0.4 * _ambient.value),
                        blurRadius: 6 + _ambient.value * 6,
                      ),
                    ],
                  );
                },
              ),
              SizedBox(width: 18.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Press for SOS',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'You get 3 seconds to cancel',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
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

  Widget _buildVoiceMemoCard() {
    return _SectionCard(
      icon: Icons.graphic_eq_rounded,
      color: AppColors.primaryBlue,
      title: 'Record a voice message',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _recording
                ? 'Recording… keep holding the microphone.'
                : 'Hold the microphone, speak, and release when you are done. '
                    'Your message goes straight to your family.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                  height: 1.4,
                ),
          ),
          SizedBox(height: 20.h),
          Center(child: _buildMicButton()),
          if (_voiceMemo != null) ...[
            SizedBox(height: 16.h),
            Center(child: _buildVoiceSentPill()),
          ],
        ],
      ),
    );
  }

  Widget _buildMicButton() {
    if (_recording) {
      return GestureDetector(
        onTapUp: (_) => _stopRecording(),
        onTapCancel: _cancelRecording,
        child: AnimatedBuilder(
          animation: _ambient,
          builder: (context, _) {
            final pulse = 0.5 + 0.5 * _ambient.value;
            return Column(
              children: [
                Container(
                  width: 120.w,
                  height: 120.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.urgentRed,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.urgentRed
                            .withValues(alpha: 0.25 + pulse * 0.35),
                        blurRadius: 12 + pulse * 22,
                        spreadRadius: 2 + pulse * 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.mic_rounded,
                    size: 52.sp,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  _formatSeconds(_recordSeconds),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.urgentRed,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            );
          },
        ),
      );
    }

    return GestureDetector(
      onTapDown: (_) => _startRecording(),
      onTapUp: (_) => _stopRecording(),
      onTapCancel: _cancelRecording,
      child: _sendingVoice
          ? Container(
              width: 120.w,
              height: 120.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryBlue.withValues(alpha: 0.12),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: 32.r,
                height: 32.r,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primaryBlue,
                ),
              ),
            )
          : Container(
              width: 120.w,
              height: 120.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryBlue,
                    AppColors.primaryBlue.withValues(alpha: 0.82),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(Icons.mic_rounded, size: 52.sp, color: Colors.white),
            ),
    );
  }

  Widget _buildVoiceSentPill() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.successGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 16.sp, color: AppColors.successGreen),
                SizedBox(width: 6.w),
                Text(
                  'Sent to family',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.successGreen,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.fromLTRB(6.w, 8.h, 14.w, 8.h),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _replayLast,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _replaying
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_rounded,
                  color: AppColors.primaryBlue,
                  size: 30.sp,
                ),
              ),
              SizedBox(width: 2.w),
              Expanded(
                child: VoiceWaveform(
                  positionMs: _replayPositionMs,
                  durationMs: _replayDurationMs,
                  seed: _lastRecordingPath?.hashCode ?? 0,
                  color: AppColors.primaryBlue,
                  height: 30,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildArming() {
    return Column(
      children: [
        const Spacer(),
        Text(
          'Sending help alert…',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.deepSlateBlue,
                fontWeight: FontWeight.w700,
              ),
        ),
        SizedBox(height: 40.h),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.7, end: 1.0),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 200.w,
                height: 200.w,
                child: AnimatedBuilder(
                  animation: _countdownRing,
                  builder: (context, _) => CircularProgressIndicator(
                    value: _countdownRing.value,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    color: AppColors.urgentRed,
                    backgroundColor: AppColors.urgentRed.withValues(alpha: 0.12),
                  ),
                ),
              ),
              Text(
                '$_countdown',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 72.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.urgentRed,
                    ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24.h),
        Text(
          'Tap cancel if this was an accident.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.65),
                height: 1.4,
              ),
        ),
        SizedBox(height: 32.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: FilledButton.icon(
            onPressed: _cancelArming,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cardSurface,
              foregroundColor: AppColors.urgentRed,
              side: BorderSide(
                color: AppColors.urgentRed.withValues(alpha: 0.6),
              ),
              minimumSize: Size.fromHeight(64.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18.r),
              ),
            ),
            icon: Icon(Icons.cancel_rounded, size: 28.sp),
            label: const Text('Cancel'),
          ),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _roundedButton() {
    return FilledButton.icon(
      onPressed: () => Navigator.of(context).maybePop(),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        minimumSize: Size.fromHeight(56.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
      ),
      icon: const Icon(Icons.check_rounded),
      label: const Text('I understand'),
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
    return GlassBackdrop(animation: _ambient);
  }

  String _formatSeconds(int s) => s < 60
      ? '00:${s.toString().padLeft(2, '0')}'
      : '${(s ~/ 60).toString().padLeft(2, '0')}:'
          '${(s % 60).toString().padLeft(2, '0')}';
}

// ---------- Stateless pieces ----------

class _Header extends StatelessWidget {
  const _Header({required this.profile});

  final User? profile;

  @override
  Widget build(BuildContext context) {
    final name = (profile?.name ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.isEmpty ? 'Need urgent help?' : 'Need urgent help, ${name.split(' ').first}?',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepSlateBlue,
              ),
        ),
        SizedBox(height: 6.h),
        Text(
          'In a real emergency, press the red button. Your family is told '
          'right away along with your location.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
                height: 1.4,
              ),
        ),
      ],
    );
  }
}

class _SentCard extends StatelessWidget {
  const _SentCard({required this.voiceMemo, required this.onHear});

  final String? voiceMemo;
  final VoidCallback onHear;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: EdgeInsets.all(16.w),
      radius: 16,
      child: Column(
        children: [
          Container(
            width: 72.w,
            height: 72.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.successGreen.withValues(alpha: 0.12),
            ),
            child: Icon(
              Icons.check_circle_rounded,
              size: 42.sp,
              color: AppColors.successGreen,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Help is on the way',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepSlateBlue,
                ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Your SOS has been sent to your family.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                  height: 1.4,
                ),
          ),
          if (voiceMemo != null) ...[
            SizedBox(height: 12.h),
            GestureDetector(
              onTap: onHear,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.successGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_circle_rounded,
                        size: 18.sp, color: AppColors.successGreen),
                    SizedBox(width: 6.w),
                    Text(
                      'Hear voice message',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.successGreen,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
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