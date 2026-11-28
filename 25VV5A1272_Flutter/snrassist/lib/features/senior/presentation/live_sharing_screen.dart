import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/enums.dart';
import '../../../models/user.dart';
import '../../../providers/auth_controller.dart';
import '../../../providers/dashboard_providers.dart';
import '../../shared/glass_card.dart';

/// Screen 06 — Live Location & Battery Sharing View.
/// A calm, senior-friendly status page showing whether location sharing is
/// active, the device battery, and the family members who can see these
/// live updates.
class LiveSharingScreen extends ConsumerStatefulWidget {
  const LiveSharingScreen({super.key});

  @override
  ConsumerState<LiveSharingScreen> createState() => _LiveSharingScreenState();
}

class _LiveSharingScreenState extends ConsumerState<LiveSharingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  Timer? _syncTimer;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoEnableSharing();
      _syncStatus();
      _syncTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _syncStatus(),
      );
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  /// Sharing is on by default so family always sees the senior's status —
  /// the senior never has to remember to share. It only turns off if they
  /// explicitly disable it.
  Future<void> _autoEnableSharing() async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null || !profile.isSenior) return;
    if (!profile.isLocationSharing) {
      try {
        await ref
            .read(userRepositoryProvider)
            .updateLiveStatus(uid: profile.uid, isLocationSharing: true);
      } catch (_) {
        // Non-fatal — offline or rules-blocked; the toggle still reflects the
        // user's true state and the next 30s tick retries the full sync.
      }
    }
  }

  /// Pushes the freshest battery + location up to Firestore so the family
  /// sees real-time values while this screen is open.
  Future<void> _syncStatus() async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null || !profile.isSenior) return;

    setState(() => _syncing = true);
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
      // Silent: auto-sync retries on the next tick, so no snackbar spam when
      // the device is offline.
    }
    if (mounted) setState(() => _syncing = false);
  }

  Future<void> _setSharing(bool enabled) async {
    final profile = ref.read(authControllerProvider).profile;
    if (profile == null) return;

    try {
      // When re-enabling, refresh the location too so family sees a fresh
      // beacon immediately.
      if (enabled) await _syncStatus();
      await ref
          .read(userRepositoryProvider)
          .updateLiveStatus(uid: profile.uid, isLocationSharing: enabled);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save that change. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    if (profile == null) {
      return Scaffold(
        backgroundColor: AppColors.backgroundTint,
        body: Center(child: Text('Please sign in to view sharing.')),
      );
    }
    final liveAsync = ref.watch(watchUserProvider(profile.uid));
    final senior = liveAsync.value ?? profile;

    return Scaffold(
      backgroundColor: AppColors.backgroundTint,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundTint,
        elevation: 0,
        title: Text(
          'Sharing',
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
                  _buildIn(0.1, _Header(senior: senior)),
                  SizedBox(height: 20.h),
                  _buildIn(0.2, _buildSharingCard(senior)),
                  SizedBox(height: 20.h),
                  _buildIn(0.3, _buildStatusRow(senior)),
                  SizedBox(height: 20.h),
                  _buildIn(0.4, _buildContactsSection(senior)),
                ],
              ),
            ),
          ),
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
    return GlassBackdrop();
  }

  // ---------- Sections ----------

  Widget _buildSharingCard(User senior) {
    final sharing = senior.isLocationSharing;
    return _SectionCard(
      icon: sharing ? Icons.location_on_rounded : Icons.location_off_rounded,
      color: sharing ? AppColors.successGreen : AppColors.deepSlateBlue,
      title: sharing ? 'Live location is on' : 'Live location is off',
      trailing: AnimatedBuilder(
        animation: _ambient,
        builder: (context, _) {
          return Switch(
            value: sharing,
            activeTrackColor: AppColors.successGreen,
            activeThumbColor: Colors.white,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.deepSlateBlue.withValues(alpha: 0.3),
            onChanged: (v) => _setSharing(v),
          );
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedBuilder(
            animation: _ambient,
            builder: (context, _) {
              final pulse = sharing ? 0.55 + 0.45 * _ambient.value : 0.4;
              return Row(
                children: [
                  Container(
                    width: 10.r,
                    height: 10.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: sharing
                          ? AppColors.successGreen
                          : AppColors.deepSlateBlue.withValues(alpha: 0.3),
                      boxShadow: sharing
                          ? [
                              BoxShadow(
                                color: AppColors.successGreen.withValues(
                                  alpha: 0.3 + pulse * 0.4,
                                ),
                                blurRadius: 4 + pulse * 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      sharing
                          ? 'Your family can see where you are and how your '
                                'battery is doing.'
                          : 'Your location is private right now. Turn it on '
                                'any time to let family check on you.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.deepSlateBlue.withValues(
                          alpha: sharing ? 0.75 : 0.7,
                        ),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) {
                  return Icon(
                    _syncing
                        ? Icons.sync_rounded
                        : Icons.auto_awesome_rounded,
                    size: 18.sp,
                    color: _syncing
                        ? AppColors.primaryBlue
                        : AppColors.successGreen.withValues(alpha: 0.8),
                  );
                },
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  _syncing
                      ? 'Updating your status…'
                      : 'Status updates automatically every 30 seconds',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(User senior) {
    final battery = senior.batteryLevel;
    final batteryColor = battery <= 20
        ? AppColors.urgentRed
        : battery < 50
        ? AppColors.accentOrange
        : AppColors.successGreen;
    final updated = senior.lastLocationTimestamp;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Keeping them in the loop',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        SizedBox(height: 4.h),
        Text(
          'What your family sees on their screen.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.deepSlateBlue.withValues(alpha: 0.6)),
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.battery_5_bar_rounded,
                iconColor: batteryColor,
                label: 'Battery',
                value: '$battery%',
                caption: battery <= 20 ? 'Needs charging' : 'Doing fine',
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: _MetricCard(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.primaryBlue,
                label: 'Last update',
                value: _relativeTime(updated),
                caption: senior.isLocationSharing
                    ? 'Shared automatically'
                    : 'Sharing paused',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContactsSection(User senior) {
    final linkedUids = senior.linkedUids;
    final contactsAsync = ref.watch(linkedCaregiversProvider(linkedUids));

    if (linkedUids.isEmpty) {
      return _EmptyContacts(
        icon: Icons.person_add_alt_1_rounded,
        color: AppColors.accentOrange,
        title: 'No family connected yet',
        message:
            'Ask a family member to link with you from their app. When they '
            'do, they will be able to see your status here.',
      );
    }

    if (contactsAsync.hasError) {
      return _ErrorNote(
        message: 'Could not load your family.',
        onRetry: () => ref.invalidate(linkedCaregiversProvider(linkedUids)),
      );
    }

    if (contactsAsync.isLoading) {
      return Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            Container(
              height: 88.h,
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
            ),
            SizedBox(height: 12.h),
          ],
        ],
      );
    }

    final contacts = contactsAsync.value ?? const <User>[];
    if (contacts.isEmpty) {
      return _EmptyContacts(
        icon: Icons.person_off_rounded,
        color: AppColors.accentOrange,
        title: 'No family found',
        message:
            'We could not find your linked family. They will appear here '
            'once connected.',
      );
    }

    return _SectionCard(
      icon: Icons.family_restroom_rounded,
      color: AppColors.accentOrange,
      title: 'Your family',
      child: Column(
        children: [
          for (var i = 0; i < contacts.length; i++) ...[
            _ContactCard(
              contact: contacts[i],
              sharingOn: senior.isLocationSharing,
            ),
            if (i != contacts.length - 1) SizedBox(height: 12.h),
          ],
        ],
      ),
    );
  }

  // ---------- Utils ----------

  String _relativeTime(DateTime? t) {
    if (t == null) return 'Waiting…';
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Live now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.senior});

  final User senior;

  @override
  Widget build(BuildContext context) {
    final name = senior.name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hello${name.isEmpty ? '' : ', $name'}',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepSlateBlue,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          'This screen shows what your family can see about you — '
          'battery, location and when you last updated.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.deepSlateBlue.withValues(alpha: 0.6),
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final Widget child;
  final Widget? trailing;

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
              ?trailing,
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.1),
            ),
            child: Icon(icon, size: 20.sp, color: iconColor),
          ),
          SizedBox(height: 10.h),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepSlateBlue,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.deepSlateBlue.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.contact, required this.sharingOn});

  final User contact;
  final bool sharingOn;

  @override
  Widget build(BuildContext context) {
    final name = contact.name.isEmpty ? 'Family member' : contact.name;
    final subtitle = contact.role == UserRole.caregiver
        ? 'Caregiver'
        : (contact.role == UserRole.senior ? 'Senior' : 'Contact');
    return GlassCard(
      padding: EdgeInsets.zero,
      radius: 20,
      borderColor: sharingOn
          ? AppColors.primaryBlue.withValues(alpha: 0.4)
          : Colors.grey.shade300,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.accentOrange.withValues(alpha: 0.22),
                  AppColors.accentOrange.withValues(alpha: 0.07),
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.accentOrange,
              ),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlateBlue,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  contact.phone.isNotEmpty
                      ? '$subtitle \u00b7 ${contact.phone}'
                      : subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.deepSlateBlue.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color:
                    (sharingOn
                            ? AppColors.successGreen
                            : AppColors.deepSlateBlue)
                        .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    sharingOn
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    size: 14.sp,
                    color: sharingOn
                        ? AppColors.successGreen
                        : AppColors.deepSlateBlue.withValues(alpha: 0.5),
                  ),
                  SizedBox(width: 4.w),
                  Flexible(
                    child: Text(
                      sharingOn ? 'Can see you' : 'Hidden',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: sharingOn
                            ? AppColors.successGreen
                            : AppColors.deepSlateBlue.withValues(alpha: 0.5),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _EmptyContacts extends StatelessWidget {
  const _EmptyContacts({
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

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message, required this.onRetry});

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
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.urgentRed.withValues(alpha: 0.9)),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
