import 'package:flutter/foundation.dart';
import '../models/calculation_record.dart';
import '../models/roof_type.dart';

class HistoryService extends ChangeNotifier {
  static final HistoryService instance = HistoryService._internal();

  factory HistoryService() {
    return instance;
  }

  HistoryService._internal() {
    // Add default initial sample records for nice initial demonstration
    _records.addAll([
      CalculationRecord(
        id: 'rec-1',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        rainfallMm: 45.0,
        roofAreaSqm: 150.0,
        roofType: RoofType.concreteTiles,
        runoffCoefficient: 0.80,
        waterHarvestedLitres: 5400.0,
        recommendedTankLitres: 1500.0,
        label: 'Main Residential Roof',
      ),
      CalculationRecord(
        id: 'rec-2',
        timestamp: DateTime.now().subtract(const Duration(days: 6)),
        rainfallMm: 30.0,
        roofAreaSqm: 60.0,
        roofType: RoofType.metalSheet,
        runoffCoefficient: 0.90,
        waterHarvestedLitres: 1620.0,
        recommendedTankLitres: 500.0,
        label: 'Garden Shed & Workshop',
      ),
    ]);
  }

  final List<CalculationRecord> _records = [];

  List<CalculationRecord> get records => List.unmodifiable(_records);

  double get totalWaterHarvestedLitres {
    return _records.fold(0.0, (sum, item) => sum + item.waterHarvestedLitres);
  }

  double get averageHarvestLitres {
    if (_records.isEmpty) return 0.0;
    return totalWaterHarvestedLitres / _records.length;
  }

  int get totalCalculations => _records.length;

  void addRecord(CalculationRecord record) {
    _records.insert(0, record);
    notifyListeners();
  }

  void deleteRecord(String id) {
    _records.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  void clearAll() {
    _records.clear();
    notifyListeners();
  }
}
