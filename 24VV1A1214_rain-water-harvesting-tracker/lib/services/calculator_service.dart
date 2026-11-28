import '../models/roof_type.dart';

enum AreaUnit { squareMeters, squareFeet }

enum RainfallUnit { millimeters, inches }

enum VolumeUnit { liters, gallons }

class CalculatorService {
  /// Calculates rainwater harvesting yield in Liters:
  /// Volume (L) = Area (m²) * Rainfall (mm) * Runoff Coefficient
  static double calculateYieldLitres({
    required double roofArea,
    required double rainfall,
    required RoofType roofType,
    AreaUnit areaUnit = AreaUnit.squareMeters,
    RainfallUnit rainfallUnit = RainfallUnit.millimeters,
    double? customCoefficient,
  }) {
    if (roofArea <= 0 || rainfall <= 0) return 0.0;

    final areaInSqm = areaUnit == AreaUnit.squareFeet
        ? roofArea * 0.09290304
        : roofArea;

    final rainfallInMm = rainfallUnit == RainfallUnit.inches
        ? rainfall * 25.4
        : rainfall;

    final coefficient =
        (customCoefficient != null &&
            customCoefficient > 0 &&
            customCoefficient <= 1.0)
        ? customCoefficient
        : roofType.runoffCoefficient;

    // 1 mm rainfall over 1 m² area = 1 Liter of water
    final yieldLitres = areaInSqm * rainfallInMm * coefficient;
    return yieldLitres < 0 ? 0.0 : yieldLitres;
  }

  /// Estimates the recommended storage tank size in Liters
  /// Typically recommended to capture at least 25-30% of large downpours or 15 days of buffer
  static double estimateRecommendedTankLitres(double harvestedLitres) {
    if (harvestedLitres <= 0) return 0.0;
    // Suggest between 20% to 35% of total harvest potential for standard storage buffers
    final buffer = harvestedLitres * 0.30;
    if (buffer < 500) {
      return (buffer < 200) ? 200.0 : 500.0;
    }
    // Round to nearest 250L for practical standard tank sizes
    return (buffer / 250).round() * 250.0;
  }

  /// Converts Liters to US Gallons
  static double litresToGallons(double litres) {
    return litres * 0.264172;
  }

  /// Converts US Gallons to Liters
  static double gallonsToLitres(double gallons) {
    return gallons / 0.264172;
  }

  /// Converts square feet to square meters
  static double sqftToSqm(double sqft) {
    return sqft * 0.09290304;
  }

  /// Converts square meters to square feet
  static double sqmToSqft(double sqm) {
    return sqm / 0.09290304;
  }

  /// Converts inches to millimeters
  static double inchesToMm(double inches) {
    return inches * 25.4;
  }

  /// Converts millimeters to inches
  static double mmToInches(double mm) {
    return mm / 25.4;
  }

  /// Estimated water utility savings (using nominal $1.80 per 1000 Liters)
  static double estimateCostSavings(
    double litres, {
    double ratePer1000L = 1.80,
  }) {
    if (litres <= 0) return 0.0;
    return (litres / 1000.0) * ratePer1000L;
  }
}
