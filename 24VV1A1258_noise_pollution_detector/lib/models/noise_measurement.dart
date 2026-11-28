class NoiseMeasurement {
  final int? id;
  final int? remoteId;
  final String clientId;
  final double decibel;
  final String noiseLevel;
  final String timestamp;
  final int? duration;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final bool synced;

  NoiseMeasurement({
    this.id,
    this.remoteId,
    String? clientId,
    required this.decibel,
    required this.noiseLevel,
    required this.timestamp,
    this.duration,
    this.latitude,
    this.longitude,
    this.locationName,
    this.synced = false,
  }) : clientId = clientId ?? '';

  factory NoiseMeasurement.fromLocalMap(Map<String, dynamic> map) {
    final timestamp = map['timestamp']?.toString();
    return NoiseMeasurement(
      id: _asInt(map['id']),
      remoteId: _asInt(map['remote_id']),
      clientId: map['client_id']?.toString() ?? '',
      decibel: _asDouble(map['decibel']),
      noiseLevel: map['noise_level']?.toString() ?? 'Unknown',
      timestamp:
          _normalizeTimestamp(timestamp) ?? DateTime.now().toIso8601String(),
      duration: _asInt(map['duration']),
      latitude: _asNullableDouble(map['latitude']),
      longitude: _asNullableDouble(map['longitude']),
      locationName: map['location_name']?.toString(),
      synced: _asInt(map['synced']) == 1,
    );
  }

  factory NoiseMeasurement.fromApiMap(Map<String, dynamic> map) {
    final remoteId = _asInt(map['id']);
    return NoiseMeasurement(
      remoteId: remoteId,
      clientId: map['client_id']?.toString() ?? 'server-$remoteId',
      decibel: _asDouble(map['decibel']),
      noiseLevel: map['noise_level']?.toString() ?? 'Unknown',
      timestamp:
          _normalizeTimestamp(map['timestamp']) ??
          DateTime.now().toIso8601String(),
      duration: _asInt(map['duration']),
      latitude: _asNullableDouble(map['latitude']),
      longitude: _asNullableDouble(map['longitude']),
      locationName: map['location_name']?.toString(),
      synced: true,
    );
  }

  Map<String, dynamic> toLocalMap({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'remote_id': remoteId,
      'client_id': clientId,
      'decibel': decibel,
      'noise_level': noiseLevel,
      'timestamp': timestamp,
      'duration': duration,
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'synced': synced ? 1 : 0,
    };
  }

  Map<String, dynamic> toApiMap() {
    return {
      'client_id': clientId,
      'decibel': double.parse(decibel.toStringAsFixed(2)),
      'noise_level': noiseLevel,
      'timestamp': _apiTimestamp(timestamp),
      'duration': duration ?? 5,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (locationName != null && locationName!.isNotEmpty)
        'location_name': locationName,
    };
  }

  NoiseMeasurement copyWith({
    int? id,
    int? remoteId,
    String? clientId,
    double? decibel,
    String? noiseLevel,
    String? timestamp,
    int? duration,
    double? latitude,
    double? longitude,
    String? locationName,
    bool? synced,
    bool clearRemoteId = false,
    bool clearLocation = false,
  }) {
    return NoiseMeasurement(
      id: id ?? this.id,
      remoteId: clearRemoteId ? null : (remoteId ?? this.remoteId),
      clientId: clientId ?? this.clientId,
      decibel: decibel ?? this.decibel,
      noiseLevel: noiseLevel ?? this.noiseLevel,
      timestamp: timestamp ?? this.timestamp,
      duration: duration ?? this.duration,
      latitude: clearLocation ? null : (latitude ?? this.latitude),
      longitude: clearLocation ? null : (longitude ?? this.longitude),
      locationName: clearLocation ? null : (locationName ?? this.locationName),
      synced: synced ?? this.synced,
    );
  }

  String get formattedDate {
    final dt = dateTime;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  String get formattedTime {
    final dt = dateTime;
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  DateTime get dateTime {
    final normalized = _normalizeTimestamp(timestamp);
    if (normalized == null) return DateTime.now();
    return DateTime.tryParse(normalized)?.toLocal() ?? DateTime.now();
  }

  bool get isHighNoise => decibel >= 70.0;

  static String? _normalizeTimestamp(dynamic value) {
    if (value == null) return null;
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    if (raw.contains('T')) {
      final parsed = DateTime.tryParse(raw);
      return parsed?.toLocal().toIso8601String();
    }
    final parsed = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    return parsed?.toIso8601String();
  }

  static String _apiTimestamp(String value) {
    final dt = DateTime.tryParse(value) ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static double _asDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  static double? _asNullableDouble(dynamic value) {
    if (value == null || value.toString().isEmpty) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
