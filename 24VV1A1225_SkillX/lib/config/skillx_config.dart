/// ============================================================
/// SKILLX CONFIGURATION
///
/// Single source of truth for backend connection settings.
///
/// Values can be overridden at build/run time so credentials
/// never have to be edited into the source tree:
///
///   flutter run \
///     --dart-define=SKILLX_SUPABASE_URL=https://<ref>.supabase.co \
///     --dart-define=SKILLX_SUPABASE_KEY=<publishable-or-anon-key>
///
/// The constants below are used when no dart-define is supplied.
/// ============================================================

abstract final class SkillXConfig {
  /// Supabase project URL.
  ///
  /// NOTE: the project reference must be one that actually exists. A stale
  /// or deleted ref fails DNS resolution, which surfaces as a socket error
  /// during every auth call rather than a credential problem.
  static const String supabaseUrl = String.fromEnvironment(
    'SKILLX_SUPABASE_URL',
    defaultValue: 'https://gmjkglhvggmcjtlxjslw.supabase.co',
  );

  /// Supabase publishable (or legacy anon) key.
  static const String supabaseKey = String.fromEnvironment(
    'SKILLX_SUPABASE_KEY',
    defaultValue: 'sb_publishable_1W2ZR-zNoIiaHLG0uO6MzA_duYNPDEr',
  );

  /// Email address treated as the platform administrator.
  static const String adminEmail = 'admin@skillx.com';

  /// True when both required backend values are present and plausible.
  static bool get isBackendConfigured {
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
      return false;
    }

    if (!supabaseUrl.startsWith('https://') &&
        !supabaseUrl.startsWith('http://')) {
      return false;
    }

    return supabaseUrl.contains('.supabase.co');
  }

  /// The project reference extracted from [supabaseUrl].
  static String get supabaseProjectRef {
    final uri = Uri.tryParse(supabaseUrl);
    final host = uri?.host ?? supabaseUrl;

    return host.split('.').first;
  }
}
