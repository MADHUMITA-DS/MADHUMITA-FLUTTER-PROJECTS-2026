// Layout smoke test: proves every content-dense screen can render on a small
// phone (320x568 logical) with 1.3x font scaling WITHOUT a RenderFlex overflow
// (the yellow/black striped bar). Firestore repos are faked so full content
// renders instead of skeletons.
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snrassist/data/repositories/auth_repository.dart';
import 'package:snrassist/data/repositories/benefit_repository.dart';
import 'package:snrassist/data/repositories/emergency_alert_repository.dart';
import 'package:snrassist/data/repositories/medication_repository.dart';
import 'package:snrassist/data/repositories/user_repository.dart';
import 'package:snrassist/data/repositories/voice_memo_repository.dart';
import 'package:snrassist/features/caregiver/presentation/adherence_analytics_screen.dart';
import 'package:snrassist/features/caregiver/presentation/alerts_hub_screen.dart';
import 'package:snrassist/features/caregiver/presentation/caregiver_dashboard.dart';
import 'package:snrassist/features/caregiver/presentation/caregiver_live_map_screen.dart';
import 'package:snrassist/features/caregiver/presentation/caregiver_senior_detail.dart';
import 'package:snrassist/features/caregiver/presentation/med_management_hub.dart';
import 'package:snrassist/features/senior/presentation/benefits_vault_screen.dart';
import 'package:snrassist/features/senior/presentation/live_sharing_screen.dart';
import 'package:snrassist/features/senior/presentation/medicine_tracker.dart';
import 'package:snrassist/features/senior/presentation/senior_dashboard.dart';
import 'package:snrassist/features/senior/presentation/sos_dispatcher_screen.dart';
import 'package:snrassist/models/benefit.dart';
import 'package:snrassist/models/emergency_alert.dart';
import 'package:snrassist/models/enums.dart';
import 'package:snrassist/models/geo_coordinate.dart';
import 'package:snrassist/models/medication.dart';
import 'package:snrassist/models/medication_log.dart';
import 'package:snrassist/models/user.dart';
import 'package:snrassist/providers/auth_controller.dart';
import 'package:snrassist/providers/dashboard_providers.dart';

// ---------------------------------------------------------------- fixtures --

final now = DateTime.now();
DateTime _hour(int h, int m) => DateTime(now.year, now.month, now.day, h, m);

final _senior = User(
  uid: 's1',
  name: 'Ramesh Krishnamurthy Raghavan',
  role: UserRole.senior,
  email: 'ramesh@example.com',
  linkedUids: const ['cg1'],
  batteryLevel: 12,
  isLocationSharing: true,
  lastLocation: const GeoCoordinate(latitude: 17.724, longitude: 83.301),
  lastLocationTimestamp: now.subtract(const Duration(minutes: 2)),
);

final _caregiver = User(
  uid: 'cg1',
  name: 'Asha Meenakshi',
  role: UserRole.caregiver,
  email: 'asha@example.com',
  linkedUids: const ['s1', 's2', 's3'],
  batteryLevel: 80,
  isLocationSharing: true,
);

final _seniors = [
  _senior,
  User(
    uid: 's2',
    name: 'Meena Lakshmi Devi',
    role: UserRole.senior,
    linkedUids: const ['cg1'],
    batteryLevel: 45,
    isLocationSharing: false,
    lastLocation: const GeoCoordinate(latitude: 17.69, longitude: 83.28),
    lastLocationTimestamp: now.subtract(const Duration(hours: 2)),
  ),
  User(
    uid: 's3',
    name: 'Bala Subramaniam Iyer',
    role: UserRole.senior,
    linkedUids: const ['cg1'],
    batteryLevel: 88,
    isLocationSharing: true,
  ),
];

