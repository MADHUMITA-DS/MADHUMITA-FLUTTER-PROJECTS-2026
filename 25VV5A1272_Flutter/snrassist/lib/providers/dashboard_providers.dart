import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/fcm_service.dart';
import '../core/services/health_monitor_service.dart';
import '../core/services/med_reminder_scheduler.dart';
import '../data/repositories/benefit_repository.dart';
import '../data/repositories/emergency_alert_repository.dart';
import '../data/repositories/medication_repository.dart';
import '../data/repositories/voice_memo_repository.dart';
import '../core/services/device_status_service.dart';
import '../models/benefit.dart';
import '../models/emergency_alert.dart';
import '../models/enums.dart';
import '../models/medication.dart';
import '../models/medication_log.dart';
import '../models/user.dart';
import 'auth_controller.dart';

final medicationRepositoryProvider =
    Provider<MedicationRepository>((ref) => MedicationRepository());

final emergencyAlertRepositoryProvider =
    Provider<EmergencyAlertRepository>((ref) => EmergencyAlertRepository());

final voiceMemoRepositoryProvider =
    Provider<VoiceMemoRepository>((ref) => VoiceMemoRepository());

final benefitRepositoryProvider =
    Provider<BenefitRepository>((ref) => BenefitRepository());

/// Live directory of benefits the senior can claim.
final benefitsVaultProvider = StreamProvider<List<Benefit>>((ref) {
  return ref.watch(benefitRepositoryProvider).watchAllBenefits();
});

final deviceStatusServiceProvider =
    Provider<DeviceStatusService>((ref) => const DeviceStatusService());

final fcmServiceProvider = Provider<FcmService>((ref) => FcmService());

final healthMonitorServiceProvider = Provider<HealthMonitorService>((ref) {
  return HealthMonitorService(
    ref.watch(emergencyAlertRepositoryProvider),
    ref.watch(medicationRepositoryProvider),
    ref.watch(deviceStatusServiceProvider),
  );
});

/// Runs the auto-detection sweep (missed doses + low battery) whenever a
/// senior is signed in and has at least one linked caregiver. Sweeps once
/// shortly after startup, then every 10 minutes for as long as the app is
/// alive. Kept alive by the app root widget.
final healthMonitorBootstrapProvider = Provider<void>((ref) {
  final profile = ref.watch(authControllerProvider).profile;
  if (profile == null || profile.role != UserRole.senior) return;
  final caregiverIds = profile.linkedUids;
  if (caregiverIds.isEmpty) return;

  final monitor = ref.watch(healthMonitorServiceProvider);
  final uid = profile.uid;
  var sweeping = false;

  Future<void> run() async {
    if (sweeping) return;
    sweeping = true;
    try {
      await monitor.sweep(seniorUid: uid, caregiverIds: caregiverIds);
    } finally {
      sweeping = false;
    }
  }

  final first = Timer(const Duration(seconds: 30), run);
  final periodic = Timer.periodic(const Duration(minutes: 10), (_) => run());
  ref.onDispose(() {
    first.cancel();
    periodic.cancel();
  });
});

final medReminderSchedulerProvider = Provider<MedReminderScheduler>(
  (ref) => MedReminderScheduler(NotificationService.instance.plugin),
);

/// Re-schedules the senior's daily medicine reminders (on their own device)
/// whenever the signed-in senior's active med plan changes. No-op for other
/// roles. Kept alive by the app root widget.
final medReminderSyncProvider = Provider<void>((ref) {
  final profile = ref.watch(authControllerProvider).profile;
  if (profile == null || profile.role != UserRole.senior) return;
  final uid = profile.uid;
  final meds = ref.watch(activeMedsProvider(uid)).value;
  final scheduler = ref.watch(medReminderSchedulerProvider);
  // If reminders are disabled or med list not loaded yet, just cancel pending
  // alarms so nothing fires. When re-enabled the sync provider re-runs and
  // re-schedules everything automatically.
  if (!profile.notificationsEnabled) {
    scheduler.scheduleFor(seniorUid: uid, meds: const []);
    return;
  }
  if (meds == null) return;
  // Fire-and-forget: idempotent (cancels + reschedules) and cheap.
  scheduler.scheduleFor(seniorUid: uid, meds: meds);
});

