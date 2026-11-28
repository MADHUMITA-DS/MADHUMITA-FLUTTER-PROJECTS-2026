import 'roof_type.dart';

class CalculationRecord {
  final String id;
  final DateTime timestamp;
  final double rainfallMm;
  final double roofAreaSqm;
  final RoofType roofType;
  final double runoffCoefficient;
  final double waterHarvestedLitres;
  final double recommendedTankLitres;
  final String? label;

  const CalculationRecord({
    required this.id,
    required this.timestamp,
    required this.rainfallMm,
    required this.roofAreaSqm,
    required this.roofType,
    required this.runoffCoefficient,
    required this.waterHarvestedLitres,
    required this.recommendedTankLitres,
    this.label,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'rainfallMm': rainfallMm,
      'roofAreaSqm': roofAreaSqm,
      'roofType': roofType.name,
      'runoffCoefficient': runoffCoefficient,
      'waterHarvestedLitres': waterHarvestedLitres,
      'recommendedTankLitres': recommendedTankLitres,
      'label': label,
    };
  }

  factory CalculationRecord.fromJson(Map<String, dynamic> json) {
    return CalculationRecord(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      rainfallMm: (json['rainfallMm'] as num).toDouble(),
      roofAreaSqm: (json['roofAreaSqm'] as num).toDouble(),
      roofType: RoofType.values.firstWhere(
        (e) => e.name == json['roofType'],
        orElse: () => RoofType.concreteTiles,
      ),
      runoffCoefficient: (json['runoffCoefficient'] as num).toDouble(),
      waterHarvestedLitres: (json['waterHarvestedLitres'] as num).toDouble(),
      recommendedTankLitres: (json['recommendedTankLitres'] as num).toDouble(),
      label: json['label'] as String?,
    );
  }
}