String _hhmm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Med with relative schedule times: one slot ~2 h ago (past → Take/Skip
/// buttons) and one ~2 h ahead (future → "Due soon" chip). This guarantees
/// every _MedRow branch renders regardless of the wall-clock hour the test
/// actually runs.
final _relativeTimeMed = Medication(
  id: 'mrel',
  seniorId: 's1',
  createdBy: 'cg1',
  name: 'Thyroxine Sodium',
  dosage: '50mcg',
  scheduleTimes: [
    _hhmm(now.subtract(const Duration(hours: 2))),
    _hhmm(now.add(const Duration(hours: 2))),
  ],
  instructions: 'Take on an empty stomach, 30 min before breakfast',
  dos: const ['First thing in the morning'],
  donts: const ['With coffee or calcium supplements'],
);

final _meds = <Medication>[
  _relativeTimeMed,
  Medication(
    id: 'm1',
    seniorId: 's1',
    createdBy: 'cg1',
    name: 'Metformin Hydrochloride Sustained Release',
    dosage: '500mg',
    scheduleTimes: const ['09:00', '21:00'],
    instructions: 'Take with warm water after breakfast',
    dos: const ['After food', 'With a full glass of water'],
    donts: const ['On an empty stomach', 'With milk'],
  ),
  Medication(
    id: 'm2',
    seniorId: 's1',
    createdBy: 'cg1',
    name: 'Amlodipine Besylate',
    dosage: '5mg',
    scheduleTimes: const ['13:00', '21:00'],
  ),
  Medication(
    id: 'm3',
    seniorId: 's1',
    createdBy: 'cg1',
    name: 'Rosuvastatin Calcium Tablets',
    dosage: '10mg',
    scheduleTimes: const ['20:00'],
  ),
  Medication(
    id: 'm4',
    seniorId: 's1',
    createdBy: 'cg1',
    name: 'Vitamin D3 (Cholecalciferol) Supplement',
    dosage: '1 Tablet',
    scheduleTimes: const ['10:00', '15:00', '22:00'],
    isActive: false,
  ),
];

final _logs = <MedicationLog>[
  MedicationLog(
    id: 'l1',
    medicationId: 'm1',
    seniorId: 's1',
    scheduledTime: _hour(9, 0),
    status: MedicationStatus.taken,
    respondedAt: _hour(9, 5),
  ),
  MedicationLog(
    id: 'l2',
    medicationId: 'm2',
    seniorId: 's1',
    scheduledTime: _hour(13, 0),
    status: MedicationStatus.taken,
    respondedAt: _hour(13, 10),
  ),
];

final _alerts = <EmergencyAlert>[
  EmergencyAlert(
    id: 'a1',
    seniorId: 's1',
    caregiverIds: const ['cg1'],
    type: EmergencyAlertType.sosTap,
    location: const GeoCoordinate(latitude: 17.72, longitude: 83.3),
    timestamp: now.subtract(const Duration(minutes: 6)),
  ),
  EmergencyAlert(
    id: 'a2',
    seniorId: 's2',
    caregiverIds: const ['cg1'],
    type: EmergencyAlertType.voiceMessage,
    voiceBase64: base64Encode(utf8.encode('test memo')),
    timestamp: now.subtract(const Duration(minutes: 22)),
  ),
  EmergencyAlert(
    id: 'a3',
    seniorId: 's1',
    caregiverIds: const ['cg1'],
    type: EmergencyAlertType.lowBattery,
    timestamp: now.subtract(const Duration(hours: 1)),
  ),
  EmergencyAlert(
    id: 'a4',
    seniorId: 's3',
    caregiverIds: const ['cg1'],
    type: EmergencyAlertType.medMissed,
    timestamp: now.subtract(const Duration(hours: 3)),
    isResolved: true,
  ),
  EmergencyAlert(
    id: 'a5',
    seniorId: 's1',
    caregiverIds: const ['cg1'],
    type: EmergencyAlertType.sosTap,
    timestamp: now.subtract(const Duration(days: 1)),
    isResolved: true,
  ),
];

final _benefits = <Benefit>[
  Benefit(
    id: 'b1',
    category: BenefitCategory.bus,
    title: 'Free bus travel for senior citizens above 60',
    discountDescription: '100% — free city & inter-city bus travel',
    eligibility: 'Indian nationals aged 60+',
    howToAvail: 'Show your Aadhaar-based senior card at the counter',
    verificationDocType: 'Aadhaar card',
  ),
  Benefit(
    id: 'b2',
    category: BenefitCategory.railway,
    title: 'Railway fare concession 40%',
  ),
  Benefit(
    id: 'b3',
    category: BenefitCategory.hospital,
    title: 'OPD consultation at government hospitals',
  ),
  Benefit(
    id: 'b4',
    category: BenefitCategory.temple,
    title: 'Priority darshan at major temples',
  ),
  Benefit(
    id: 'b5',
    category: BenefitCategory.bus,
    title: 'Free access to city metro feeder routes',
  ),
];

// ---------------------------------------------------------------- fakes ------

class _FakeAuthRepo implements AuthRepository {
  @override
  Stream<fb.User?> get authStateChanges => const Stream.empty();

  @override
  fb.User? get currentUser => null;

  @override
  Future<fb.User> signInWithEmail({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<fb.User> createAccount({
    required String name,
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _NoopUserRepo implements UserRepository {
  @override
  Future<void> createUser(User user) async {}

  @override
  Future<User?> fetchUser(String uid) async =>
      _seniors.isEmpty ? null : _seniors.first;

  @override
  Stream<User?> watchUser(String uid) async* {
    yield _seniors.isEmpty ? null : _seniors.first;
  }

  @override
  Stream<List<User>> watchUsersIn(List<String> uids) => Stream.value(_seniors);

  @override
  Future<void> addLinkedUid({
    required String uid,
    required String linkedUid,
  }) async {}

  @override
  Future<void> updateNotificationPrefs({
    required String uid,
    required bool remindersEnabled,
  }) async {}

  @override
  Future<void> updateLiveStatus({
    required String uid,
    int? batteryLevel,
    bool? isLocationSharing,
    GeoCoordinate? lastLocation,
    DateTime? lastLocationTimestamp,
  }) async {}
}

class _TestAuthController extends AuthController {
  _TestAuthController(User? profile) : super(_FakeAuthRepo(), _NoopUserRepo()) {
    state = AuthState(profile: profile);
  }
}

class _FakeMedRepo implements MedicationRepository {
  @override
  Stream<List<Medication>> watchActiveMedsForSenior(String seniorUid) =>
      Stream.value(_meds.where((m) => m.isActive).toList());

  @override
  Stream<List<Medication>> watchAllMedsForSenior(String seniorUid) =>
      Stream.value(_meds);

  @override
  Stream<List<MedicationLog>> watchLogsForSenior(String seniorUid) =>
      Stream.value(_logs);

  @override
  Future<List<Medication>> fetchActiveMedsForSenior(String seniorUid) async =>
      _meds.where((m) => m.isActive).toList();

  @override
  Future<List<MedicationLog>> fetchLogsForSeniorSince(
    String seniorUid,
    DateTime since,
  ) async => _logs;

  @override
  Future<void> recordResponse({
    required Medication medication,
    required DateTime scheduledTime,
    required MedicationStatus status,
  }) async {}

  @override
  Future<void> addMedication(Medication medication) async {}

  @override
  Future<void> updateMedication(Medication medication) async {}

  @override
  Future<void> deleteMedication(String medicationId) async {}
}

class _FakeAlertRepo implements EmergencyAlertRepository {
  @override
  Stream<List<EmergencyAlert>> watchActiveAlertsForSenior(String seniorUid) =>
      Stream.value(_alerts.where((a) => !a.isResolved).toList());

  @override
  Stream<List<EmergencyAlert>> watchActiveAlertsForCaregivers(
    List<String> caregiverIds,
  ) => Stream.value(_alerts.where((a) => !a.isResolved).toList());

  @override
  Stream<List<EmergencyAlert>> watchAllAlertsForSenior(String seniorUid) =>
      Stream.value(_alerts);

  @override
  Stream<List<EmergencyAlert>> watchInboxForCaregivers(
    List<String> caregiverIds,
  ) => Stream.value(_alerts);

  @override
  Future<void> raiseAlert(EmergencyAlert alert) async {}

  @override
  Future<void> attachVoiceMemo({
    required String alertId,
    required String base64,
  }) async {}

  @override
  Future<void> resolveAlert(String alertId) async {}

  @override
  Future<bool> alertDocExists(String alertId) async => false;
}

class _FakeBenefitRepo implements BenefitRepository {
  @override
  Stream<List<Benefit>> watchAllBenefits() => Stream.value(_benefits);
}

class _FakeVoiceRepo implements VoiceMemoRepository {
  @override
  Future<String> encodeVoiceMemo({
    required File file,
    String? uid,
  }) async => 'bWVtbw==';
}

// ---------------------------------------------------------------- harness -----

final _overrides = <Override>[
  medicationRepositoryProvider.overrideWithValue(_FakeMedRepo()),
  emergencyAlertRepositoryProvider.overrideWithValue(_FakeAlertRepo()),
  benefitRepositoryProvider.overrideWithValue(_FakeBenefitRepo()),
  voiceMemoRepositoryProvider.overrideWithValue(_FakeVoiceRepo()),
  userRepositoryProvider.overrideWithValue(_NoopUserRepo()),
];

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required User profile,
}) async {
  tester.view.physicalSize = const Size(640, 1136);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(() => tester.pumpWidget(const SizedBox()));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ..._overrides,
        authControllerProvider.overrideWith(
          (ref) => _TestAuthController(profile),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    ),
  );

  // Let staggered entry animations settle (max ~3.2s ambient run-in).
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));

  final overflow = tester.takeException();
  expect(
    overflow,
    isNull,
    reason:
        'RenderFlex overflow on $screen (320x568 @1.3x). '
        'Exception: $overflow',
  );
}

void main() {
  testWidgets('senior dashboard fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const SeniorDashboard(), profile: _senior);
    expect(find.text('SOS'), findsWidgets);
    // Relative-time med always renders a past-pending slot → Take/Skip visible.
    expect(
      find.text('Take').evaluate().isNotEmpty ||
          find.text('Skip').evaluate().isNotEmpty,
      isTrue,
      reason: 'Take/Skip buttons should render for past-pending dose',
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('caregiver dashboard fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const CaregiverDashboard(), profile: _caregiver);
    expect(find.text('Your circle'), findsOneWidget);
    final chipShown =
        find.textContaining('dose').evaluate().isNotEmpty ||
        find.textContaining('Next ').evaluate().isNotEmpty ||
        find.textContaining('answered').evaluate().isNotEmpty;
    expect(
      chipShown,
      isTrue,
      reason: 'med status chip ($chipShown) should render for a senior',
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('alerts hub incl. voice waveform fits small screens', (
    tester,
  ) async {
    await _pumpScreen(tester, const AlertsHubScreen(), profile: _caregiver);
    expect(find.text('Alerts Inbox'), findsOneWidget);
    expect(find.text('Voice message'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('adherence analytics fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      AdherenceAnalyticsScreen(senior: _senior),
      profile: _caregiver,
    );
    expect(find.textContaining('habit'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('med management hub fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      MedicationManagementHub(senior: _senior),
      profile: _caregiver,
    );
    expect(find.textContaining('Plan for'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('senior detail fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      CaregiverSeniorDetail(senior: _senior),
      profile: _caregiver,
    );
    expect(find.text('Medicines today'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('live map fits small screens with large text', (tester) async {
    await _pumpScreen(
      tester,
      const CaregiverLiveMapScreen(),
      profile: _caregiver,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('live sharing fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const LiveSharingScreen(), profile: _senior);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('benefits vault fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const BenefitsVaultScreen(), profile: _senior);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('medicine tracker fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const MedicineTracker(), profile: _senior);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('SOS dispatcher fits small screens with large text', (
    tester,
  ) async {
    await _pumpScreen(tester, const SosDispatcherScreen(), profile: _senior);
    expect(find.text('Record a voice message'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
