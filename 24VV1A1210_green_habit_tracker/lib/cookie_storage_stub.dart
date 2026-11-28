/// Stub implementation of CookieStorage for non-web platforms.
///
/// On native platforms (Windows, Android, iOS) SharedPreferences already
/// persists correctly, so this stub is a no-op.  The real implementation
/// lives in cookie_storage_web.dart and is selected via the conditional
/// import in services.dart.
class CookieStorage {
  CookieStorage._();

  /// Always returns empty string on non-web platforms.
  static String read(String name) => '';

  /// No-op on non-web platforms.
  static void write(String name, String value) {}

  /// No-op on non-web platforms.
  static void delete(String name) {}
}
