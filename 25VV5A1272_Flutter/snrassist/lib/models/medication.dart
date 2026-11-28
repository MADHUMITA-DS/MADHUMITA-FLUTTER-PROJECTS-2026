class Medication {
  const Medication({
    required this.id,
    required this.seniorId,
    required this.createdBy,
    required this.name,
    required this.dosage,
    required this.scheduleTimes,
    this.instructions = '',
    this.dos = const [],
    this.donts = const [],
    this.isActive = true,
  });

  final String id;
  final String seniorId;
  final String createdBy;
  final String name;
  final String dosage;
  final List<String> scheduleTimes;
  final String instructions;
  final List<String> dos;
  final List<String> donts;
  final bool isActive;

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'] as String? ?? '',
      seniorId: json['seniorId'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      name: json['name'] as String? ?? '',
      dosage: json['dosage'] as String? ?? '',
      scheduleTimes:
          ((json['scheduleTimes'] as List<dynamic>?) ?? const []).cast<String>(),
      instructions: json['instructions'] as String? ?? '',
      dos: ((json['dos'] as List<dynamic>?) ?? const []).cast<String>(),
      donts: ((json['donts'] as List<dynamic>?) ?? const []).cast<String>(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seniorId': seniorId,
      'createdBy': createdBy,
      'name': name,
      'dosage': dosage,
      'scheduleTimes': scheduleTimes,
      'instructions': instructions,
      'dos': dos,
      'donts': donts,
      'isActive': isActive,
    };
  }

  Medication copyWith({
    String? id,
    String? seniorId,
    String? createdBy,
    String? name,
    String? dosage,
    List<String>? scheduleTimes,
    String? instructions,
    List<String>? dos,
    List<String>? donts,
    bool? isActive,
  }) {
    return Medication(
      id: id ?? this.id,
      seniorId: seniorId ?? this.seniorId,
      createdBy: createdBy ?? this.createdBy,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      scheduleTimes: scheduleTimes ?? this.scheduleTimes,
      instructions: instructions ?? this.instructions,
      dos: dos ?? this.dos,
      donts: donts ?? this.donts,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() => 'Medication(id: $id, name: $name, dosage: $dosage)';
}