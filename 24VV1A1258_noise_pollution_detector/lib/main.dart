import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'models/environmental_reading.dart';
import 'models/noise_measurement.dart';
import 'repositories/measurement_repository.dart';
import 'screens/alerts_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/detection_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/introduction_screen.dart';
import 'screens/main_container.dart';
import 'screens/monitor_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/radiation_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vibration_screen.dart';
import 'services/noise_service.dart';
import 'services/radiation_service.dart';
import 'services/session_service.dart';
import 'services/settings_service.dart';
import 'services/vibration_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/noise_classifier.dart';
import 'widgets/animated_noise_gauge.dart';
import 'widgets/audio_waveform_visualizer.dart';
import 'widgets/environmental_chart_card.dart';
import 'widgets/measurement_card.dart';
import 'widgets/noise_gaurd_sidebar.dart';
import 'widgets/noise_status_badge.dart';
import 'widgets/noise_status_card.dart';
import 'widgets/sensor_category_card.dart';
import 'widgets/statistic_card.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.instance.init();
  runApp(const NoiseGuardApp());
}

class NoiseGuardApp extends StatelessWidget {
  const NoiseGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Noise Gaurd - Environmental Shield Pro',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light, // Default to mandatory Warm Ivory & Coral
      home: const NoiseGuardShell(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/intro': (context) => const IntroductionScreen(),
        '/auth': (context) => const AuthScreen(),
        '/login': (context) => const AuthScreen(isLogin: true),
        '/register': (context) => const AuthScreen(isLogin: false),
        '/main': (context) => const MainContainer(),
        '/home': (context) => const HomeScreen(),
        '/dashboard': (context) => DashboardScreen(
              onStartMonitoring: () => Navigator.pushNamed(context, '/monitor'),
              onViewHistory: () => Navigator.pushNamed(context, '/history'),
            ),
        '/monitor': (context) => const MonitorScreen(),
        '/vibration': (context) => const VibrationScreen(),
        '/radiation': (context) => const RadiationScreen(),
        '/alerts': (context) => const AlertsScreen(),
        '/detection': (context) => const DetectionScreen(),
        '/history': (context) => const HistoryScreen(),
        '/analytics': (context) => const AnalyticsScreen(),
        '/reports': (context) => const ReportsScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}

/// Noise Gaurd Premium Multi-Sensor Environmental Shell
class NoiseGuardShell extends StatefulWidget {
  const NoiseGuardShell({super.key});

  @override
  State<NoiseGuardShell> createState() => _NoiseGuardShellState();
}

class _NoiseGuardShellState extends State<NoiseGuardShell> {
  int _currentIndex = 0;
  static const _uuid = Uuid();

  // Multi-Sensor Telemetry Services
  final NoiseService _noiseService = NoiseService.instance;
  final VibrationService _vibrationService = VibrationService.instance;
  final RadiationService _radiationService = RadiationService.instance;

  StreamSubscription<double>? _noiseSubscription;
  Timer? _saveTimer;
  Timer? _elapsedTimer;
  Timer? _dashboardTicker;

  // Live Telemetry Values
  bool _isMonitoringNoise = false;
  double _liveDecibel = 0.0;
  int _monitoringDuration = 0;
  int _savedSamples = 0;
  String? _monitorError;

  double get _liveVibration => _vibrationService.lastVelocity;
  double get _liveRadiation => _radiationService.lastUsv;

  // Local Measurements State
  List<NoiseMeasurement> _measurements = [];
  bool _isLoading = true;
  bool _isSyncing = false;
  int _unsyncedCount = 0;
  String? _syncStatus;

  // User Session State
  String? _userName;
  String? _userEmail;
  bool _isLoggedIn = false;

  // History Filter & Search State
  String _historyCategory = 'ALL';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserSession();
    _refreshAll();
    _initSensors();
  }

