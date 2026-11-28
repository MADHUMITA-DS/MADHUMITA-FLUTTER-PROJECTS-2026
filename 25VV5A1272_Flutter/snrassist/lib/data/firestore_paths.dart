/// Central registry for Firestore collection names and document paths.
/// Keep these in one place so schema renames never scatter across features.
class FirestoreCollections {
  FirestoreCollections._();

  static const String users = 'users';
  static const String medications = 'medications';
  static const String medicationLogs = 'medication_logs';
  static const String emergencyAlerts = 'emergency_alerts';
  static const String benefitsVault = 'benefits_vault';
}

class FirestorePaths {
  FirestorePaths._();

  static String user(String uid) => '${FirestoreCollections.users}/$uid';

  static String medication(String id) =>
      '${FirestoreCollections.medications}/$id';

  static String medicationLog(String id) =>
      '${FirestoreCollections.medicationLogs}/$id';

  static String emergencyAlert(String id) =>
      '${FirestoreCollections.emergencyAlerts}/$id';

  static String benefit(String id) =>
      '${FirestoreCollections.benefitsVault}/$id';

  /// All medications created for a given senior.
  static String seniorMedications(String seniorUid) =>
      FirestoreCollections.medications;

  /// Adherence logs for a given senior.
  static String seniorMedicationLogs(String seniorUid) =>
      FirestoreCollections.medicationLogs;

  /// Emergency alerts for a given senior.
  static String seniorEmergencyAlerts(String seniorUid) =>
      FirestoreCollections.emergencyAlerts;
}