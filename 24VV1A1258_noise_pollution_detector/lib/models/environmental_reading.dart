enum SensorType {
  noise,
  vibration,
  radiation,
}

extension SensorTypeExtension on SensorType {
  String get displayName {
    switch (this) {
      case SensorType.noise:
        return 'Noise Level';
      case SensorType.vibration:
        return 'Vibration Level';
      case SensorType.radiation:
        return 'Radiation Level';
    }
  }

  String get unit {
    switch (this) {
      case SensorType.noise:
        return 'dB';
      case SensorType.vibration:
        return 'mm/s';
      case SensorType.radiation:
        return 'µSv/h';
    }
  }
}

class EnvironmentalReading {
  final String id;
  final SensorType type;
  final double value;
  final String unit;
  final String status;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  const EnvironmentalReading({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.status,
    required this.timestamp,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'value': value,
        'unit': unit,
        'status': status,
        'timestamp': timestamp.toIso8601String(),
        'metadata': metadata,
      };

  factory EnvironmentalReading.fromJson(Map<String, dynamic> json) {
    return EnvironmentalReading(
      id: json['id']?.toString() ?? '',
      type: SensorType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => SensorType.noise,
      ),
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      unit: json['unit']?.toString() ?? 'dB',
      status: json['status']?.toString() ?? 'NORMAL',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }
}