/// Keeps the signed-in user's FCM token in sync with their Firestore profile
/// and starts foreground-notification handling. Depends on the auth state so
/// it re-runs whenever the signed-in user changes.
final fcmBootstrapProvider = Provider<Future<void>?>((ref) {
  final profile = ref.watch(authControllerProvider).profile;
  final fcm = ref.watch(fcmServiceProvider);
  final uid = profile?.uid;
  if (uid == null) return null;
  return fcm.initialize(uid);
});

/// Current signed-in user profile (both roles).
final currentProfileProvider = Provider<User?>((ref) {
  return ref.watch(authControllerProvider).profile;
});

/// Live meds watched by a senior (or on behalf of one).
final activeMedsProvider =
    StreamProvider.family<List<Medication>, String>((ref, seniorUid) {
  return ref
      .watch(medicationRepositoryProvider)
      .watchActiveMedsForSenior(seniorUid);
});

/// All meds for a senior, including paused ones (caregiver management hub).
final allMedsProvider =
    StreamProvider.family<List<Medication>, String>((ref, seniorUid) {
  return ref
      .watch(medicationRepositoryProvider)
      .watchAllMedsForSenior(seniorUid);
});

/// Adherence logs watched for a senior.
final medLogsProvider =
    StreamProvider.family<List<MedicationLog>, String>((ref, seniorUid) {
  return ref
      .watch(medicationRepositoryProvider)
      .watchLogsForSenior(seniorUid);
});

/// Current unresolved alerts raised by a senior.
final seniorActiveAlertsProvider =
    StreamProvider.family<List<EmergencyAlert>, String>((ref, seniorUid) {
  return ref
      .watch(emergencyAlertRepositoryProvider)
      .watchActiveAlertsForSenior(seniorUid);
});

/// Unresolved alerts across all seniors linked to a caregiver.
final caregiverActiveAlertsProvider = StreamProvider<List<EmergencyAlert>>(
  (ref) {
    final profile = ref.watch(authControllerProvider).profile;
    final ids = profile?.linkedUids ?? const <String>[];
    return ref
        .watch(emergencyAlertRepositoryProvider)
        .watchActiveAlertsForCaregivers(ids);
  },
);

/// Full inbox (resolved + open) across all linked seniors.
final caregiverInboxProvider = StreamProvider<List<EmergencyAlert>>(
  (ref) {
    final profile = ref.watch(authControllerProvider).profile;
    final ids = profile?.linkedUids ?? const <String>[];
    return ref
        .watch(emergencyAlertRepositoryProvider)
        .watchInboxForCaregivers(ids);
  },
);

/// All alerts history for one senior (caregiver detail view).
final seniorAlertsHistoryProvider =
    StreamProvider.family<List<EmergencyAlert>, String>((ref, seniorUid) {
  return ref
      .watch(emergencyAlertRepositoryProvider)
      .watchAllAlertsForSenior(seniorUid);
});

/// Profile documents for a caregiver's linked seniors, kept live.
final linkedSeniorsProvider =
    StreamProvider.family<List<User>, List<String>>((ref, linkedUids) {
  if (linkedUids.isEmpty) return Stream.value(const []);
  return ref
      .watch(userRepositoryProvider)
      .watchUsersIn(linkedUids);
});

/// Live profile document for one user (e.g. a senior's detail screen).
final watchUserProvider =
    StreamProvider.family<User?, String>((ref, uid) {
  return ref.watch(userRepositoryProvider).watchUser(uid);
});

/// Profiles of the people a senior is linked to (their caregivers),
/// kept live for the sharing screen.
final linkedCaregiversProvider =
    StreamProvider.family<List<User>, List<String>>((ref, linkedUids) {
  if (linkedUids.isEmpty) return Stream.value(const []);
  return ref.watch(userRepositoryProvider).watchUsersIn(linkedUids);
});