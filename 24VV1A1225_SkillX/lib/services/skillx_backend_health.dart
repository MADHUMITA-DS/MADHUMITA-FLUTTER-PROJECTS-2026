import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/skillx_config.dart';

/// ============================================================
/// BACKEND HEALTH CHECK
///
/// Supabase projects report a dead or mistyped project reference as a DNS
/// failure, which is indistinguishable from "the user is offline" by the time
/// it reaches the auth screens. Probing the project once at startup turns that
/// class of misconfiguration into an immediate, explicit signal.
/// ============================================================

class SkillXBackendHealth {
  const SkillXBackendHealth({
    required this.reachable,
    required this.statusCode,
    this.detail,
  });

  /// The project host resolved and answered.
  final bool reachable;

  /// HTTP status from the probe, or null when no response arrived.
  final int? statusCode;

  /// Diagnostic detail for the debug console.
  final String? detail;

  /// True when the project answered but rejected the supplied key.
  bool get keyRejected =>
      statusCode == 401 || statusCode == 403;

  /// True when the project reference itself does not exist.
  bool get projectMissing {
    final text = (detail ?? '').toLowerCase();

    return text.contains('failed host lookup') ||
        text.contains('no address associated with hostname') ||
        text.contains('nodename nor servname') ||
        text.contains('name or service not known');
  }

  /// A short, developer-facing summary of the result.
  String get summary {
    if (!SkillXConfig.isBackendConfigured) {
      return 'Supabase URL/key are missing or malformed '
          '(got: ${SkillXConfig.supabaseUrl}).';
    }

    if (projectMissing) {
      return 'Supabase project "${SkillXConfig.supabaseProjectRef}" '
          'does not exist (DNS lookup failed).';
    }

    if (keyRejected) {
      return 'Supabase rejected the configured key (HTTP $statusCode).';
    }

    if (reachable) {
      return 'Supabase reachable (HTTP $statusCode).';
    }

    return 'Supabase unreachable'
        '${detail == null ? '' : ': $detail'}.';
  }

  /// Probes the configured project.
  ///
  /// Never throws: any failure is reported through the returned value so a
  /// health check can never block app startup.
  static Future<SkillXBackendHealth> check() async {
    if (!SkillXConfig.isBackendConfigured) {
      return SkillXBackendHealth(
        reachable: false,
        statusCode: null,
        detail: 'invalid configuration',
      );
    }

    final uri = Uri.parse('${SkillXConfig.supabaseUrl}/auth/v1/settings');

    try {
      final response = await http
          .get(uri, headers: {'apikey': SkillXConfig.supabaseKey})
          .timeout(const Duration(seconds: 12));

      return SkillXBackendHealth(
        reachable: response.statusCode == 200,
        statusCode: response.statusCode,
        detail: response.statusCode == 200
            ? null
            : 'HTTP ${response.statusCode}',
      );
    } on TimeoutException {
      return const SkillXBackendHealth(
        reachable: false,
        statusCode: null,
        detail: 'request timed out',
      );
    } on SocketException catch (error) {
      return SkillXBackendHealth(
        reachable: false,
        statusCode: null,
        detail: error.osError?.message ?? error.message,
      );
    } on Object catch (error) {
      return SkillXBackendHealth(
        reachable: false,
        statusCode: null,
        detail: error.toString(),
      );
    }
  }

  /// Runs [check] and writes the outcome to the debug console.
  static Future<SkillXBackendHealth> checkAndLog() async {
    final health = await check();

    debugPrint('SkillX backend check -> ${health.summary}');

    return health;
  }
}
