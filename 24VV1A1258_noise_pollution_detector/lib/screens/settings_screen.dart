import 'package:flutter/material.dart';

import '../repositories/measurement_repository.dart';
import '../services/api_service.dart';
import '../services/permission_service.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  late double _calibrationOffset;
  late bool _autoSave;
  late bool _locationTagging;

  bool _saving = false;
  bool _testing = false;
  bool _syncing = false;
  bool _clearing = false;
  String? _statusMessage;
  bool? _statusSuccess;

  SettingsService get _settings => SettingsService.instance;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: _settings.apiBaseUrl);
    _calibrationOffset = _settings.calibrationOffset;
    _autoSave = _settings.autoSaveEnabled;
    _locationTagging = _settings.locationTaggingEnabled;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _setStatus(String message, {required bool success}) {
    if (!mounted) return;
    setState(() {
      _statusMessage = message;
      _statusSuccess = success;
    });
  }

  Future<bool> _persistSettings() async {
    final normalized = SettingsService.normalizeBaseUrl(_urlController.text);
    final uri = Uri.tryParse(normalized);

    if (uri == null ||
        uri.host.isEmpty ||
        !(uri.scheme == 'http' || uri.scheme == 'https')) {
      _setStatus(
        'Enter a valid URL, for example http://127.0.0.1:3000/api',
        success: false,
      );
      return false;
    }

    await _settings.setApiBaseUrl(normalized);
    await _settings.setCalibrationOffset(_calibrationOffset);
    await _settings.setAutoSaveEnabled(_autoSave);
    await _settings.setLocationTaggingEnabled(_locationTagging);

    if (mounted) {
      setState(() => _urlController.text = normalized);
    }
    return true;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await _persistSettings();
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) _setStatus('Settings saved.', success: true);
  }

  Future<void> _testConnection() async {
    setState(() => _testing = true);
    final saved = await _persistSettings();
    if (!saved) {
      if (mounted) setState(() => _testing = false);
      return;
    }

    final healthy = await ApiService.checkHealth();
    if (!mounted) return;
    setState(() => _testing = false);
    _setStatus(
      healthy
          ? 'Server reachable at ${_settings.apiBaseUrl}'
          : 'Could not reach ${_settings.apiBaseUrl}. Check the address, Wi-Fi and backend process.',
      success: healthy,
    );
  }

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    final result = await MeasurementRepository.instance.sync();
    final unsynced = await MeasurementRepository.instance.getUnsyncedCount();
    if (!mounted) return;
    setState(() => _syncing = false);
    _setStatus(
      '${result.summary} $unsynced reading(s) still pending.',
      success: result.success,
    );
  }

  Future<void> _requestMicrophone() async {
    final granted = await PermissionService.instance.requestMicrophone();
    _setStatus(
      granted
          ? 'Microphone permission granted.'
          : 'Microphone permission is blocked. Open system settings to allow it.',
      success: granted,
    );
    if (!granted) {
      await PermissionService.instance.openSettings();
    }
  }

  Future<void> _clearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text(
          'Clear local readings?',
          style: TextStyle(color: AppColors.textPrimaryDark),
        ),
        content: const Text(
          'This deletes readings stored on this phone. Data already synced to MySQL is not removed.',
          style: TextStyle(color: AppColors.textSecondaryDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('CLEAR'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _clearing = true);
    await MeasurementRepository.instance.clearLocalData();
    if (!mounted) return;
    setState(() => _clearing = false);
    _setStatus('Local readings cleared.', success: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('SAVE'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_statusMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:
                      (_statusSuccess == true
                              ? AppColors.success
                              : AppColors.error)
                          .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall + 4),
                  border: Border.all(
                    color:
                        (_statusSuccess == true
                                ? AppColors.success
                                : AppColors.error)
                            .withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 12,
                    color: _statusSuccess == true
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            _sectionTitle('Backend & Sync'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      style: const TextStyle(
                        color: AppColors.textPrimaryDark,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        labelText: 'API base URL',
                        hintText: SettingsService.defaultApiBaseUrl,
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Desktop uses localhost; the Android emulator uses 10.0.2.2. '
                      'On a physical phone, enter your computer LAN address and keep the backend running.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _testing ? null : _testConnection,
                            icon: _testing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.wifi_tethering_rounded,
                                    size: 18,
                                  ),
                            label: const Text('TEST'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _syncing ? null : _syncNow,
                            icon: _syncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('SYNC NOW'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('Monitoring'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: _autoSave,
                    onChanged: (value) {
                      setState(() => _autoSave = value);
                      _settings.setAutoSaveEnabled(value);
                    },
                    secondary: const Icon(
                      Icons.save_rounded,
                      color: AppColors.primaryLight,
                    ),
                    title: const Text(
                      'Auto-save readings',
                      style: TextStyle(
                        color: AppColors.textPrimaryDark,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Store a reading every 5 seconds while monitoring',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile(
                    value: _locationTagging,
                    onChanged: (value) {
                      setState(() => _locationTagging = value);
                      _settings.setLocationTaggingEnabled(value);
                    },
                    secondary: const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.primaryLight,
                    ),
                    title: const Text(
                      'Tag readings with location',
                      style: TextStyle(
                        color: AppColors.textPrimaryDark,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Optional GPS coordinates are attached to each reading',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.mic_rounded,
                      color: AppColors.primaryLight,
                    ),
                    title: const Text(
                      'Microphone permission',
                      style: TextStyle(
                        color: AppColors.textPrimaryDark,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Open the system prompt or app settings',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    trailing: OutlinedButton(
                      onPressed: _requestMicrophone,
                      child: const Text('CHECK'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('Calibration'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Calibration offset',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textPrimaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${_calibrationOffset >= 0 ? '+' : ''}${_calibrationOffset.toStringAsFixed(1)} dB',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _calibrationOffset,
                      min: -20,
                      max: 20,
                      divisions: 80,
                      label: '${_calibrationOffset.toStringAsFixed(1)} dB',
                      onChanged: (value) {
                        setState(() => _calibrationOffset = value);
                        _settings.setCalibrationOffset(value);
                      },
                    ),
                    const Text(
                      'Add or subtract a fixed amount so readings better match a reference sound level meter. Phone microphones are not calibrated instruments.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('Local Data'),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.delete_sweep_rounded,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Clear readings on this device',
                  style: TextStyle(
                    color: AppColors.textPrimaryDark,
                    fontSize: 14,
                  ),
                ),
                subtitle: const Text(
                  'Server data in MySQL is kept',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
                trailing: _clearing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: _clearing ? null : _clearLocalData,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'NoiseGuard readings are indicative only and must not be used as certified occupational or environmental compliance measurements.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: AppColors.textSecondaryDark,
        ),
      ),
    );
  }
}
