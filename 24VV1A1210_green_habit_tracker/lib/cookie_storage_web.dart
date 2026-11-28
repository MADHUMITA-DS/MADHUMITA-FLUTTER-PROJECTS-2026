import 'package:web/web.dart' as web;

/// Web-specific cookie storage.
///
/// WHY COOKIES instead of localStorage?
///
/// `shared_preferences_web` stores data in `window.localStorage`, which is
/// scoped by browser *origin* (scheme + host + **port**).  When you run
/// `flutter run -d chrome` without `--web-port`, Flutter selects a random
/// ephemeral port every time.  That means:
///
///   Run 1 → http://localhost:54321  → localStorage A (accounts saved here)
///   Run 2 → http://localhost:43118  → localStorage B (completely empty!)
///
/// Browser cookies, by contrast, are NOT port-scoped per RFC 6265.
/// A cookie written at localhost:54321 is readable at localhost:43118.
/// This makes cookies the correct cross-restart storage for dev on Flutter Web.
class CookieStorage {
  CookieStorage._();

  // ----------------------------------------------------------------
  // Public API
  // ----------------------------------------------------------------

  /// Reads the value of the named cookie, or empty string if absent.
  static String read(String name) {
    try {
      final all = web.window.document.cookie;
      for (final part in all.split(';')) {
        final trimmed = part.trim();
        final eqIdx = trimmed.indexOf('=');
        if (eqIdx <= 0) continue;
        final key = trimmed.substring(0, eqIdx).trim();
        if (key == name) {
          return Uri.decodeComponent(trimmed.substring(eqIdx + 1).trim());
        }
      }
    } catch (_) {}
    return '';
  }

  /// Writes a cookie with ~1 year expiry, accessible at all ports on this host.
  static void write(String name, String value) {
    try {
      web.window.document.cookie =
          '$name=${Uri.encodeComponent(value)}; Path=/; Max-Age=31536000; SameSite=Strict';
    } catch (_) {}
  }

  /// Deletes the named cookie.
  static void delete(String name) {
    try {
      web.window.document.cookie =
          '$name=; Path=/; Max-Age=0; SameSite=Strict';
    } catch (_) {}
  }
}