  @override
  void dispose() {
    _stopMonitoringNoise();
    _noiseSubscription?.cancel();
    _dashboardTicker?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _initSensors() {
    _vibrationService.start();
    _radiationService.start();

    // Smooth 1-second refresh for Dashboard summary metrics (avoids 60+ rebuilds/sec)
    _dashboardTicker?.cancel();
    _dashboardTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _currentIndex == 0) {
        setState(() {});
      }
    });
  }

  Future<void> _loadUserSession() async {
    final user = await SessionService.getUser();
    final loggedIn = await SessionService.isLoggedIn();
    if (!mounted) return;
    String name = 'Guest Explorer';
    String? email;
    if (loggedIn && user != null) {
      name = user['name']?.toString() ?? 'NoiseGuard Specialist';
      email = user['email']?.toString();
    }
    setState(() {
      _isLoggedIn = loggedIn;
      _userName = name;
      _userEmail = email;
    });
  }

  Future<void> _openLoginScreen({
    bool isLogin = true,
    String? redirectNotice,
    VoidCallback? onAuthorized,
  }) async {
    final success = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          isLogin: isLogin,
          redirectNotice: redirectNotice,
        ),
      ),
    );
    if (success == true) {
      await _loadUserSession();
      if (onAuthorized != null) {
        onAuthorized();
      }
    }
  }

  Future<void> _handleLogout() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.whiteCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        title: const Text(
          'Confirm Logout',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.deepEspresso,
          ),
        ),
        content: const Text(
          'Are you sure you want to log out and switch back to Guest mode?',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusHigh,
              foregroundColor: Colors.white,
            ),
            child: const Text('LOGOUT'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SessionService.clear();
      await _loadUserSession();
      setState(() => _currentIndex = 0); // Return to guest home page (Dashboard)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Switched to Guest mode.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _refreshAll() async {
    setState(() => _isLoading = true);
    await _loadLocal();
    if (_isLoggedIn) {
      await _syncWithBackend();
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLocal() async {
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
    if (!mounted) return;
    setState(() {
      _measurements = list;
      _unsyncedCount = unsynced;
      _isLoading = false;
    });
  }

  Future<void> _syncWithBackend() async {
    if (!_isLoggedIn) {
      _openLoginScreen(
        redirectNotice:
            'Please sign in or create an account to synchronize telemetry with the MySQL backend.',
        onAuthorized: _syncWithBackend,
      );
      return;
    }

    if (_isSyncing) return;
    if (mounted) setState(() => _isSyncing = true);

    final result = await MeasurementRepository.instance.sync();
    final list = await MeasurementRepository.instance.getLocalMeasurements();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();

    if (!mounted) return;
    setState(() {
      _measurements = list;
      _unsyncedCount = unsynced;
      _isSyncing = false;
      _syncStatus = result.error == null
          ? (result.hasChanges ? 'Synced with MySQL backend.' : null)
          : 'Local mode active: ${result.error}';
    });
  }

  // Noise Monitoring Actions
  Future<void> _startMonitoringNoise() async {
    if (_isMonitoringNoise) return;

    setState(() => _monitorError = null);

    try {
      await _noiseService.start();

      _noiseSubscription?.cancel();
      _noiseSubscription = _noiseService.readings.listen((db) {
        if (!mounted) return;
        // Smooth local decibel updates
        if ((db - _liveDecibel).abs() >= 0.2 || _liveDecibel == 0.0) {
          setState(() => _liveDecibel = db);
        }
      });

      _stopTimers();
      _monitoringDuration = 0;
      _savedSamples = 0;

      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _monitoringDuration++);
      });

      _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        if (_liveDecibel <= 0) return;
        final level = NoiseClassifier.classify(_liveDecibel);
        final item = NoiseMeasurement(
          clientId: _uuid.v4(),
          decibel: _liveDecibel,
          noiseLevel: level,
          timestamp: DateTime.now().toIso8601String(),
          duration: 5,
        );
        // Persist to repository without full table reload
        await MeasurementRepository.instance.addMeasurement(item);
        if (mounted) {
          setState(() {
            _measurements.insert(0, item);
            _savedSamples++;
          });
        }
      });

      if (!mounted) return;
      setState(() {
        _isMonitoringNoise = true;
        _monitorError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isMonitoringNoise = false;
        _monitorError = 'Monitoring error: $e';
      });
    }
  }

  Future<void> _stopMonitoringNoise() async {
    _stopTimers();
    await _noiseService.stop();
    await _noiseSubscription?.cancel();
    _noiseSubscription = null;

    if (!mounted) return;
    setState(() => _isMonitoringNoise = false);
    await _loadLocal();
  }

  void _stopTimers() {
    _elapsedTimer?.cancel();
    _saveTimer?.cancel();
    _elapsedTimer = null;
    _saveTimer = null;
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Metrics
  double get _latestDb =>
      _measurements.isNotEmpty ? _measurements.first.decibel : (_liveDecibel > 0 ? _liveDecibel : 42.5);
  String get _latestStatus =>
      _measurements.isNotEmpty ? _measurements.first.noiseLevel : NoiseClassifier.classify(_latestDb);

  double get _averageDb {
    if (_measurements.isEmpty) return 46.2;
    return _measurements.fold(0.0, (acc, m) => acc + m.decibel) /
        _measurements.length;
  }

  double get _peakDb {
    if (_measurements.isEmpty) return 72.8;
    return _measurements.fold(
      0.0,
      (max, m) => m.decibel > max ? m.decibel : max,
    );
  }

  int get _highCount => _measurements.where((m) => m.decibel >= 70.0).length;

  List<NoiseMeasurement> get _filteredHistory {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _measurements.where((item) {
      if (_historyCategory == 'SAFE' && item.decibel >= 50.0) return false;
      if (_historyCategory == 'MODERATE' &&
          (item.decibel < 50.0 || item.decibel >= 70.0)) {
        return false;
      }
      if (_historyCategory == 'HIGH' &&
          (item.decibel < 70.0 || item.decibel >= 85.0)) {
        return false;
      }
      if (_historyCategory == 'VERY HIGH' && item.decibel < 85.0) return false;

      if (q.isNotEmpty) {
        return item.noiseLevel.toLowerCase().contains(q) ||
            item.formattedDate.contains(q) ||
            item.decibel.toString().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pages = [
      _buildDashboardTab(), // 0: Dashboard
      _buildNoiseMonitorTab(), // 1: Noise Monitoring
      const VibrationScreen(), // 2: Vibration Monitoring
      const RadiationScreen(), // 3: Radiation Monitoring
      const AnalyticsScreen(), // 4: Analytics & Reports
      _buildHistoryTab(), // 5: Historical Data
      const AlertsScreen(), // 6: Notifications & Alerts
      const SettingsScreen(), // 7: Settings
      _buildProfileTab(), // 8: User Profile
    ];

    if (isDesktop) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.darkBackground : AppColors.warmIvory,
        body: Row(
          children: [
            NoiseGaurdSidebar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (i) => setState(() => _currentIndex = i),
              userName: _userName ?? 'Guest Explorer',
              userEmail: _userEmail,
              alertCount: 3,
              isLoggedIn: _isLoggedIn,
              onLogin: () => _openLoginScreen(),
              onLogout: _handleLogout,
            ),
            Expanded(
              child: pages[_currentIndex < pages.length ? _currentIndex : 0],
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: pages[_currentIndex < pages.length ? _currentIndex : 0],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex < 5 ? _currentIndex : 0,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: AppColors.primaryCoral),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none_rounded),
            selectedIcon: Icon(Icons.mic_rounded, color: AppColors.noiseMain),
            label: 'Noise',
          ),
          NavigationDestination(
            icon: Icon(Icons.vibration_rounded),
            selectedIcon: Icon(Icons.vibration_rounded, color: AppColors.vibrationAmethyst),
            label: 'Vibration',
          ),
          NavigationDestination(
            icon: Icon(Icons.radar_rounded),
            selectedIcon: Icon(Icons.radar_rounded, color: AppColors.radiationMain),
            label: 'Radiation',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primaryCoral),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // 1. COMPREHENSIVE REDESIGNED DASHBOARD TAB
  Widget _buildDashboardTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshAll,
        color: AppColors.primaryCoral,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Welcome Header & Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _isLoggedIn
                              ? 'Welcome back, ${_userName ?? 'Specialist'}'
                              : 'Welcome, Guest Explorer',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!_isLoggedIn) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _openLoginScreen(
                              redirectNotice:
                                  'Sign in to sync your telemetry with MySQL Cloud.',
                            ),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusPill),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.peach.withValues(alpha: 0.3),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusPill),
                                border: Border.all(
                                  color: AppColors.primaryCoral
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.login_rounded,
                                      size: 12, color: AppColors.primaryCoral),
                                  SizedBox(width: 4),
                                  Text(
                                    'Sign In',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryCoral,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          'Environmental Console',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.deepEspresso,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _isLoggedIn
                                ? AppColors.primaryCoral.withValues(alpha: 0.12)
                                : AppColors.vibrationAmethyst.withValues(alpha: 0.12),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusPill),
                          ),
                          child: Text(
                            _isLoggedIn ? 'PRO SHIELD' : 'GUEST MODE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _isLoggedIn
                                  ? AppColors.primaryCoral
                                  : AppColors.vibrationAmethyst,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.sync_rounded),
                      color: AppColors.primaryCoral,
                      tooltip: 'Sync Sensors & Database',
                      onPressed: _refreshAll,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 18),

            if (_isSyncing)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primaryCoral,
                ),
              ),

            if (_syncStatus != null)
              Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.peach.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(
                    color: AppColors.peach.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cloud_sync_rounded,
                      color: AppColors.primaryCoral,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$_syncStatus${_unsyncedCount > 0 ? ' ($_unsyncedCount pending)' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // SECTION 1: 3 SENSOR CATEGORY SUMMARY CARDS
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;
                final cards = [
                  SensorCategoryCard(
                    type: SensorType.noise,
                    title: 'Noise Monitoring',
                    currentValue: _latestDb.toStringAsFixed(1),
                    unit: 'dB SPL',
                    status: _latestStatus,
                    primaryColor: AppColors.noiseMain,
                    lightColor: AppColors.noiseLight,
                    icon: Icons.graphic_eq_rounded,
                    stat1Label: 'Average',
                    stat1Value: '${_averageDb.toStringAsFixed(1)} dB',
                    stat2Label: 'Peak Peak',
                    stat2Value: '${_peakDb.toStringAsFixed(1)} dB',
                    stat3Label: 'High Events',
                    stat3Value: '$_highCount',
                    isConnected: true,
                    onOpen: () => setState(() => _currentIndex = 1),
                  ),
                  SensorCategoryCard(
                    type: SensorType.vibration,
                    title: 'Vibration Monitoring',
                    currentValue: _liveVibration.toStringAsFixed(2),
                    unit: 'mm/s Peak',
                    status: _vibrationService.lastVelocity < 1.8
                        ? 'GOOD'
                        : (_vibrationService.lastVelocity < 4.5
                            ? 'ACCEPTABLE'
                            : 'WARNING'),
                    primaryColor: AppColors.vibrationMain,
                    lightColor: AppColors.vibrationLight,
                    icon: Icons.vibration_rounded,
                    stat1Label: 'Avg Velocity',
                    stat1Value:
                        '${_vibrationService.averageVelocity.toStringAsFixed(2)} mm/s',
                    stat2Label: 'Max Surge',
                    stat2Value:
                        '${_vibrationService.maxVelocity.toStringAsFixed(2)} mm/s',
                    stat3Label: 'ISO Class',
                    stat3Value: 'Class A/B',
                    isConnected: true,
                    onOpen: () => setState(() => _currentIndex = 2),
                  ),
                  SensorCategoryCard(
                    type: SensorType.radiation,
                    title: 'Radiation Monitoring',
                    currentValue: _liveRadiation.toStringAsFixed(3),
                    unit: 'µSv/h Dose',
                    status: _liveRadiation < 0.30 ? 'SAFE' : 'ELEVATED',
                    primaryColor: AppColors.radiationMain,
                    lightColor: AppColors.radiationLight,
                    icon: Icons.radar_rounded,
                    stat1Label: 'Hourly Avg',
                    stat1Value:
                        '${_radiationService.averageUsv.toStringAsFixed(3)} µSv',
                    stat2Label: 'Daily Cumulative',
                    stat2Value:
                        '${_radiationService.cumulativeDoseMsv.toStringAsFixed(4)} mSv',
                    stat3Label: 'CPM Scint',
                    stat3Value: '${(_liveRadiation * 120).round()}',
                    isConnected: true,
                    onOpen: () => setState(() => _currentIndex = 3),
                  ),
                ];

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 14),
                      Expanded(child: cards[1]),
                      const SizedBox(width: 14),
                      Expanded(child: cards[2]),
                    ],
                  );
                } else {
                  return Column(
                    children: [
                      cards[0],
                      const SizedBox(height: 14),
                      cards[1],
                      const SizedBox(height: 14),
                      cards[2],
                    ],
                  );
                }
              },
            ),

            const SizedBox(height: 24),

            // SECTION 2: INTERACTIVE MULTI-SENSOR TRENDS CHART
            EnvironmentalChartCard(
              noiseTrend: [45, 52, 64, 78, 59, 54, _latestDb],
              vibrationTrend: [1.1, 1.4, 2.2, 4.1, 2.8, 1.6, _liveVibration],
              radiationTrend: [0.12, 0.13, 0.14, 0.16, 0.15, 0.14, _liveRadiation],
            ),

            const SizedBox(height: 24),

            // SECTION 3: SENSOR CONNECTION STATUS & QUICK ACTIONS
            Row(
              children: [
                Expanded(
                  child: StatisticCard(
                    title: 'Acoustic Samples',
                    value: '${_measurements.length}',
                    icon: Icons.history_rounded,
                    color: AppColors.primaryCoral,
                    subtitle: 'Stored in SQLite / MySQL',
                    onTap: () => setState(() => _currentIndex = 5),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: StatisticCard(
                    title: 'Active Alerts',
                    value: '3 Pending',
                    icon: Icons.notifications_active_rounded,
                    color: AppColors.vibrationAmethyst,
                    subtitle: 'Zone A & B Anomalies',
                    onTap: () => setState(() => _currentIndex = 6),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Quick Navigation Control
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _currentIndex = 1),
                    icon: const Icon(Icons.mic_rounded, size: 20),
                    label: const Text('LIVE ACOUSTICS'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.noiseMain,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _currentIndex = 2),
                    icon: const Icon(Icons.vibration_rounded, size: 20),
                    label: const Text('SEISMICS'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.vibrationMain,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _currentIndex = 3),
                    icon: const Icon(Icons.radar_rounded, size: 20),
                    label: const Text('DOSIMETER'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.radiationMain,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 2. LIVE ACOUSTIC MONITOR TAB
  Widget _buildNoiseMonitorTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayDb = _isMonitoringNoise
        ? _liveDecibel
        : (_latestDb > 0 ? _latestDb : 42.0);
    final status = _isMonitoringNoise ? NoiseClassifier.classify(displayDb) : 'IDLE';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  NoiseStatusBadge(
                    status: _isMonitoringNoise ? status : 'MONITORING PAUSED',
                    decibel: _isMonitoringNoise ? displayDb : null,
                  ),
                  const SizedBox(height: 24),

                  AnimatedNoiseGauge(
                    decibel: displayDb,
                    status: status,
                    isMonitoring: _isMonitoringNoise,
                    size: 240,
                    customAccentColor: AppColors.noiseMain,
                  ),
                  const SizedBox(height: 20),

                  AudioWaveformVisualizer(
                    isMonitoring: _isMonitoringNoise,
                    decibel: displayDb,
                    customColor: AppColors.noiseMain,
                    height: 48,
                    barCount: 24,
                  ),
                  const SizedBox(height: 14),

                  if (_isMonitoringNoise)
                    Text(
                      'Live acoustic microphone stream • Duration: ${_formatDuration(_monitoringDuration)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Text(
                      'Tap the button below to start real-time acoustic monitoring.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),

                  if (_savedSamples > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '$_savedSamples sample(s) saved and indexed.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.statusSafe,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  if (_monitorError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(
                        _monitorError!,
                        style: const TextStyle(color: AppColors.statusHigh),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  const SizedBox(height: 24),

                  NoiseStatusCard(decibel: displayDb, status: status),

                  const SizedBox(height: 28),

                  SizedBox(
                    width: 270,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isMonitoringNoise
                          ? _stopMonitoringNoise
                          : _startMonitoringNoise,
                      icon: Icon(
                        _isMonitoringNoise
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        size: 26,
                      ),
                      label: Text(
                        _isMonitoringNoise
                            ? 'STOP MONITORING'
                            : 'START MONITORING',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isMonitoringNoise
                            ? AppColors.statusHigh
                            : AppColors.noiseMain,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusLarge),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 3. HISTORICAL DATA TAB
  Widget _buildHistoryTab() {
    final filtered = _filteredHistory;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Historical Environmental Log',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.deepEspresso,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Search, filter, and inspect verified environmental samples',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: _refreshAll,
                        tooltip: 'Refresh',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Search Field
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search by decibel, level, timestamp...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('ALL', 'All (${_measurements.length})'),
                        const SizedBox(width: 8),
                        _buildFilterChip('SAFE', 'Safe (<50 dB)'),
                        const SizedBox(width: 8),
                        _buildFilterChip('MODERATE', 'Moderate (50-70 dB)'),
                        const SizedBox(width: 8),
                        _buildFilterChip('HIGH', 'High (70-85 dB)'),
                        const SizedBox(width: 8),
                        _buildFilterChip('VERY HIGH', 'Critical (≥85 dB)'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.history_toggle_off_rounded,
                                size: 56,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No matching measurements found.',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _refreshAll,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return MeasurementCard(
                                measurement: item,
                                onDelete: () async {
                                  await MeasurementRepository.instance
                                      .deleteMeasurement(item);
                                  await _loadLocal();
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final selected = _historyCategory == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _historyCategory = key),
      selectedColor: AppColors.primaryCoral,
      backgroundColor: AppColors.whiteCard,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
    );
  }

  // 4. USER PROFILE & AUTHENTICATION TAB
  Widget _buildProfileTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.warmIvory,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Header Profile Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.whiteCard,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  width: 1.2,
                ),
                boxShadow: isDark ? [] : AppColors.cardShadow,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primaryCoral.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.person_rounded,
                      size: 36,
                      color: AppColors.primaryCoral,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _userName ?? 'NoiseGuard Specialist',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.deepEspresso,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _userEmail ?? (_isLoggedIn ? 'Authenticated Account' : 'Guest Session (Local Storage)'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Authentication Banner
            if (!_isLoggedIn) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.peach.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                  border: Border.all(
                    color: AppColors.primaryCoral.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sync Environmental Telemetry With MySQL',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryCoral,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sign in or register an account to sync readings with the Node.js + MySQL database infrastructure.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openLoginScreen(
                              isLogin: true,
                              redirectNotice:
                                  'Sign in to link this device with your MySQL account.',
                            ),
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text('SIGN IN'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryCoral,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openLoginScreen(
                              isLogin: false,
                              redirectNotice:
                                  'Create a new account to enable MySQL telemetry backup.',
                            ),
                            icon: const Icon(Icons.person_add_rounded, size: 18),
                            label: const Text('REGISTER'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.deepEspresso,
                              side: const BorderSide(
                                  color: AppColors.primaryCoral),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              ListTile(
                tileColor: isDark ? AppColors.darkSurface : AppColors.whiteCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                ),
                leading: const Icon(Icons.verified_user_rounded,
                    color: AppColors.statusSafe),
                title: Text(
                  'Connected MySQL Account',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.deepEspresso,
                  ),
                ),
                subtitle: Text(
                  _userEmail ?? 'Session Active',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                ),
                trailing: TextButton.icon(
                  onPressed: _handleLogout,
                  icon: const Icon(Icons.logout_rounded,
                      size: 16, color: AppColors.statusHigh),
                  label: const Text('LOGOUT',
                      style: TextStyle(
                          color: AppColors.statusHigh,
                          fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
            ],

            ListTile(
              tileColor: isDark ? AppColors.darkSurface : AppColors.whiteCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              leading: const Icon(Icons.description_rounded,
                  color: AppColors.vibrationAmethyst),
              title: Text(
                'Reports & CSV Export',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.deepEspresso,
                ),
              ),
              subtitle: Text(
                'Generate formatted CSV reports and share environmental data',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportsScreen()),
              ),
            ),
            const SizedBox(height: 12),

            ListTile(
              tileColor: isDark ? AppColors.darkSurface : AppColors.whiteCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              leading: const Icon(Icons.tune_rounded,
                  color: AppColors.primaryCoral),
              title: Text(
                'Sensor Calibration & Database API',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.deepEspresso,
                ),
              ),
              subtitle: Text(
                'Configure acoustic offsets, location tagging and MySQL server URL',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
