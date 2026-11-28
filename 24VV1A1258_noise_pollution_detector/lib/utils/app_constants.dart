class AppConstants {
  static const String appName = 'NoiseGuard';

  static const String databaseName = 'noise_guard.db';

  static const String measurementsTable = 'measurements';

  // Noise classification limits
  static const double veryQuietLimit = 30.0;
  static const double quietLimit = 50.0;
  static const double moderateLimit = 70.0;
  static const double highLimit = 85.0;
  static const double veryHighLimit = 100.0;
}
