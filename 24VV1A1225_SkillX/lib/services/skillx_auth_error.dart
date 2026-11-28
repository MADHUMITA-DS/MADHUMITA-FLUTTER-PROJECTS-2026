import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/skillx_config.dart';

/// ============================================================
/// AUTH ERROR CLASSIFICATION
///
/// Login and registration both fail for two very different reasons:
/// bad user input, or an unreachable backend. Reporting "check your
/// internet connection" for a dead project ref is misleading, so
/// failures are classified and surfaced accurately.
/// ============================================================

enum SkillXAuthFailure {
  /// The device could not reach the backend at all (DNS, TLS, offline,
  /// refused connection, timeout).
  unreachableBackend,

  /// The supplied credentials were rejected.
  invalidCredentials,

  /// The account exists but the email address is not confirmed yet.
  emailNotConfirmed,

  /// A user with this email address already exists.
  emailAlreadyRegistered,

  /// The email domain is not accepted by the project.
  emailNotAllowed,

  /// The password did not meet the project's policy.
  weakPassword,

  /// The project is rate limiting auth requests.
  tooManyRequests,

  /// Anything not covered above.
  unknown,
}

class SkillXAuthError {
  const SkillXAuthError(this.failure, this.detail);

  final SkillXAuthFailure failure;

  /// The original message, kept for the debug console only.
  final String detail;

  /// Maps a thrown object onto a [SkillXAuthFailure].
  factory SkillXAuthError.from(Object error) {
    final message = _describe(error);
    final lower = message.toLowerCase();

    if (_looksUnreachable(error, lower)) {
      return SkillXAuthError(
        SkillXAuthFailure.unreachableBackend,
        message,
      );
    }

    if (lower.contains('email not confirmed') ||
        lower.contains('not confirmed')) {
      return SkillXAuthError(
        SkillXAuthFailure.emailNotConfirmed,
        message,
      );
    }

    if (lower.contains('already registered') ||
        lower.contains('already been registered') ||
        lower.contains('user already exists') ||
        lower.contains('already exists')) {
      return SkillXAuthError(
        SkillXAuthFailure.emailAlreadyRegistered,
        message,
      );
    }

    if (lower.contains('email provider disallowed') ||
        lower.contains('signups not allowed') ||
        lower.contains('email address') &&
            lower.contains('invalid') &&
            lower.contains('disallowed')) {
      return SkillXAuthError(
        SkillXAuthFailure.emailNotAllowed,
        message,
      );
    }

    if (lower.contains('too many requests') ||
        lower.contains('rate limit') ||
        lower.contains('security purposes')) {
      return SkillXAuthError(
        SkillXAuthFailure.tooManyRequests,
        message,
      );
    }

    if (lower.contains('invalid login credentials') ||
        lower.contains('user not found') ||
        lower.contains('wrong email') ||
        lower.contains('wrong password')) {
      return SkillXAuthError(
        SkillXAuthFailure.invalidCredentials,
        message,
      );
    }

    if (lower.contains('password') &&
        (lower.contains('least') ||
            lower.contains('characters') ||
            lower.contains('weak'))) {
      return SkillXAuthError(SkillXAuthFailure.weakPassword, message);
    }

    return SkillXAuthError(SkillXAuthFailure.unknown, message);
  }

  /// The message shown to the user.
  String get userMessage => switch (failure) {
        SkillXAuthFailure.unreachableBackend =>
          'Cannot reach the SkillX server. Check your internet connection, '
              'then try again.',
        SkillXAuthFailure.invalidCredentials =>
          'Incorrect email or password.',
        SkillXAuthFailure.emailNotConfirmed =>
          'Please verify your email address before logging in.',
        SkillXAuthFailure.emailAlreadyRegistered =>
          'An account with this email already exists. Try logging in.',
        SkillXAuthFailure.emailNotAllowed =>
          'This email provider is not allowed.',
        SkillXAuthFailure.weakPassword =>
          'Choose a stronger password (at least 6 characters).',
        SkillXAuthFailure.tooManyRequests =>
          'Too many attempts. Please wait a moment and try again.',
        SkillXAuthFailure.unknown => 'Something went wrong. Please try again.',
      };

  /// Logged to the console so the real cause is never swallowed.
  void log(String context) {
    final hint = failure == SkillXAuthFailure.unreachableBackend
        ? '\n  Checked backend: ${SkillXConfig.supabaseUrl} '
            '(project ref: ${SkillXConfig.supabaseProjectRef})'
        : '';

    debugPrint(
      'SkillX auth failure [$context] (${failure.name}): $detail$hint',
    );
  }

  static String _describe(Object error) {
    if (error is AuthException) {
      return error.message;
    }

    if (error is PostgrestException) {
      return error.message;
    }

    if (error is SocketException) {
      return 'SocketException: ${error.osError?.message ?? error.message}';
    }

    if (error is http.ClientException) {
      return 'ClientException: ${error.message}';
    }

    if (error is TimeoutException) {
      return 'TimeoutException: ${error.message ?? 'request timed out'}';
    }

    if (error is FormatException) {
      return 'FormatException: ${error.message}';
    }

    return error.toString();
  }

  static bool _looksUnreachable(Object error, String lower) {
    if (error is SocketException ||
        error is http.ClientException ||
        error is TimeoutException) {
      return true;
    }

    const networkSignals = [
      'failed host lookup',
      'no address associated with hostname',
      'nodename nor servname',
      'name or service not known',
      'connection refused',
      'connection reset',
      'connection closed',
      'connection terminated',
      'network is unreachable',
      'no route to host',
      'host lookup failed',
      'failed to fetch',
      'fetch failed',
      'disconnected',
      'networkerror',
      'handshakeexception',
      'certificate verify failed',
      'timed out',
      'operation timeout',
    ];

    return networkSignals.any(lower.contains);
  }
}
