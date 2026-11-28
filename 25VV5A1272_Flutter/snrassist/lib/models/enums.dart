enum UserRole {
  senior,
  caregiver;

  String get name => switch (this) {
        UserRole.senior => 'senior',
        UserRole.caregiver => 'caregiver',
      };

  static UserRole fromName(String? name) => switch (name) {
        'caregiver' => UserRole.caregiver,
        _ => UserRole.senior,
      };
}

enum MedicationStatus {
  taken,
  skipped,
  pending;

  String get name => switch (this) {
        MedicationStatus.taken => 'taken',
        MedicationStatus.skipped => 'skipped',
        MedicationStatus.pending => 'pending',
      };

  static MedicationStatus fromName(String? name) => switch (name) {
        'taken' => MedicationStatus.taken,
        'skipped' => MedicationStatus.skipped,
        _ => MedicationStatus.pending,
      };
}

enum EmergencyAlertType {
  sosTap,
  voiceMessage,
  lowBattery,
  medMissed;

  String get name => switch (this) {
        EmergencyAlertType.sosTap => 'sos_tap',
        EmergencyAlertType.voiceMessage => 'voice_message',
        EmergencyAlertType.lowBattery => 'low_battery',
        EmergencyAlertType.medMissed => 'med_missed',
      };

  static EmergencyAlertType fromName(String? name) => switch (name) {
        'voice_message' => EmergencyAlertType.voiceMessage,
        'low_battery' => EmergencyAlertType.lowBattery,
        'med_missed' => EmergencyAlertType.medMissed,
        _ => EmergencyAlertType.sosTap,
      };
}

enum BenefitCategory {
  bus,
  railway,
  temple,
  hospital;

  String get name => switch (this) {
        BenefitCategory.bus => 'bus',
        BenefitCategory.railway => 'railway',
        BenefitCategory.temple => 'temple',
        BenefitCategory.hospital => 'hospital',
      };

  static BenefitCategory fromName(String? name) => switch (name) {
        'railway' => BenefitCategory.railway,
        'temple' => BenefitCategory.temple,
        'hospital' => BenefitCategory.hospital,
        _ => BenefitCategory.bus,
      };
}