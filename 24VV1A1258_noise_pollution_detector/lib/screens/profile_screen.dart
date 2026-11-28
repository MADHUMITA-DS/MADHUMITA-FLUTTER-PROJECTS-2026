import 'dart:async';

import 'package:flutter/material.dart';
import '../main.dart';
import '../models/noise_measurement.dart';
import '../repositories/measurement_repository.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/statistic_card.dart';
import 'auth_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String userName;

  const ProfileScreen({super.key, this.userName = 'NoiseGuard User'});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<NoiseMeasurement> measurements = [];
  bool isLoading = true;
  String? errorMessage;
  bool isBackendHealthy = false;
  int unsyncedCount = 0;
  String? userEmail;
  bool isGuest = true;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSession());
    unawaited(fetchProfileData());
  }

  Future<void> _loadSession() async {
    final user = await SessionService.getUser();
    final guest = await SessionService.isGuest();
    if (!mounted) return;
    setState(() {
      userEmail = user?['email']?.toString();
      isGuest = guest;
    });
  }

  Future<void> fetchProfileData() async {
    if (!mounted) return;
    setState(() {
      isLoading = measurements.isEmpty;
      errorMessage = null;
    });

    try {
      final list = await MeasurementRepository.instance.getLocalMeasurements();
      final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
      final healthy = await ApiService.checkHealth();

      if (!mounted) return;
      setState(() {
        measurements = list;
        unsyncedCount = unsynced;
        isBackendHealthy = healthy;
        isLoading = false;
      });

      unawaited(_backgroundSync());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
        isBackendHealthy = false;
      });
    }
  }

  Future<void> _backgroundSync() async {
    await MeasurementRepository.instance.sync();
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
    final healthy = await ApiService.checkHealth();
    if (!mounted) return;
    setState(() {
      measurements = list;
      unsyncedCount = unsynced;
      isBackendHealthy = healthy;
    });
  }

  double get averageDb {
    if (measurements.isEmpty) return 0.0;
    final sum = measurements.fold(0.0, (acc, m) => acc + m.decibel);
    return sum / measurements.length;
  }

  double get maxDb {
    if (measurements.isEmpty) return 0.0;
    return measurements.fold(
      0.0,
      (max, m) => m.decibel > max ? m.decibel : max,
    );
  }

  double get totalMonitoringMinutes {
    final totalSeconds = measurements.fold(
      0,
      (acc, m) => acc + (m.duration ?? 5),
    );
    return totalSeconds / 60.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('User Profile & Settings'),
        actions: [
          IconButton(
            onPressed: fetchProfileData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchProfileData,
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // User Card Header
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  border: Border.all(color: AppColors.darkBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.accent],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.4),
                                blurRadius: 15,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person_rounded,
                              size: 46,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: isBackendHealthy
                                ? AppColors.success
                                : AppColors.error,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.darkSurface,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            isBackendHealthy ? Icons.check : Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.userName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimaryDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (userEmail != null)
                      Text(
                        userEmail!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      isGuest
                          ? 'Guest mode • Offline-first storage'
                          : 'Signed in • v1.0.0',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryDark.withValues(
                          alpha: 0.8,
                        ),
                      ),
                    ),
                    if (unsyncedCount > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        '$unsyncedCount reading(s) pending sync',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Activity Overview Title
              const Text(
                'Acoustic Activity Overview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),

              const SizedBox(height: 12),

              if (isLoading)
                const SkeletonCardList(itemCount: 2)
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: StatisticCard(
                        title: 'Total Samples',
                        value: '${measurements.length}',
                        icon: Icons.history_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatisticCard(
                        title: 'Avg. Noise',
                        value: '${averageDb.toStringAsFixed(1)} dB',
                        icon: Icons.analytics_rounded,
                        color: AppColors.getNoiseColor(averageDb),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatisticCard(
                        title: 'Highest Level',
                        value: '${maxDb.toStringAsFixed(1)} dB',
                        icon: Icons.graphic_eq_rounded,
                        color: AppColors.getNoiseColor(maxDb),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatisticCard(
                        title: 'Monitoring Time',
                        value: '${totalMonitoringMinutes.toStringAsFixed(1)}m',
                        icon: Icons.timer_outlined,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 28),

              // Settings & Info
              const Text(
                'Preferences & Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),

              const SizedBox(height: 12),

              _settingTile(
                icon: Icons.sensors_rounded,
                title: 'Microphone & Audio Input',
                subtitle: 'Check device microphone permission status',
                onTap: () => _showDialog(
                  'Microphone Input',
                  'NoiseGuard uses your system audio input device to calculate real-time decibel (dB SPL) sound levels.',
                ),
              ),

              _settingTile(
                icon: Icons.tune_rounded,
                title: 'Monitoring & Sync Settings',
                subtitle: 'API address, calibration offset, location tagging',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                  unawaited(fetchProfileData());
                },
              ),

              _settingTile(
                icon: Icons.description_rounded,
                title: 'Reports & CSV Export',
                subtitle: 'Daily, weekly and monthly acoustic summaries',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportsScreen()),
                  );
                },
              ),

              _settingTile(
                icon: Icons.dns_rounded,
                title: 'Backend API Server',
                subtitle: SettingsService.instance.apiBaseUrl,
                trailingText: isBackendHealthy ? 'CONNECTED' : 'OFFLINE',
                trailingColor: isBackendHealthy
                    ? AppColors.success
                    : AppColors.error,
                onTap: fetchProfileData,
              ),

              _settingTile(
                icon: Icons.storage_rounded,
                title: 'Database Architecture',
                subtitle: 'SQLite cache + MySQL (noise_guard.measurements)',
                onTap: () => _showDialog(
                  'Database Integration',
                  'Readings are written to the on-device SQLite database first. When the API is reachable they are synced to MySQL through the Node.js backend. $unsyncedCount reading(s) are currently pending.',
                ),
              ),

              _settingTile(
                icon: Icons.info_outline_rounded,
                title: 'About NoiseGuard',
                subtitle: 'Version 1.0.0',
                onTap: () => _showDialog(
                  'About NoiseGuard',
                  'NoiseGuard monitors environmental acoustic noise with live decibel analysis, local history, analytics and CSV reports. Measurements are not a calibrated replacement for a certified sound level meter.',
                ),
              ),

              const SizedBox(height: 28),

              if (isGuest) ...[
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final loggedIn = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AuthScreen(isLogin: true),
                        ),
                      );
                      if (loggedIn == true) {
                        await _loadSession();
                        await fetchProfileData();
                      }
                    },
                    icon: const Icon(Icons.login_rounded, size: 20),
                    label: const Text('SIGN IN / CREATE ACCOUNT'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryCoral,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Logout / Guest Reset Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await SessionService.clear();
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NoiseGuardShell(),
                      ),
                      (route) => false,
                    );
                  },
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  label: Text(
                    isGuest ? 'RESET GUEST SESSION' : 'LOGOUT / RETURN TO GUEST HOME',
                    style: const TextStyle(color: AppColors.error),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.error),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    String? trailingText,
    Color? trailingColor,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.primaryLight, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimaryDark,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondaryDark,
          ),
        ),
        trailing: trailingText != null
            ? Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (trailingColor ?? AppColors.primary).withValues(
                    alpha: 0.18,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (trailingColor ?? AppColors.primary).withValues(
                      alpha: 0.4,
                    ),
                  ),
                ),
                child: Text(
                  trailingText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: trailingColor ?? AppColors.primary,
                  ),
                ),
              )
            : const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondaryDark,
              ),
      ),
    );
  }

  void _showDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: Text(
          title,
          style: const TextStyle(color: AppColors.textPrimaryDark),
        ),
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textSecondaryDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
