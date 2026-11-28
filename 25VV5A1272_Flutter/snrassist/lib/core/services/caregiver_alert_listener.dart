import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/emergency_alert.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../providers/auth_controller.dart';
import '../../providers/dashboard_providers.dart';
import 'fcm_service.dart';

/// Watches the caregiver's live alert inbox and raises a local, heads-up
/// notification the instant a fresh alert lands in Firestore — so SOS and
/// voice messages grab attention even when the dashboard isn't open.
///
/// This is the MVP push path: alerts arrive via the Firestore stream and are
/// surfaced locally. A production server (Cloud Functions + FCM send) can
/// replace or complement this later without changing the UI.
class CaregiverAlertListener extends ConsumerStatefulWidget {
  const CaregiverAlertListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CaregiverAlertListener> createState() =>
      _CaregiverAlertListenerState();
}

class _CaregiverAlertListenerState extends ConsumerState<CaregiverAlertListener> {
  final Set<String> _seen = {};
  final Set<String> _alerted = {};
  bool _bootstrapped = false;

  @override
  Widget build(BuildContext context) {
    // No Firebase (widget tests, previews) — nothing to listen for yet.
    if (Firebase.apps.isEmpty) return widget.child;

    final profile = ref.watch(authControllerProvider).profile;
    if (profile == null || profile.role != UserRole.caregiver) {
      return widget.child;
    }

    final inboxAsync = ref.watch(caregiverInboxProvider);
    final linked = ref.watch(linkedSeniorsProvider(profile.linkedUids));
    final nameOf = <String, String>{
      for (final s in linked.value ?? const <User>[])
        s.uid: s.name.isEmpty ? 'Your senior' : s.name,
    };

    final alerts = inboxAsync.value ?? const <EmergencyAlert>[];
    if (!_bootstrapped && alerts.isNotEmpty) {
      // Don't notify about alerts that already exist on first load.
      _seen.addAll(alerts.map((a) => a.id));
      _bootstrapped = true;
    }

    for (final alert in alerts) {
      if (!_seen.contains(alert.id)) {
        _seen.add(alert.id);
        if (!alert.isResolved && !_alerted.contains(alert.id)) {
          _alerted.add(alert.id);
          final body = AlertNaming.bodyFor(
            alert,
            seniorName: nameOf[alert.seniorId] ?? '',
          );
          NotificationService.instance.showLocal(
            title: AlertNaming.titleFor(alert.type),
            body: body,
            payload: alert.type.name,
          );
        }
      }
    }

    return widget.child;
  }
}

/// Human-friendly push copy for an alert (shared with the hub).
abstract final class AlertNaming {
  static String titleFor(EmergencyAlertType type) => switch (type) {
        EmergencyAlertType.sosTap => 'SOS from your senior',
        EmergencyAlertType.voiceMessage => 'New voice message',
        EmergencyAlertType.lowBattery => 'Low battery',
        EmergencyAlertType.medMissed => 'Medicine missed',
      };

  static String bodyFor(EmergencyAlert alert, {required String seniorName}) {
    final who = seniorName.isEmpty ? 'Your senior' : seniorName;
    switch (alert.type) {
      case EmergencyAlertType.sosTap:
        return '$who tapped SOS. Open the app to see their live location.';
      case EmergencyAlertType.voiceMessage:
        return '$who left you a voice message. Tap to listen.';
      case EmergencyAlertType.lowBattery:
        return "$who's phone battery is running low.";
      case EmergencyAlertType.medMissed:
        return '$who missed a medicine dose.';
    }
  }
}