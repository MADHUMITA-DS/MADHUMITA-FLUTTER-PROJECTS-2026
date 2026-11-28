import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/geo_coordinate.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';
import 'caregiver_senior_detail.dart';

/// Screen 10 — Senior Live Map & Telemetry.
/// A full-view, live "map" with one pin per linked senior, positioned from
/// their last-known coordinates. Battery health drives pin colour, an
/// ambient pulse shows who is sharing live, and a telemetry card surfaces the
/// selected senior's battery, recency and location. Works without a Maps API
/// key by rendering an in-app canvas.
class CaregiverLiveMapScreen extends ConsumerStatefulWidget {
  const CaregiverLiveMapScreen({super.key, this.focusSeniorUid});

  /// When set, this senior is pre-selected on open.
  final String? focusSeniorUid;

  @override
  ConsumerState<CaregiverLiveMapScreen> createState() =>
      _CaregiverLiveMapScreenState();
}

class _CaregiverLiveMapScreenState extends ConsumerState<CaregiverLiveMapScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  String? _focusUid;

  @override
  void dispose() {
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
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
          'Live Map',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepSlateBlue,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(linkedSeniorsProvider(linkedUids)),
            tooltip: 'Refresh',
            icon: Icon(Icons.refresh_rounded, color: AppColors.primaryBlue),
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildDecorations(),
          SafeArea(child: _buildBody(linkedUids)),
        ],
      ),
    );
  }

  Widget _buildBody(List<String> linkedUids) {
    if (linkedUids.isEmpty) {
      return _MessagePanel(
        icon: Icons.map_rounded,
        color: AppColors.accentOrange,
        title: 'No seniors linked yet',
        message:
            'Add the person you care for, then their live location '
            'appears here on the map.',
      );
    }

    final seniorsAsync = ref.watch(linkedSeniorsProvider(linkedUids));
    final seniors = seniorsAsync.value ?? const <User>[];
    final positioned = seniors
        .where((s) => s.isLocationSharing && s.lastLocation != null)
        .toList();
    final lowBattery = seniors.where((s) => s.batteryLevel <= 20).length;

    if (_focusUid == null && seniors.isNotEmpty) {
      if (widget.focusSeniorUid != null &&
          positioned.any((s) => s.uid == widget.focusSeniorUid)) {
        _focusUid = widget.focusSeniorUid;
      } else {
        _focusUid = (positioned.isNotEmpty ? positioned : seniors).first.uid;
      }
    }

    final focus = seniors.firstWhere(
      (s) => s.uid == _focusUid,
      orElse: () => seniors.isNotEmpty ? seniors.first : const User(uid: ''),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final mapHeight = constraints.maxHeight >= 560 ? 340.h : 300.h;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (seniorsAsync.hasError)
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
                  child: _InlineNote(
                    message: 'Could not refresh live status.',
                    onRetry: () =>
                        ref.invalidate(linkedSeniorsProvider(linkedUids)),
                  ),
                )
              else if (seniorsAsync.isLoading)
                Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 0),
                  child: _loadingBar(),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Where everyone is now',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepSlateBlue,
                                ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            positioned.isEmpty
                                ? 'No live beacons yet.'
                                : '${positioned.length} of ${seniors.length} sharing '
                                      'their location.',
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
                    if (lowBattery > 0)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.urgentRed.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.battery_alert_rounded,
                              size: 18.sp,
                              color: AppColors.urgentRed,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              '$lowBattery low',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.urgentRed,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                height: mapHeight,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: _buildMapCard(seniors),
                ),
              ),
              SizedBox(height: 16.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: focus.uid.isEmpty
                    ? const SizedBox.shrink()
                    : _buildTelemetryCard(focus),
              ),
              SizedBox(height: 32.h),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMapCard(List<User> seniors) {
    final located = seniors
        .where((s) => s.isLocationSharing && s.lastLocation != null)
        .toList();

    return GlassCard(
      padding: EdgeInsets.all(14.w),
      radius: 18,
      child: Stack(
        children: [
          // Animated map canvas.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ambient,
              builder: (context, _) => CustomPaint(
                painter: _MapCanvasPainter(
                  phase: _ambient.value,
                  color: AppColors.primaryBlue.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          // Compass chip.
          Positioned(
            top: 14.h,
            right: 14.w,
            child: IgnorePointer(
              child: Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.explore_rounded,
                  size: 20.sp,
                  color: AppColors.deepSlateBlue,
                ),
              ),
            ),
          ),
          // Pins.
          if (located.isEmpty)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_off_rounded,
                    size: 40.sp,
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.3),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Waiting for a live beacon…',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    for (final senior in located)
                      _buildPin(senior, constraints.biggest, seniors.length),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPin(User senior, Size size, int total) {
    final pos = _project(senior.lastLocation!, size, total);
    final selected = senior.uid == _focusUid;
    final color = _pinColor(senior.batteryLevel);
    final sharing = senior.isLocationSharing;

    return Positioned(
      left: pos.dx - 20.w,
      top: pos.dy - 20.w,
      child: GestureDetector(
        onTap: () => setState(() => _focusUid = senior.uid),
        child: AnimatedBuilder(
          animation: _ambient,
          builder: (context, _) {
            final pulse = sharing ? 0.55 + 0.45 * _ambient.value : 0.4;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  width: selected ? 44.w : 38.w,
                  height: selected ? 44.w : 38.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(
                      color: Colors.white,
                      width: selected ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(
                          alpha: sharing ? 0.3 + pulse * 0.4 : 0.25,
                        ),
                        blurRadius: 6 + pulse * 10,
                        spreadRadius: sharing ? pulse * 3 : 1,
                      ),
                    ],
                  ),
                  child: Icon(
                    sharing ? Icons.person_rounded : Icons.person_off_rounded,
                    size: selected ? 24.sp : 20.sp,
                    color: Colors.white,
                  ),
                ),
                if (selected) ...[
                  SizedBox(height: 4.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepSlateBlue,
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      _shortName(senior.name),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTelemetryCard(User senior) {
    final loc = senior.lastLocation;
    final batteryColor = _pinColor(senior.batteryLevel);

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                      batteryColor.withValues(alpha: 0.22),
                      batteryColor.withValues(alpha: 0.07),
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initial(senior.name),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: batteryColor,
                  ),
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senior.name.isEmpty ? 'Your senior' : senior.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepSlateBlue,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Container(
                          width: 8.r,
                          height: 8.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: senior.isLocationSharing
                                ? AppColors.successGreen
                                : AppColors.deepSlateBlue.withValues(
                                    alpha: 0.3,
                                  ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            senior.isLocationSharing
                                ? 'Sharing live location'
                                : 'Location sharing is off',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.deepSlateBlue.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: _TelemetryMetric(
                  icon: Icons.battery_5_bar_rounded,
                  iconColor: batteryColor,
                  label: 'Battery',
                  value: '${senior.batteryLevel}%',
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _TelemetryMetric(
                  icon: Icons.schedule_rounded,
                  iconColor: AppColors.primaryBlue,
                  label: 'Last update',
                  value: _relativeTime(senior.lastLocationTimestamp),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _TelemetryMetric(
                  icon: Icons.my_location_rounded,
                  iconColor: loc == null ? Colors.grey : AppColors.primaryBlue,
                  label: 'Location',
                  value: loc == null
                      ? '—'
                      : '${loc.latitude.toStringAsFixed(3)}, '
                            '${loc.longitude.toStringAsFixed(3)}',
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          SizedBox(
            height: 48.h,
            child: OutlinedButton.icon(
              onPressed: () => _openSeniorDetail(senior),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: BorderSide(
                  color: AppColors.primaryBlue.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              icon: const Icon(Icons.person_rounded),
              label: const Text('View full details'),
            ),
          ),
        ],
      ),
    );
  }

  void _openSeniorDetail(User senior) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => CaregiverSeniorDetail(senior: senior),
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

  // ---------- Projection & helpers ----------

  /// Projects a coordinate into the map box. Keeps pins inside the rounded
  /// card with padding, focusing the bounding box of the live beacons.
  Offset _project(GeoCoordinate coord, Size size, int total) {
    const pad = 0.15;
    double minLat = coord.latitude, maxLat = coord.latitude;
    double minLng = coord.longitude, maxLng = coord.longitude;

    final seniors =
        ref
            .read(
              linkedSeniorsProvider(
                ref.read(authControllerProvider).profile?.linkedUids ??
                    const [],
              ),
            )
            .value ??
        const <User>[];

    for (final s in seniors) {
      final l = s.lastLocation;
      if (l == null || !s.isLocationSharing) continue;
      minLat = math.min(minLat, l.latitude);
      maxLat = math.max(maxLat, l.latitude);
      minLng = math.min(minLng, l.longitude);
      maxLng = math.max(maxLng, l.longitude);
    }

    var latSpan = maxLat - minLat;
    var lngSpan = maxLng - minLng;
    if (latSpan < 0.004) latSpan = 0.004;
    if (lngSpan < 0.004) lngSpan = 0.004;
    minLat -= latSpan * pad;
    maxLat += latSpan * pad;
    minLng -= lngSpan * pad;
    maxLng += lngSpan * pad;

    final x = (coord.longitude - minLng) / (maxLng - minLng);
    final y = 1 - (coord.latitude - minLat) / (maxLat - minLat);
    final edgeX = math.min(22.0, size.width / 2);
    final edgeY = math.min(22.0, size.height / 2);
    return Offset(
      (x * size.width).clamp(edgeX, size.width - edgeX),
      (y * size.height).clamp(edgeY, size.height - edgeY),
    );
  }

  Color _pinColor(int battery) => battery <= 20
      ? AppColors.urgentRed
      : battery < 50
      ? AppColors.accentOrange
      : AppColors.successGreen;

  String _initial(String name) =>
      name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  String _shortName(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts.first;
    return '${parts.first} ${parts.last.isEmpty ? '' : parts.last[0]}.';
  }

  String _relativeTime(DateTime? t) {
    if (t == null) return 'Waiting…';
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Widget _loadingBar() {
    return Container(
      height: 64.h,
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
    );
  }

  // ---------- Decorations ----------

  Widget _buildDecorations() {
    return GlassBackdrop(animation: _ambient);
  }
}

/// Draws a calm, map-like backdrop: soft grid, a couple of sweeping
/// "roads" and a faint location ring that breathes with [phase].
class _MapCanvasPainter extends CustomPainter {
  _MapCanvasPainter({required this.phase, required this.color});

  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / 10;
    if (!(cell > 0) || size.isEmpty) return;
    final grid = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..strokeWidth = 1;

    for (var x = 0.0; x <= size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y <= size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final road = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    final path1 = Path()
      ..moveTo(-size.width * 0.1, size.height * 0.55)
      ..cubicTo(
        size.width * 0.2,
        size.height * 0.3,
        size.width * 0.55,
        size.height * 0.75,
        size.width * 1.1,
        size.height * 0.45,
      );
    final path2 = Path()
      ..moveTo(size.width * 0.3, -20)
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.3,
        size.width * 0.4,
        size.height * 0.7,
        size.width * 0.75,
        size.height + 20,
      );
    canvas.drawPath(path1, road);
    canvas.drawPath(path2, road);

    final ring = Paint()
      ..color = color.withValues(alpha: 0.10 + 0.08 * phase)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final center = Offset(size.width * 0.6, size.height * 0.4);
    final ringRadius = 30 + phase * 46;
    canvas.drawCircle(center, ringRadius, ring);
    canvas.drawCircle(center, ringRadius * 0.35, ring);
  }

  @override
  bool shouldRepaint(_MapCanvasPainter old) => old.phase != phase;
}

class _TelemetryMetric extends StatelessWidget {
  const _TelemetryMetric({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.backgroundTint.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.grey.shade200.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.sp, color: iconColor),
          SizedBox(height: 6.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepSlateBlue,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
            ),
          ),
        ],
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
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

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
          ],
        ),
      ),
    );
  }
}

class _InlineNote extends StatelessWidget {
  const _InlineNote({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.urgentRed.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.urgentRed.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.urgentRed.withValues(alpha: 0.9)),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
