class RescueReport {
  const RescueReport({
    required this.id,
    required this.animalType,
    required this.location,
    required this.details,
    required this.submittedAt,
  });

  final String id;
  final String animalType;
  final String location;
  final String details;
  final DateTime submittedAt;
}
